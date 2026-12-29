#!/usr/bin/env python3
"""
tools/luatest.py

Preprocess the Roblox/Luau project so its `require(script.Parent.X.Y)` and
`require(ReplicatedStorage.X.Y)` calls resolve under the standalone Luau
compiler, then run a test script against the mirrored project.

Modules are embedded as a Lua string table and loaded via loadstring, which
shares the global environment (like Roblox's require). Mock Roblox stubs are
installed as globals first. This lets us actually EXECUTE pure-logic modules
and capture real test evidence, without Roblox Studio.

Usage:
    python3 tools/luatest.py <test_script.lua> [-- <luau args>]
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

LUAU = "/tmp/luau-bin/luau"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = os.path.join(ROOT, "project")
MOCK = os.path.join(ROOT, "tools", "mock_roblox")

REQUIRE_RE = re.compile(
    r"require\(\s*(script(?:\.Parent)*|"
    r"(?:game\.)?(ReplicatedStorage|ServerStorage|ServerScriptService|StarterGui|StarterPlayer|Workspace)"
    r")((?:\.[A-Za-z_][A-Za-z0-9_]*)*)\s*\)"
)


def normalize_rel(p: str) -> str:
    segs = []
    for seg in p.split("/"):
        if seg == "" or seg == ".":
            continue
        if seg == "..":
            if segs:
                segs.pop()
            continue
        segs.append(seg)
    return "/".join(segs)


def relpath(from_dir: str, to_path: str) -> str:
    from_segs = normalize_rel(from_dir).split("/") if normalize_rel(from_dir) else []
    to_segs = normalize_rel(to_path).split("/")
    common = 0
    while common < len(from_segs) and common < len(to_segs) and from_segs[common] == to_segs[common]:
        common += 1
    up = len(from_segs) - common
    parts = [".."] * up + to_segs[common:]
    return "./" + "/".join(parts)


def resolve_script_path(file_rel_dir: str, parents: int, rest: str) -> str:
    segments = [s for s in file_rel_dir.split("/") if s]
    climb = max(0, parents - 1)
    base_segments = segments[: len(segments) - climb] if climb else segments
    rest_segs = [s for s in rest.split(".") if s] if rest else []
    return "/".join(base_segments + rest_segs)


def transform_requires(source: str, file_rel_dir: str) -> str:
    def repl(m):
        prefix = m.group(1)
        rest = m.group(3) or ""
        if prefix.startswith("script"):
            parents = prefix.count(".Parent")
            target = resolve_script_path(file_rel_dir, parents, rest)
        else:
            container = prefix
            if container.startswith("game."):
                container = container[len("game."):]
            rest_segs = [s for s in rest.split(".") if s] if rest else []
            target = "/".join([container] + rest_segs)
        return f'__req("{target}")'

    out_lines = []
    for line in source.splitlines():
        if line.lstrip().startswith("--"):
            out_lines.append(line)
            continue
        out_lines.append(REQUIRE_RE.sub(repl, line))
    return "\n".join(out_lines) + "\n"


def lua_quote(s: str) -> str:
    # Use a long bracket string so embedded newlines/backslashes are literal.
    # Choose a delimiter level that does not appear in the source.
    for level in range(1, 10):
        delim = "[" + "=" * level + "["
        if delim not in s and ("]]" + "=" * level + "]]") not in s:
            return delim + s + "]" + "=" * level + "]"
    # fallback: escape into a quoted string (single line only)
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def collect_modules(tmpdir: str):
    """Transform every .lua under project/ and embed as a Lua source table."""
    sources = {}
    for dirpath, _dirs, files in os.walk(PROJECT):
        for fn in files:
            if not fn.endswith(".lua"):
                continue
            src = os.path.join(dirpath, fn)
            rel = os.path.relpath(src, PROJECT).replace(os.sep, "/")
            rel_dir = os.path.dirname(rel)
            with open(src, "r", encoding="utf-8") as f:
                src_text = f.read()
            transformed = transform_requires(src_text, rel_dir)
            sources[rel[:-4]] = transformed
    # mock robos (untransformed)
    if os.path.isdir(MOCK):
        for fn in os.listdir(MOCK):
            if fn.endswith(".lua"):
                with open(os.path.join(MOCK, fn), "r", encoding="utf-8") as f:
                    sources["_mock/" + fn[:-4]] = f.read()
    return sources


def lua_key(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_runner(tmpdir: str, sources: dict, test_name: str):
    entries = "\n".join(
        f"    [{lua_key(k)}] = {lua_quote(v)},"
        for k, v in sources.items()
    )
    runner_src = RUNNER_TEMPLATE.replace("__ENTRIES__", entries).replace("__TESTNAME__", test_name)
    with open(os.path.join(tmpdir, "_runner.lua"), "w", encoding="utf-8") as f:
        f.write(runner_src)


RUNNER_TEMPLATE = r'''-- auto-generated runner for luatest
local _sources = {
__ENTRIES__
}

-- path-based module loader: loadstring from embedded sources, cache results.
local _cache = {}
function __req(path)
    path = path:gsub("^%./", "")
    if _cache[path] then return _cache[path] end
    local src = _sources[path]
    if not src then
        error("Module source not found: " .. tostring(path), 2)
    end
    local chunk = loadstring(src)
    if not chunk then error("Compile error in module: " .. tostring(path), 2) end
    local result = chunk()
    _cache[path] = result
    return result
end

-- install mock Roblox stubs as globals
local mock = __req("_mock/MockRoblox")
Color3 = mock.Color3
UDim = mock.UDim
UDim2 = mock.UDim2
Vector2 = mock.Vector2
Vector3 = mock.Vector3
Enum = mock.Enum
Instance = mock.Instance
task = mock.task
game = mock.game
workspace = mock.workspace
spawn = mock.spawn
TweenService = mock.TweenService
RemoteEvent = mock.RemoteEvent
RemoteFunction = mock.RemoteFunction
CollectionService = mock.CollectionService
UserInputService = mock.UserInputService
DataStoreService = mock.DataStoreService
MarketplaceService = mock.MarketplaceService
Sound = mock.Sound
print = mock.print
script = mock.script

__req("__TESTNAME__")
'''


def main():
    args = sys.argv[1:]
    if not args:
        print("Usage: luatest.py <test_script.lua> [-- luau args]", file=sys.stderr)
        return 2
    test_script = args[0]
    extra = []
    if "--" in args:
        idx = args.index("--")
        extra = args[idx + 1:]

    tmpdir = tempfile.mkdtemp(prefix="luatest_")
    sources = collect_modules(tmpdir)

    test_name = os.path.basename(test_script)
    if test_name.endswith(".lua"):
        test_name = test_name[:-4]
    with open(test_script, "r", encoding="utf-8") as f:
        sources[test_name] = f.read()

    write_runner(tmpdir, sources, test_name)

    cmd = [LUAU, os.path.join(tmpdir, "_runner.lua")] + extra
    env = dict(os.environ)
    proc = subprocess.run(cmd, capture_output=True, text=True, env=env, timeout=180)
    sys.stdout.write(proc.stdout)
    sys.stderr.write(proc.stderr)
    shutil.rmtree(tmpdir, ignore_errors=True)
    return proc.returncode


if __name__ == "__main__":
    sys.exit(main())
