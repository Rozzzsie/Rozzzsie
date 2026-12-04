#!/bin/bash
# test_private_paths.sh — regression + arm tests for check-no-private-paths.sh.
#
#   /bin/bash hooks/tests/test_private_paths.sh
#
# ⚠️ THIS FILE LIVES IN THE PUBLIC REPO, so it names NO real private
# workspace. Every fixture uses an invented sentinel and a fixture watch list,
# which is also what makes the cases independent of whatever the real list
# happens to hold today.
#
# Case 1 is a REGRESSION test for the --diff-filter=ACM hole (#511): it must
# fail against the PRE-FIX guard, by assertion, naming the omitted path. A
# test that has never failed against the unfixed code is not a regression
# test.

set -u

SENTINEL='zzz-fixture-private'   # invented; never a real workspace name
TRACE='.claude/p3-trace.md'      # a hard-excluded path, used as a fixture name

HERE="$(dirname "${BASH_SOURCE[0]}")"
ROOT="$(git -C "$HERE" rev-parse --show-toplevel)"

PASSED=0
FAILED=0
ok()  { PASSED=$((PASSED + 1)); printf 'PASS  %s\n' "$1"; }
bad() { FAILED=$((FAILED + 1)); printf 'FAIL  rc=%s  %s\n      expected: %s\n      got: %s\n' \
          "$2" "$1" "$3" "$4"; }
fatal() { printf 'FATAL (fixture, not subject): %s\n' "$1"; exit 2; }

# A repo carrying a COPY of the hooks tree, so the guard under test is the one
# in this working tree, and pointed at fixture lists via git config.
mkguardrepo() {
  local d
  d="$(mktemp -d)" || fatal "mktemp failed"
  git -C "$d" init -q
  git -C "$d" config user.email t@example.invalid
  git -C "$d" config user.name 'Fixture'
  mkdir -p "$d/hooks/lib" "$d/fixture"
  /bin/cp "$ROOT/hooks/check-no-private-paths.sh" "$d/hooks/"
  /bin/cp "$ROOT/hooks/lib/private-names.sh" "$d/hooks/lib/"
  {
    printf '# fixture watch list\n'
    printf '%s\n' "$SENTINEL"
    printf 'zzz-fixture-second\n'
    printf 'zzz-fixture-third\n'
    printf 'zzz-fixture-fourth\n'
  } > "$d/fixture/names.txt"
  {
    printf '# fixture hard-exclude list\n'
    printf '%s\n' "$TRACE"
    printf '.claude/session-log.md\n'
    printf '.claude/insights-buffer.md\n'
    printf '.claude/settings.local.json\n'
    printf '_input/\n'
    printf 'credentials.json\n'
  } > "$d/fixture/excludes.txt"
  git -C "$d" config rozzzsie.privateNamesFile "$d/fixture/names.txt"
  git -C "$d" config rozzzsie.publicExcludesFile "$d/fixture/excludes.txt"
  printf 'seed\n' > "$d/seed.txt"
  git -C "$d" add -A
  git -C "$d" commit -qm base
  printf '%s\n' "$d"
}

runguard() { /usr/bin/env -C "$1" /bin/bash hooks/check-no-private-paths.sh 2>&1; }

# ---------------------------------------------------------------- case 1
# A staged TYPECHANGE whose content quotes a private path. ACM omits T, so the
# pre-fix guard never opens the file and exits 0 on it.
#
# ⚠️ THE DIRECTION OF THE TYPECHANGE IS LOAD-BEARING, and the first version of
# this fixture had it backwards. A symlink's git blob is its TARGET PATH, not
# the target's contents — so "regular file becomes a symlink" stages a T whose
# blob is a short path string and carries no prose to find. The real #511
# catalyst was the opposite: a symlink REPLACED BY a regular file of published
# prose. That is the direction tested here.
G1="$(mkguardrepo)"
printf 'see workspaces/%s/notes.md for detail\n' "$SENTINEL" > "$G1/target.md"
git -C "$G1" add target.md
ln -s target.md "$G1/swapped.md"
git -C "$G1" add swapped.md
git -C "$G1" commit -qm 'add swapped.md as a symlink'
rm "$G1/swapped.md"
printf 'published prose naming workspaces/%s/notes.md\n' "$SENTINEL" > "$G1/swapped.md"
git -C "$G1" add swapped.md
ns="$(git -C "$G1" diff --cached --name-status)"
printf '%s\n' "$ns" | /usr/bin/grep -qE '^T' || fatal "no staged typechange; name-status: $ns"
# The fixture is only meaningful if ACM and ACMTR disagree on this staged set.
n_acm="$(git -C "$G1" diff --cached --name-only --diff-filter=ACM | /usr/bin/grep -c . || true)"
n_all="$(git -C "$G1" diff --cached --name-only --diff-filter=ACMTR | /usr/bin/grep -c . || true)"
[[ "$n_acm" -lt "$n_all" ]] || fatal "ACM=$n_acm ACMTR=$n_all — fixture does not exercise the hole"
out="$(runguard "$G1")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'swapped.md'* ]]; then
  ok 'a staged TYPECHANGE quoting a private path is graded and blocks'
