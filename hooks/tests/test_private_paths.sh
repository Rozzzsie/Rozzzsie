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
#
# Cases 7-12 are the Kimi adversarial review of 2026-12-04, one case per
# finding it confirmed. Each was watched failing against the pre-review guard
# before the fix was written, and each asserts on its own finding's SUBJECT
# rather than on a generic error tail.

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

# ---------------------------------------------------------------- case 7
# REVIEW FINDING 1 (HIGH, OPEN) — a SPACE in the staged pathname.
# `for f in $staged` word-splits the name into two fragments; neither exists
# in the index, so both `git show` calls fail, the guard's own 2>/dev/null
# discards the errors, grep receives empty input and reports no match. The
# file is never read and the guard exits 0 — on the one boundary in this tree
# where fail-open is the expensive direction.
G7="$(mkguardrepo)"
mkdir -p "$G7/docs"
printf 'workspaces/%s/secret.md\n' "$SENTINEL" > "$G7/docs/leak note.md"
git -C "$G7" add "docs/leak note.md"
staged="$(git -C "$G7" diff --cached --name-only)"
[[ "$staged" == *'leak note.md'* ]] || fatal "fixture did not stage the spaced path: $staged"
# The fixture is only meaningful if the split fragments are absent from the index.
git -C "$G7" cat-file -e ':docs/leak' 2>/dev/null && fatal "fragment 'docs/leak' exists; fixture void"
out="$(runguard "$G7")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'leak note.md'* ]]; then
  ok 'a staged path containing a SPACE is read whole and blocks'
else
  bad 'a staged path containing a SPACE is read whole and blocks' "$rc" \
      "non-zero rc and the WHOLE path 'docs/leak note.md' named, not a fragment" "$out"
fi

# ---------------------------------------------------------------- case 8
# REVIEW FINDING 2 (HIGH, OPEN) — a private name NOT followed by a slash.
# Both expressions required `(${ALT})/`, so a plain reference like `../NAME `
# or `../NAME` at end-of-line could not match. These are ordinary private path
# references, which is exactly the scope the guard's header claims.
G8="$(mkguardrepo)"
mkdir -p "$G8/docs"
printf 'See ../%s for details.\n' "$SENTINEL" > "$G8/docs/leak.md"
git -C "$G8" add docs/leak.md
/usr/bin/grep -q "$SENTINEL/" "$G8/docs/leak.md" && fatal "fixture content has a trailing slash; it would match pre-fix"
out="$(runguard "$G8")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'docs/leak.md'* ]]; then
  ok 'a private name with no trailing slash is still caught'
else
  bad 'a private name with no trailing slash is still caught' "$rc" \
      "non-zero rc and 'docs/leak.md' named" "$out"
fi

# ---------------------------------------------------------------- case 9
# REVIEW FINDING 3 (HIGH, OPEN) — a watch-list entry holding an ERE
# metacharacter. PRIVATE_NAMES_ALT was a raw `tr '\n' '|'` join, so one such
# entry makes the whole alternation invalid; grep then exits 2, and every `if`
# in the guard read status 2 the same as status 1 ("no match"). The resolved
# COUNT still succeeded, so the guard reported a healthy watch list while
# holding no functioning matcher at all.
G9="$(mkguardrepo)"
{ printf 'Alpha\n'; printf 'Beta\n'; printf '[\n'; } > "$G9/fixture/names.txt"
mkdir -p "$G9/docs"
printf 'workspaces/Alpha/secret.md\n' > "$G9/docs/leak.md"
git -C "$G9" add docs/leak.md
# Positive control on the fixture itself: the raw join really is an invalid ERE.
printf 'x\n' | /usr/bin/grep -qE 'Alpha|Beta|[' 2>/dev/null
[[ $? -gt 1 ]] || fatal "the raw join is a VALID ERE here; fixture does not exercise the finding"
out="$(runguard "$G9")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'docs/leak.md'* ]]; then
  ok 'a metacharacter in the watch list does not disable the matcher'
