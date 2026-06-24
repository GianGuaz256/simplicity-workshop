#!/usr/bin/env bash
# Pre-lesson environment check for the standalone lesson folder.
set -euo pipefail

LESSON_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$LESSON_ROOT"

ok=0
fail=0

check() {
    if eval "$2" >/dev/null 2>&1; then
        echo "  OK  $1"
        ok=$((ok + 1))
    else
        echo "  FAIL $1, run: bash setup.sh"
        fail=$((fail + 1))
    fi
}

echo "Simplicity Lesson: preflight"
echo "=============================="

check "rustc" "rustc --version"
check "cargo" "cargo --version"
check "git" "git --version"
check "jq" "jq --version"
check "curl" "curl --version"

SIMC="$(command -v simc-workshop 2>/dev/null || command -v simc)"
HAL="$(command -v hal-simplicity-workshop 2>/dev/null || command -v hal-simplicity)"

if [[ -n "$SIMC" ]] && "$SIMC" --help 2>&1 | grep -q '\-\-json'; then
    echo "  OK  simc (--json)"
    ok=$((ok + 1))
else
    echo "  FAIL simc (--json), run: bash setup.sh"
    fail=$((fail + 1))
fi

if [[ -n "$HAL" ]] && "$HAL" simplicity pset --help >/dev/null 2>&1; then
    echo "  OK  hal-simplicity (pset)"
    ok=$((ok + 1))
else
    echo "  FAIL hal-simplicity (pset), run: bash setup.sh"
    fail=$((fail + 1))
fi

echo
if [[ $fail -eq 0 ]]; then
    echo "All good! You're ready to follow the lesson."
    exit 0
else
    echo "${fail} check(s) failed."
    exit 1
fi