else
  bad 'a staged TYPECHANGE quoting a private path is graded and blocks' "$rc" \
      "non-zero rc and the omitted path 'swapped.md' named (ACM saw $n_acm of $n_all)" "$out"
fi

# ---------------------------------------------------------------- case 2
# A staged RENAME into a published path — the likelier everyday producer.
G2="$(mkguardrepo)"
printf 'see workspaces/%s/notes.md for detail\n' "$SENTINEL" > "$G2/draft.md"
git -C "$G2" add draft.md
git -C "$G2" commit -qm 'add a draft'
git -C "$G2" mv draft.md published.md
ns="$(git -C "$G2" diff --cached --name-status)"
printf '%s\n' "$ns" | /usr/bin/grep -qE '^R' || fatal "no staged rename; name-status: $ns"
out="$(runguard "$G2")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'published.md'* ]]; then
  ok 'a staged RENAME into a published path is graded and blocks'
else
  bad 'a staged RENAME into a published path is graded and blocks' "$rc" \
      "non-zero rc and 'published.md' named" "$out"
fi

# ---------------------------------------------------------------- case 3
# The hard-exclude arm: staging a forbidden filename blocks, names the file,
# and cites the map. Rejected by NAME, before any content pass.
G3="$(mkguardrepo)"
mkdir -p "$G3/.claude"
printf 'nothing secret in this fixture\n' > "$G3/$TRACE"
git -C "$G3" add -f "$TRACE"
staged="$(git -C "$G3" diff --cached --name-only)"
[[ "$staged" == *"$TRACE"* ]] || fatal "fixture did not stage the file: $staged"
out="$(runguard "$G3")"; rc=$?
if [[ $rc -ne 0 && "$out" == *"$TRACE"* && "$out" == *'hard-exclude'* ]]; then
  ok 'a hard-excluded filename blocks, names the file and cites the map'
else
  bad 'a hard-excluded filename blocks, names the file and cites the map' "$rc" \
      "non-zero rc, '$TRACE' named, and 'hard-exclude' cited" "$out"
fi

# ---------------------------------------------------------------- case 4
# Fail CLOSED on an unresolved excludes list: under 5 entries the arm refuses
# rather than passing. An unresolved list is a guard that cannot do its job.
G4="$(mkguardrepo)"
printf '# only two entries\n' > "$G4/fixture/excludes.txt"
printf '%s\n' "$TRACE" >> "$G4/fixture/excludes.txt"
printf '.claude/session-log.md\n' >> "$G4/fixture/excludes.txt"
printf 'ordinary content\n' > "$G4/ordinary.md"
git -C "$G4" add ordinary.md
out="$(runguard "$G4")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'hard-exclude'* ]]; then
  ok 'a short excludes list fails CLOSED, not quietly'
else
  bad 'a short excludes list fails CLOSED, not quietly' "$rc" \
      "non-zero rc and the hard-exclude list named as unresolved" "$out"
fi

# ---------------------------------------------------------------- case 5
# A clean commit still passes: a guard that blocks everything is not a guard.
G5="$(mkguardrepo)"
printf 'ordinary content naming nothing private\n' > "$G5/ordinary.md"
git -C "$G5" add ordinary.md
out="$(runguard "$G5")"; rc=$?
if [[ $rc -eq 0 ]]; then
  ok 'an ordinary staged file still passes'
else
  bad 'an ordinary staged file still passes' "$rc" 'rc=0' "$out"
fi

# ---------------------------------------------------------------- case 6
# The guard reports its own input set. A gate that never fired is not a gate
# that passed, and at the exit code the two are identical: this guard's clean
# pass is exactly what #511 produced while grading 2 of 3 files.
G6="$(mkguardrepo)"
printf 'ordinary content\n' > "$G6/one.md"
printf 'more ordinary content\n' > "$G6/two.md"
git -C "$G6" add one.md two.md
out="$(runguard "$G6")"; rc=$?
if [[ $rc -eq 0 && "$out" == *'input-set=2'* ]]; then
  ok 'the guard reports its own input set'
else
  bad 'the guard reports its own input set' "$rc" \
      "rc=0 and the literal 'input-set=2'" "$out"
fi

rm -rf "$G6"
rm -rf "$G1" "$G2" "$G3" "$G4" "$G5"
printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