else
  bad 'a metacharacter in the watch list does not disable the matcher' "$rc" \
      "non-zero rc and 'docs/leak.md' named as a CONTENT hit on Alpha" "$out"
fi

# ---------------------------------------------------------------- case 10
# REVIEW FINDING 6 (MEDIUM, OPEN) — a bracket glob never reaches the glob
# branch. The dispatch tested `*[*?]*`, which recognises only `*` and `?`, so
# `[ab].secret` fell through to the bare-name branch and matched nothing.
# ANTICIPATORY against today's list, which uses no bracket patterns — the
# exposure is in the matcher, not in the data.
G10="$(mkguardrepo)"
printf '[ab].secret\n' >> "$G10/fixture/excludes.txt"
mkdir -p "$G10/docs"
printf 'nothing private in this fixture\n' > "$G10/docs/a.secret"
git -C "$G10" add docs/a.secret
out="$(runguard "$G10")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'a.secret'* && "$out" == *'hard-exclude'* ]]; then
  ok 'a bracket-glob exclude pattern reaches the glob branch'
else
  bad 'a bracket-glob exclude pattern reaches the glob branch' "$rc" \
      "non-zero rc, 'docs/a.secret' named, and 'hard-exclude' cited" "$out"
fi

# ---------------------------------------------------------------- case 11
# REVIEW FINDING 8 (MEDIUM, OPEN on macOS) — case variants evade the exact
# comparison. On this machine's default case-insensitive APFS,
# `docs/CREDENTIALS.JSON` and `docs/credentials.json` identify ONE worktree
# file, so a case-sensitive exclude list is a list with holes in it.
G11="$(mkguardrepo)"
mkdir -p "$G11/docs"
printf 'nothing private in this fixture\n' > "$G11/docs/CREDENTIALS.JSON"
git -C "$G11" add -f docs/CREDENTIALS.JSON
staged="$(git -C "$G11" diff --cached --name-only)"
[[ "$staged" == *'CREDENTIALS.JSON'* ]] || fatal "fixture did not stage the upper-case name: $staged"
out="$(runguard "$G11")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'CREDENTIALS.JSON'* && "$out" == *'hard-exclude'* ]]; then
  ok 'a case variant of an excluded filename still blocks'
else
  bad 'a case variant of an excluded filename still blocks' "$rc" \
      "non-zero rc, 'docs/CREDENTIALS.JSON' named, and 'hard-exclude' cited" "$out"
fi

# ---------------------------------------------------------------- case 12
# REVIEW FINDING 7 (MEDIUM, OPEN) — an operational git failure became a clean
# pass. A failed `git diff --cached` yielded an empty `staged`, which the
# guard read as "nothing staged" and exited 0 on. An unreadable index is the
# cheapest way to produce that, and a zero-size corpus is exactly the result a
# close cascade is looking for, so nothing downstream would have noticed.
G12="$(mkguardrepo)"
printf 'ordinary content\n' > "$G12/ordinary.md"
git -C "$G12" add ordinary.md
mkdir -p "$G12/badindex"   # a DIRECTORY where git expects an index file
out="$(GIT_INDEX_FILE="$G12/badindex" /usr/bin/env -C "$G12" /bin/bash hooks/check-no-private-paths.sh 2>&1)"; rc=$?
if [[ $rc -eq 2 && "$out" == *'git diff'* ]]; then
  ok 'a failed git diff refuses to grade instead of passing clean'
else
  bad 'a failed git diff refuses to grade instead of passing clean' "$rc" \
      "rc=2 and the failure named as a 'git diff' failure, never a clean exit 0" "$out"
fi

rm -rf "$G1" "$G2" "$G3" "$G4" "$G5" "$G6"
rm -rf "$G7" "$G8" "$G9" "$G10" "$G11" "$G12"
printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
