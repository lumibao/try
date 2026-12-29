#!/usr/bin/env bash
# tools/test/run_all.sh — run every Luau test suite and report a summary.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

suites=(
    "tools/test/test_core.lua"
    "tools/test/test_systems.lua"
)

total_pass=0
total_fail=0
failed_suites=()

for suite in "${suites[@]}"; do
    echo "============================================================"
    echo "RUNNING: $suite"
    echo "============================================================"
    out=$(python3 tools/luatest.py "$suite" 2>&1)
    echo "$out"
    if echo "$out" | grep -q "ALL .* TESTS PASSED"; then
        # extract counts
        counts=$(echo "$out" | grep -oE "PASSED: [0-9]+, FAILED: [0-9]+" | tail -1)
        echo "SUITE PASS: $counts"
    else
        failed_suites+=("$suite")
        echo "SUITE FAIL: $suite"
    fi
    echo
done

echo "============================================================"
if [ ${#failed_suites[@]} -eq 0 ]; then
    echo "ALL TEST SUITES PASSED"
    exit 0
else
    echo "FAILED SUITES: ${failed_suites[*]}"
    exit 1
fi
