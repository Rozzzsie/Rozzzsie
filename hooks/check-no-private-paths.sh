#!/usr/bin/env bash
# check-no-private-paths.sh — commit-time guard for the public repo.
#
# WHY THIS EXISTS
#   This repo is the public track. Private workspaces live one directory up, in a
#   separate repo. The ignore rules block whole private directories from syncing in;
#   they do NOT catch private PATHS quoted inside an otherwise-legitimate file
#   (a retro, a sidecar, a README, a CHANGELOG line). That is the gap this closes.
#
# WHY IT LIVES HERE AND NOT IN THE PRIVATE REPO'S pre-commit
#   Three separate git roots. The private repo's hook fires on private-repo commits,
#   where private content is legitimate — the check would be inert there. The commit
#   into THIS repo is the publication event, so this is the only place it can bind.
#
# PORTABILITY
#   Plain bash + git. No Claude Code dependency, no agent, no harness. Survives a
#   change of CLI, which is the point — the enforcement layer above it does not.
#
# THE WATCH LIST IS NOT IN THIS FILE, DELIBERATELY
#   It used to be, and that was the defect: this repo is PUBLIC, so a guard holding
#   the names it forbids publishes them. The list now resolves at runtime from outside
#   the published tree (see hooks/lib/private-names.sh). The tell that this is right is
#   the ALLOWLIST below — it is EMPTY, because nothing here needs exempting any more.
#
# SCOPE — what this does NOT do
#   It matches PATH STRINGS, not meaning. Private content pasted without a path is
#   invisible to it. This is a tripwire for the mechanical misroute (the failure with
#   real history here), not a content classifier. Do not read a pass as "sanitized".
#   It also reads only the STAGED set — anything already committed is never re-scanned,
#   and it never reads the commit MESSAGE. check-msg-no-private-paths.sh covers that.

set -uo pipefail

# git runs hooks with cwd = repo root, so the bare path resolves.
# shellcheck source=lib/private-names.sh
. hooks/lib/private-names.sh

# FAIL CLOSED. An unresolved list is a guard that cannot do its job, and on the
# publication path the safe answer is refusal, not silence.
#
# Note honestly what this check does and does not buy: with an empty list the
# alternation degenerates to "()", which matches everything, so the guard happens to
# over-trigger rather than under-trigger. That accident is not a design. This check
# makes the refusal explicit and gives a remedy instead of a wall of false hits.
if [ "${PRIVATE_NAMES_COUNT:-0}" -lt 3 ]; then
  {
    echo "⛔ BLOCKED — the private-workspace watch list did not resolve."
    _pn_unresolved_msg
    echo "    Or bypass this one commit if you are certain:  git commit --no-verify"
    echo "    (note that also skips the commit-msg guard)"
  } >&2
  exit 1
fi

# FAIL CLOSED on the hard-exclude list too, and for a sharper reason: its
# entries are the paths the substitute map rejects by NAME. An unresolved list
# means the arm matches nothing, and the files it exists to stop are exactly the
# ones a publication commit is most likely to sweep in.
if [ "${PUBLIC_EXCLUDES_COUNT:-0}" -lt 5 ]; then
  {
    echo "⛔ BLOCKED — the hard-exclude list did not resolve."
    _pe_unresolved_msg
    echo "    Or bypass this one commit if you are certain:  git commit --no-verify"
  } >&2
  exit 1
fi

# Files that legitimately name a private workspace and must be exempt.
# EMPTY, and that is the point — see the header. Newline-delimited, not an array:
# bash 3.2 errors on ${arr[@]} for an empty array under `set -u`, which would block
# every commit for a reason that has nothing to do with confidentiality.
# Add an entry only with a stated reason; every entry is coverage removed.
ALLOWLIST=""

# ⛔ ACMTR, NOT ACM (#511, measured 2026-12-03). ACM omits T (typechange) and
# R (rename), so a file that changed type or was renamed was never read and the
# guard returned a clean pass on it — measured at 2 of 3 staged files graded,
# exit 0. A rename is the likelier everyday producer: a `git mv` of a draft into
# a published path IS a publication event. Direction before the fix: FAILS OPEN,
# on the one boundary in this tree where fail-open is the expensive direction.
# ⛔ NUL-DELIMITED, AND NEVER THROUGH COMMAND SUBSTITUTION (Kimi review
# 2026-12-04, finding 1). The enumeration used to be `staged=$(git diff
# --name-only)` consumed by `for f in $staged`, an UNQUOTED expansion: a staged
# path containing a space was word-split into fragments, neither fragment
# existed in the index, both `git show` calls failed, this script's own
# `2>/dev/null` discarded the errors, grep received empty input and reported no
# match. The file was never read and the guard exited 0 — measured, on the one
# boundary in this tree where fail-open is the expensive direction.
#
# The list goes to a FILE, not a variable: bash command substitution strips NUL
# bytes, so `$(git diff -z)` would silently collapse the very delimiter that
# makes this safe. Reading from a file also keeps the loop in the CURRENT shell,
# so `violations` survives it — a pipeline would put the loop in a subshell and
# every violation found would be discarded at the `done`.
_cnpp_tmp="$(mktemp)" || { echo "check-no-private-paths: mktemp failed — refusing to grade" >&2; exit 2; }
_cnpp_blob="$(mktemp)" || { echo "check-no-private-paths: mktemp failed — refusing to grade" >&2; exit 2; }
trap 'rm -f "$_cnpp_tmp" "$_cnpp_blob"' EXIT HUP INT TERM

