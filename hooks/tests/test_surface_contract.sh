#!/bin/bash
# test_surface_contract.sh — contract tests for hooks/lib/surface-contract.sh (Task 2).
#
# Four cases, each asserting on its own SUBJECT rather than on a generic error
# tail: a substring copied from the output you just watched cannot see its own
# fixture decay. Run through the shebang's interpreter:
#   /bin/bash hooks/tests/test_surface_contract.sh
#
# A missing library must produce four ASSERTION failures, never one abort —
# an abort is an unverified result, not a detection.

set -u

HERE="$(dirname "${BASH_SOURCE[0]}")"
ROOT="$(git -C "$HERE" rev-parse --show-toplevel)"
LIB="$ROOT/hooks/lib/surface-contract.sh"

if [[ -f "$LIB" ]]; then
  # shellcheck source=/dev/null
  . "$LIB"
else
  printf 'note: %s is absent — every case below fails by assertion, as designed\n' "$LIB"
fi

PASSED=0
FAILED=0

ok()   { PASSED=$((PASSED + 1)); printf 'PASS  %s\n' "$1"; }
bad()  { FAILED=$((FAILED + 1)); printf 'FAIL  rc=%s  %s\n      expected: %s\n      got: %s\n' \
           "$2" "$1" "$3" "$4"; }
fatal() { printf 'FATAL (fixture, not subject): %s\n' "$1"; exit 2; }

# A throwaway repo whose staged set we control exactly.
mkfixture() {
  local d
  d="$(mktemp -d)" || fatal "mktemp failed"
  git -C "$d" init -q
  git -C "$d" config user.email t@example.invalid
  git -C "$d" config user.name 'Fixture'
  printf 'anchor\n' > "$d/keep.txt"
  printf 'to be moved\n' > "$d/moved.txt"
  mkdir -p "$d/sub"
  printf 'to become a symlink\n' > "$d/sub/swapped.txt"
  git -C "$d" add -A
  git -C "$d" commit -qm 'fixture base'
  printf '%s\n' "$d"
}

# ---------------------------------------------------------------- case 1
# sc_resolve on an absent surface exits non-zero NAMING THE PATH. The
# assertion is the path, not the word "unknown": the path is the subject.
ABSENT='does/not/exist.md'
out="$(sc_resolve "$ABSENT" 2>&1)"; rc=$?
if [[ $rc -ne 0 && "$out" == *"$ABSENT"* ]]; then
  ok 'sc_resolve: absent surface exits non-zero and names the path'
else
  bad 'sc_resolve: absent surface exits non-zero and names the path' "$rc" \
      "non-zero rc and the literal '$ABSENT' in the message" "$out"
fi

# ---------------------------------------------------------------- case 2
# sc_staged_set includes a staged RENAME and a staged TYPECHANGE. ACM misses
# both; ACMTR is the contract.
F="$(mkfixture)"
git -C "$F" mv moved.txt renamed.txt
rm "$F/sub/swapped.txt"
ln -s ../keep.txt "$F/sub/swapped.txt"
git -C "$F" add -A

# Verify the FIXTURE before trusting the subject — a fixture can be wrong in
# the same direction as the code, which is the one case TDD cannot catch.
ns="$(git -C "$F" diff --cached --name-status)"
printf '%s\n' "$ns" | /usr/bin/grep -qE '^R' || fatal "no staged rename detected; name-status was: $ns"
printf '%s\n' "$ns" | /usr/bin/grep -qE '^T' || fatal "no staged typechange detected; name-status was: $ns"

out="$(sc_staged_set "$F" 2>/dev/null)"; rc=$?
if printf '%s\n' "$out" | /usr/bin/grep -qx 'renamed.txt' \
   && printf '%s\n' "$out" | /usr/bin/grep -qx 'sub/swapped.txt'; then
  ok 'sc_staged_set: includes a staged rename and a staged typechange'
else
  bad 'sc_staged_set: includes a staged rename and a staged typechange' "$rc" \
      "both 'renamed.txt' and 'sub/swapped.txt' on their own lines" "$out"
fi

# ---------------------------------------------------------------- case 3
# sc_fold_message names the DESTINATION a fold sends narrative to.
out="$(sc_fold_message 'README.md' 2>&1)"; rc=$?
if [[ "$out" == *'CHANGELOG.md'* ]]; then
  ok 'sc_fold_message: names CHANGELOG.md as the fold destination'
else
  bad 'sc_fold_message: names CHANGELOG.md as the fold destination' "$rc" \
      "the literal 'CHANGELOG.md' in the message" "$out"
fi

# ---------------------------------------------------------------- case 4
# An empty staged set prints input-set=0, not silence: a gate that never fired
# is not a gate that passed, and at the exit code the two are identical.
E="$(mkfixture)"
staged="$(git -C "$E" diff --cached --name-only)"
[[ -z "$staged" ]] || fatal "fresh fixture had a staged set: $staged"

out="$(sc_staged_set "$E" 2>&1 >/dev/null)"; rc=$?
if [[ "$out" == *'input-set=0'* ]]; then
  ok 'sc_staged_set: empty staged set reports input-set=0'
else
  bad 'sc_staged_set: empty staged set reports input-set=0' "$rc" \
      "the literal 'input-set=0' on stderr" "$out"
fi

rm -rf "$F" "$E"

printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
