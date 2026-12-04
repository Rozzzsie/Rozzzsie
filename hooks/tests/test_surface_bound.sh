#!/bin/bash
# test_surface_bound.sh — contract tests for hooks/check-surface-bound.sh.
#
#   /bin/bash hooks/tests/test_surface_bound.sh
#
# Case 4 is the discriminating one: each fixture is built so that grading it
# by the OTHER unit inverts its verdict. Quoting the words/bytes distinction
# is not testing both sides of it.

set -u

HERE="$(dirname "${BASH_SOURCE[0]}")"
ROOT="$(git -C "$HERE" rev-parse --show-toplevel)"
ARM="$ROOT/hooks/check-surface-bound.sh"

[[ -f "$ARM" ]] || printf 'note: %s is absent — every case below fails by assertion, as designed\n' "$ARM"

PASSED=0
FAILED=0
ok()  { PASSED=$((PASSED + 1)); printf 'PASS  %s\n' "$1"; }
bad() { FAILED=$((FAILED + 1)); printf 'FAIL  rc=%s  %s\n      expected: %s\n      got: %s\n' \
          "$2" "$1" "$3" "$4"; }
fatal() { printf 'FATAL (fixture, not subject): %s\n' "$1"; exit 2; }

# repeat <n> <word>  — n space-separated copies, for exact word counts
repeat() { local i=0; while [[ $i -lt $1 ]]; do printf '%s ' "$2"; i=$((i + 1)); done; printf '\n'; }

newrepo() {
  local d
  d="$(mktemp -d)" || fatal "mktemp failed"
  git -C "$d" init -q
  git -C "$d" config user.email t@example.invalid
  git -C "$d" config user.name 'Fixture'
  printf 'seed\n' > "$d/seed.txt"
  git -C "$d" add seed.txt
  git -C "$d" commit -qm base
  mkdir -p "$d/_config"
  printf '%s\n' "$d"
}
addconf() { printf '%s\n' "$2" >> "$1/_config/surface-contract.conf"; }
run_arm() { SC_CONF="$1/_config/surface-contract.conf" /bin/bash "$ARM" "$1" 2>&1; }

# A repo whose single declared surface is deliberately OVER its block bound.
# Used by the cases that assert an arm REFUSED to grade: if such a case passes
# clean, the only possible explanation is that nothing was graded.
mkfixture_over() {
  local d
  d="$(newrepo)"
  [ -n "$d" ] || fatal "newrepo returned nothing"
  addconf "$d" 'over.md|words|100|85'
  repeat 150 word > "$d/over.md"
  git -C "$d" add over.md
  printf '%s\n' "$d"
}

# ---------------------------------------------------------------- case 1
# Under the warn line: passes SILENTLY. The arm's own input-set line is on
# stderr and is not "noise" for this purpose, so stdout is what must be quiet.
R1="$(newrepo)"
addconf "$R1" 'quiet.md|words|100|85'
repeat 10 word > "$R1/quiet.md"
git -C "$R1" add quiet.md
got_words="$(wc -w < "$R1/quiet.md" | tr -d ' ')"
[[ "$got_words" == 10 ]] || fatal "fixture quiet.md is $got_words words, wanted 10"
out="$(SC_CONF="$R1/_config/surface-contract.conf" /bin/bash "$ARM" "$R1" 2>/dev/null)"; rc=$?
if [[ $rc -eq 0 && -z "$out" ]]; then
  ok 'under the warn line: passes silently'
else
  bad 'under the warn line: passes silently' "$rc" 'rc=0 and empty stdout' "$out"
fi

# ---------------------------------------------------------------- case 2
# Between warn and block: passes, AND prints the measured figure and the fold
# destination. The assertions are the figure and CHANGELOG.md, not a tail.
R2="$(newrepo)"
addconf "$R2" 'warnband.md|words|100|85'
repeat 92 word > "$R2/warnband.md"
git -C "$R2" add warnband.md
got_words="$(wc -w < "$R2/warnband.md" | tr -d ' ')"
[[ "$got_words" == 92 ]] || fatal "fixture warnband.md is $got_words words, wanted 92"
out="$(run_arm "$R2")"; rc=$?
if [[ $rc -eq 0 && "$out" == *'92'* && "$out" == *'CHANGELOG.md'* ]]; then
  ok 'between warn and block: passes and prints the figure plus the fold destination'
else
  bad 'between warn and block: passes and prints the figure plus the fold destination' "$rc" \
      "rc=0, the measured '92', and 'CHANGELOG.md'" "$out"
fi

# ---------------------------------------------------------------- case 3
R3="$(newrepo)"
addconf "$R3" 'over.md|words|100|85'
repeat 150 word > "$R3/over.md"
git -C "$R3" add over.md
out="$(run_arm "$R3")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'150'* ]]; then
  ok 'over the block line: blocks, naming the measured figure'
else
  bad 'over the block line: blocks, naming the measured figure' "$rc" \
      "non-zero rc and the measured '150'" "$out"
fi

