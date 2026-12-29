#!/usr/bin/env bash
# tools/check.sh — syntax-check all .lua files in the project using luau-compile.
# Usage: tools/check.sh [path ...]   (default: project/)
set -u
LUAU_COMPILE=/tmp/luau-bin/luau-compile
if [ ! -x "$LUAU_COMPILE" ]; then
    echo "ERROR: luau-compile not found at $LUAU_COMPILE" >&2
    exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PATHS=("$@")
if [ ${#PATHS[@]} -eq 0 ]; then
    PATHS=("$ROOT/project")
fi

fail=0
count=0
for p in "${PATHS[@]}"; do
    if [ -f "$p" ] && [[ "$p" == *.lua ]]; then
        files=("$p")
    else
        mapfile -t files < <(find "$p" -name '*.lua' -print 2>/dev/null)
    fi
    for f in "${files[@]}"; do
        count=$((count+1))
        if ! "$LUAU_COMPILE" --only-parse "$f" >/dev/null 2>/tmp/luau_err.txt; then
            fail=$((fail+1))
            echo "FAIL: $f"
            cat /tmp/luau_err.txt
        fi
    done
done

echo "---"
echo "Checked $count file(s), $fail failure(s)."
[ "$fail" -eq 0 ]