git diff --cached --name-only -z --diff-filter=ACMTR > "$_cnpp_tmp"
_cnpp_rc=$?
# ⛔ AN OPERATIONAL FAILURE IS NOT AN EMPTY CORPUS (finding 7). A failed
# `git diff` used to yield an empty `staged`, which read as "nothing is staged"
# and exited 0. A zero-size corpus is the result a close cascade is LOOKING
# for, so it passes affirmatively and no zero-keyed tripwire fires.
if [ "$_cnpp_rc" -ne 0 ]; then
  printf 'check-no-private-paths: git diff --cached failed (rc=%s) — refusing to grade\n' "$_cnpp_rc" >&2
  exit 2
fi

# Report the input set, always and before any verdict. A gate that never fired
# is not a gate that passed, and at the exit code the two are identical — which
# is precisely how #511 survived: it graded a plausible non-zero SUBSET, exited
# 0, and the number it graded was the only thing that would have shown it.
staged_count=0
while IFS= read -r -d '' f; do staged_count=$((staged_count + 1)); done < "$_cnpp_tmp"
printf 'check-no-private-paths: input-set=%s\n' "$staged_count" >&2

[ "$staged_count" -eq 0 ] && exit 0

violations=""

while IFS= read -r -d '' f; do
  if [ -n "$ALLOWLIST" ] && printf '%s\n' "$ALLOWLIST" | /usr/bin/grep -qxF "$f"; then
    continue
  fi

  # (0) HARD EXCLUDE — the map's path-level reject set. Runs FIRST and decides
  # on the NAME alone: the map's own order is filename reject, THEN content
  # scrub, and "if name matches, reject — do not read" is the instruction.
  if pat=$(_pe_matches "$f"); then
    violations="${violations}  EXCLUDE  ${f}  (hard-exclude pattern '${pat}' from ${PUBLIC_EXCLUDES_SOURCE})"$'\n'
    continue
  fi

  # (1) the staged PATH itself sits under a private name.
  #
  # ⛔ NO TRAILING `/` IS REQUIRED ANY MORE (Kimi review 2026-12-04, finding 2).
  # Both expressions used to demand `(${ALT})/`, so a plain reference — `../NAME `
  # followed by a space, or `../NAME` at end-of-line — could not match, and those
  # are ordinary private path references, exactly the scope this guard's header
  # claims to cover.
  #
  # The fix DROPS the slash rather than adding an end-of-line alternative. `$`
  # inside an ERE alternation is only portably an anchor at the pattern's true
  # edge, so `(…|$)` is precisely the construct that reads correct and silently
  # under-matches on BSD grep — the same shape as the BRE-alternation trap this
  # file already warns about. A bare-name match strictly WIDENS, and widening
  # here fails CLOSED, which is the direction this guard should err in.
  printf '%s' "$f" | /usr/bin/grep -qE "(${PRIVATE_NAMES_ALT})"
  _cnpp_path_rc=$?
  if [ "$_cnpp_path_rc" -eq 0 ]; then
    violations="${violations}  PATH     ${f}"$'\n'
  elif [ "$_cnpp_path_rc" -gt 1 ]; then
    # ⛔ STATUS 2 IS NOT "NO MATCH" (finding 3). grep returns 1 for a clean
    # corpus and >1 for a broken one; an `if grep -qE` reads them identically,
    # which is how an invalid watch-list alternation became a silent clean pass.
    printf 'check-no-private-paths: the watch-list matcher is not usable as an ERE (grep rc=%s) — refusing to grade\n' \
      "$_cnpp_path_rc" >&2
    exit 2
  fi

  # (2) staged CONTENT quotes a private workspace name.
  # -E is mandatory: BSD grep does not honour BRE \| alternation and silently under-counts.
  # git show's status is checked SEPARATELY from grep's: piping them put an
  # object-read failure behind grep's "no match" (finding 7).
  git show ":${f}" > "$_cnpp_blob" 2>/dev/null
  _cnpp_show_rc=$?
  if [ "$_cnpp_show_rc" -ne 0 ]; then
    printf 'check-no-private-paths: git show ":%s" failed (rc=%s) — refusing to grade\n' \
      "$f" "$_cnpp_show_rc" >&2
    exit 2
  fi
  hits="$(/usr/bin/grep -nE "(workspaces/)?(${PRIVATE_NAMES_ALT})" "$_cnpp_blob")"
  _cnpp_grep_rc=$?
  if [ "$_cnpp_grep_rc" -eq 0 ]; then
    while IFS= read -r line; do
      [ -n "$line" ] && violations="${violations}  CONTENT  ${f}:${line}"$'\n'
    done <<< "$hits"
  elif [ "$_cnpp_grep_rc" -gt 1 ]; then
    printf 'check-no-private-paths: the watch-list matcher is not usable as an ERE (grep rc=%s) — refusing to grade\n' \
      "$_cnpp_grep_rc" >&2
    exit 2
  fi
done < "$_cnpp_tmp"

if [ -n "$violations" ]; then
  echo "⛔ BLOCKED — private-workspace reference staged for the PUBLIC repo." >&2
  echo "" >&2
  echo "$violations" >&2
  echo "This repo is published. A private path committed here is public permanently," >&2
  echo "and history rewriting is not a remedy once it has been pushed." >&2
  echo "" >&2
  echo "If a hit is legitimate, sanitize the reference — do NOT add to the allowlist" >&2
  echo "without a stated reason; every allowlist entry is coverage removed." >&2
  echo "Override for a genuine false positive:  git commit --no-verify" >&2
  exit 1
fi

exit 0
