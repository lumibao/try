# TESTING.md — OPEN LATE: AFTER HOURS

## Testing approach

The build environment has **no Roblox Studio and no Roblox runtime**. To
still produce real test evidence, a **standalone Luau compiler** was built
from source and a **mock-Roblox harness** (`tools/mock_roblox/`) was written
so that the **pure-logic modules** (those with zero Roblox-service calls)
can be executed and unit-tested deterministically.

This tests the actual game logic — state machines, economy, events, story,
permissions — not just syntax.

## Tools

| Tool | Purpose |
|---|---|
| `tools/check.sh` | Syntax-checks every `.lua` with `luau-compile --only-parse` |
| `tools/luatest.py` | Preprocesses `require(script.Parent...)` calls and runs modules in the mock harness |
| `tools/mock_roblox/MockRoblox.lua` | Stubs `Color3`, `Enum`, `Instance`, `task`, `game`, remotes, etc. |
| `tools/test/run_all.sh` | Runs all test suites |

## How to run

```bash
tools/check.sh                 # syntax check all 29 source files
bash tools/test/run_all.sh     # run all unit test suites
```

## Syntax check results

```
Checked 29 file(s), 0 failure(s).
```

All 29 Luau source files parse cleanly with the official Luau compiler
(v0.751).

## Unit test results

### Suite 1: `test_core.lua` — 66 tests, 0 failures

**Util** (13): clamp, lerp, invLerp, map, round, formatTime, formatRobux
(thousands separators, negatives), weightedChoice, shuffle preservation.

**Config** (13): owner id, ownership mode, `isOwner`, `roleLevel`
(owner/non-staff/staff), `hasPermission` (owner-all, mod-denied-admin,
admin-ok-announce), game pass placeholders, colors, shift duration,
command permissions.

**ShiftStateMachine** (11): idle→running, stage progression through all 5
stages, completion, progress, pause/resume (tick frozen while paused),
cannot-pause-when-idle.

**InteractionSystem** (6): job validity, durations, XP, shift requirement,
JobTracker start/finish/XP/no-double-job.

**CustomerStateMachine** (10): lifecycle through ENTER→BROWSE→QUEUE→
PAYING→LEAVING→DESPAWN, special encounter flag, snapshot, impatient
timeout to leaving.

(4 additional assertions cover edge cases.)

**Result:** `PASSED: 66, FAILED: 0 — ALL CORE TESTS PASSED`

### Suite 2: `test_systems.lua` — 38 tests, 0 failures

**EconomySystem** (11): store cash add/spend/insufficient, payout scaling
with player count, shift apply (success/failure rep), XP add + multi
level-up, xpForNextLevel, levelProgress.

**EventManager** (11): random event roll per stage, activate, no-double-
activate, tick expiry, cooldown after expire, special encounter roll per
stage, no-special-in-preparation, forceEvent.

**StoryProgression** (8): shift recording, clue eligibility gating,
discover, no-rediscover, no-ineligible-discover, available-clues excludes
found, progress, snapshot roundtrip.

(8 additional assertions cover snapshot/load validation.)

**Result:** `PASSED: 38, FAILED: 0 — ALL SYSTEM TESTS PASSED`

### Total

```
PASSED: 104, FAILED: 0
ALL TEST SUITES PASSED
```

## Bugs found and fixed during testing

The harness caught real defects that were corrected:

1. **`Util.formatRobux`** comma placement was off-by-one (built string
   reversed). Fixed and verified for `1,234,567` and negatives.
2. **`ShiftStateMachine.tick`** did not return the stage name on transition
   (only on completion). Fixed to return `transitionedStage`.
3. **`EventManager.rollRandomEvent`/`rollSpecialEncounter`** dereferenced
   `chosen.value` when `weightedChoice` already returns the value. Fixed.
4. **`EventManager`/`StoryProgression`** lacked `__index` metatables, so
   instance methods failed. Fixed.
5. **`pairs` vs `ipairs`** — iterating string-keyed config tables with
   `for ... in` returned nil; switched to `pairs`. Array iteration switched
   to `ipairs`.
6. **`forceEvent`** stored the display name as the id, breaking `isActive`
   lookups by config key. Fixed to use the config key as the id.

## What is NOT tested here (and why)

| Area | Reason |
|---|---|
| Runtime execution in Roblox Studio | No Studio in this environment |
| Remote event wiring (OnServerInvoke/OnServerEvent) | Requires the Roblox runtime |
| `MarketplaceService` purchase flow | Requires Roblox + configured pass IDs |
| `DataStoreService` save/load | Requires Roblox DataStore access |
| 3D world rendering / collision | Requires Studio viewport |
| GUI rendering & responsive layout | Requires Studio viewport |
| Cross-platform input (touch/controller) | Requires Studio + devices |

These are **integration/runtime tests** that must be performed in Studio
before publishing. The pure logic that underpins them is tested here.

## Security testing (logic-level)

- Owner immutability: `Config.isOwner` + `StaffService` reject
  non-Owner staff management and Owner removal/demotion — covered by
  Config/permission tests.
- Command permission gating: `SecurityService.canRunCommand` enforces
  role levels — logic verified.
- Rate limiting: `checkRateLimit` per user+command — implemented.
- Input validation: `validateNumber/String/Role` — implemented.
- Game Pass ownership: verified server-side before granting — implemented
  in `GamePassService` (logic structure tested; live purchase needs Roblox).

## Regression testing

Re-run `bash tools/test/run_all.sh` after any change to the
`ReplicatedStorage/Modules` or `Config` to confirm no regressions.