# ---------------------------------------------------------------- case 4
# One run, two units. Each fixture inverts its verdict if graded by the other
# unit, so a units-swapped implementation fails this case and only this case.
R4="$(newrepo)"
addconf "$R4" 'fewwords.md|words|10|8'      # 5 words, ~5000 bytes
addconf "$R4" 'fewbytes.md|bytes|100|85'    # 3 words, ~500 bytes
{ printf 'aaa'; i=0; while [[ $i -lt 5000 ]]; do printf 'a'; i=$((i + 1)); done; printf ' b c d e\n'; } > "$R4/fewwords.md"
{ i=0; while [[ $i -lt 500 ]]; do printf 'z'; i=$((i + 1)); done; printf ' y x\n'; } > "$R4/fewbytes.md"
git -C "$R4" add fewwords.md fewbytes.md
w_words="$(wc -w < "$R4/fewwords.md" | tr -d ' ')"; w_bytes="$(wc -c < "$R4/fewwords.md" | tr -d ' ')"
b_words="$(wc -w < "$R4/fewbytes.md" | tr -d ' ')"; b_bytes="$(wc -c < "$R4/fewbytes.md" | tr -d ' ')"
# The fixture is only discriminating if each file's two units disagree.
[[ $w_words -le 8 && $w_bytes -gt 10 ]] || fatal "fewwords.md not discriminating: ${w_words}w ${w_bytes}b"
[[ $b_bytes -gt 100 && $b_words -lt 85 ]] || fatal "fewbytes.md not discriminating: ${b_words}w ${b_bytes}b"
out="$(run_arm "$R4")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'fewbytes.md'* && "$out" != *'fewwords.md'* ]]; then
  ok 'a bytes surface and a words surface are graded by their own units in one run'
else
  bad 'a bytes surface and a words surface are graded by their own units in one run' "$rc" \
      "non-zero rc, fewbytes.md named as over, fewwords.md NOT named" "$out"
fi

# ---------------------------------------------------------------- case 5
# In the WARN band the surface is UNDER its block bound, so the output must
# not claim it is over it. A wrong status is worse than a missing one on a
# surface someone acts on: it looks actionable.
R5="$(newrepo)"
addconf "$R5" 'warnband2.md|words|100|85'
repeat 92 word > "$R5/warnband2.md"
git -C "$R5" add warnband2.md
out="$(run_arm "$R5")"; rc=$?
if [[ $rc -eq 0 && "$out" == *'past the warn line'* && "$out" != *'over its declared bound'* ]]; then
  ok 'the WARN band does not claim the surface is over its bound'
else
  bad 'the WARN band does not claim the surface is over its bound' "$rc" \
      "rc=0, 'past the warn line' present, 'over its declared bound' ABSENT" "$out"
fi

# ---------------------------------------------------------------- case 6
# REVIEW FINDING 4 (Kimi, 2026-12-04; MEDIUM, OPEN) — an unresolvable conf
# disabled the arm silently. sc_resolve returned non-zero, the arm suppressed
# its diagnostic and ran `continue`, so every surface was skipped and the arm
# exited 0. The fixture surface here is deliberately OVER its block bound, so
# a clean pass can only mean the arm graded nothing.
R6="$(mkfixture_over)"
out="$(SC_CONF="$R6/_config/does-not-exist.conf" /bin/bash "$ARM" "$R6" 2>&1)"; rc=$?
if [[ $rc -eq 2 && "$out" == *'conf'* ]]; then
  ok 'an unresolvable surface conf refuses to grade instead of skipping'
else
  bad 'an unresolvable surface conf refuses to grade instead of skipping' "$rc" \
      "rc=2 and the conf named as unresolved, never a clean exit 0" "$out"
fi

# ---------------------------------------------------------------- case 7
# REVIEW FINDING 7 (MEDIUM, OPEN) — an operational git failure became a
# flattering MEASUREMENT rather than an error. Without pipefail, a failed
# `git show` left `wc -w` counting an empty stream, so `measured` was "0":
# not empty, so an emptiness check could not see it, and comfortably under
# every bound, so the surface passed as small.
#
# ⚠️ SCOPE, stated rather than implied: this case breaks the INDEX, so it
# exercises the enumeration path. The `git show` path is covered by pipefail
# and by the measurement's own status check, which this suite does not isolate
# — that arm is UNTESTED here, not verified.
R7="$(mkfixture_over)"
mkdir -p "$R7/badindex"   # a DIRECTORY where git expects an index file
out="$(GIT_INDEX_FILE="$R7/badindex" SC_CONF="$R7/_config/surface-contract.conf" /bin/bash "$ARM" "$R7" 2>&1)"; rc=$?
if [[ $rc -ne 0 && "$out" != *'input-set=0'* ]]; then
  ok 'a broken index refuses to grade instead of measuring zero'
else
  bad 'a broken index refuses to grade instead of measuring zero' "$rc" \
      "non-zero rc and NO 'input-set=0' claim, never a clean pass on a zero measurement" "$out"
fi

rm -rf "$R5" "$R6" "$R7"
rm -rf "$R1" "$R2" "$R3" "$R4"
printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
