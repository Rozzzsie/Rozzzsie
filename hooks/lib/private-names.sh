# private-names.sh — resolves the watch list for this repo's confidentiality guards.
# Sourced, never executed.
#
# WHY THE LIST IS NOT IN THIS FILE, OR ANYWHERE IN THIS REPO
#   This repo is PUBLIC. A guard that hard-codes the names it forbids publishes them:
#   the denylist becomes the disclosure it exists to prevent. So this file knows how to
#   FIND the list, which discloses nothing, and the list itself lives outside the
#   published tree.
#
#   The tell that this is the right shape: neither guard needs an entry in the other's
#   ALLOWLIST any more. A guard forced to exempt itself from its own rule is telling you
#   it is part of the problem.
#
# RESOLUTION ORDER
#   1. `git config rozzzsie.privateNamesFile` — machine-local, lives in .git/config,
#      never published. Set this if your layout differs from the default.
#   2. ../Rozzzsie/_config/private-workspace-names.txt — the sibling private repo.
#
# WHAT IT SETS
#   PRIVATE_NAMES_LIST    newline-delimited names, or empty
#   PRIVATE_NAMES_COUNT   integer, 0 when unresolved
#   PRIVATE_NAMES_SOURCE  the path it read, or empty
#
#   PUBLIC_EXCLUDES_LIST    newline-delimited path patterns, or empty
#   PUBLIC_EXCLUDES_COUNT   integer, 0 when unresolved
#   PUBLIC_EXCLUDES_SOURCE  the path it read, or empty
#
#   The second list is the HARD-EXCLUDE set: filenames and path fragments the
#   substitute map rejects BY NAME, before any content pass. Same three-variable
#   contract and the same fail-closed obligation. It lives outside this repo for
#   the same reason the names list does, and additionally because several of its
#   entries are themselves the names of files that must never appear here.
#
# THE CALLER'S OBLIGATION, AND IT IS NOT OPTIONAL
#   An unresolved list makes any caller match nothing and therefore pass everything —
#   the failure mode that is indistinguishable from success. Every caller MUST test
#   PRIVATE_NAMES_COUNT and choose its own direction explicitly:
#     pre-commit  -> fail CLOSED (block), because silence there is a published leak
#     commit-msg  -> warn, because it is warn-only by design
#   No caller may proceed quietly on a short list.

PRIVATE_NAMES_LIST=""
PRIVATE_NAMES_SOURCE=""
PRIVATE_NAMES_COUNT=0

_pn_path=$(git config --get rozzzsie.privateNamesFile 2>/dev/null || true)
[ -n "$_pn_path" ] || _pn_path="../Rozzzsie/_config/private-workspace-names.txt"

if [ -f "$_pn_path" ]; then
  # strip comments, blank lines and stray whitespace
  PRIVATE_NAMES_LIST=$(/usr/bin/grep -vE '^[[:space:]]*(#|$)' "$_pn_path" 2>/dev/null | tr -d ' \t' || true)
  PRIVATE_NAMES_SOURCE="$_pn_path"
  PRIVATE_NAMES_COUNT=$(printf '%s\n' "$PRIVATE_NAMES_LIST" | /usr/bin/grep -c . || true)
fi
PRIVATE_NAMES_COUNT=${PRIVATE_NAMES_COUNT:-0}

# Alternation for grep -E. Empty when unresolved; callers must not reach this.
# -E is mandatory downstream: BSD grep does not honour BRE \| and silently under-counts.
PRIVATE_NAMES_ALT=$(printf '%s' "$PRIVATE_NAMES_LIST" | tr '\n' '|')
PRIVATE_NAMES_ALT="${PRIVATE_NAMES_ALT%|}"

PUBLIC_EXCLUDES_LIST=""
PUBLIC_EXCLUDES_SOURCE=""
PUBLIC_EXCLUDES_COUNT=0

_pe_path=$(git config --get rozzzsie.publicExcludesFile 2>/dev/null || true)
[ -n "$_pe_path" ] || _pe_path="../Rozzzsie/_config/public-surface-excludes.txt"

if [ -f "$_pe_path" ]; then
  PUBLIC_EXCLUDES_LIST=$(/usr/bin/grep -vE '^[[:space:]]*(#|$)' "$_pe_path" 2>/dev/null | tr -d ' \t' || true)
  PUBLIC_EXCLUDES_SOURCE="$_pe_path"
  PUBLIC_EXCLUDES_COUNT=$(printf '%s\n' "$PUBLIC_EXCLUDES_LIST" | /usr/bin/grep -c . || true)
fi
PUBLIC_EXCLUDES_COUNT=${PUBLIC_EXCLUDES_COUNT:-0}

_pe_unresolved_msg() {
  echo ""
  echo "    hard-exclude list: ${PUBLIC_EXCLUDES_COUNT} pattern(s) resolved from '${PUBLIC_EXCLUDES_SOURCE:-<nothing>}'."
  echo "    Expected at least 5. This list is the map's path-level reject set, and it"
  echo "    lives OUTSIDE this repo by design, so a missing private tree or a moved"
  echo "    path disarms the hard-exclude arm entirely."
  echo ""
  echo "    Fix by pointing at it explicitly, once per clone:"
  echo "        git config rozzzsie.publicExcludesFile /abs/path/to/public-surface-excludes.txt"
  echo ""
}

# Does a staged path match a hard-exclude pattern? Match on NAME only; the
# caller must never read the file to decide. Three shapes, in order:
#   `dir/`   — a path segment anywhere in the path
#   `a*b`    — a glob, against the full path and against the basename
#   `name`   — exact full path, exact basename, or a trailing /name
_pe_matches() {
  _pe_f="$1"
  while IFS= read -r _pe_pat; do
    [ -n "$_pe_pat" ] || continue
    case "$_pe_pat" in
      */)
        if [[ "$_pe_f" == "$_pe_pat"* || "$_pe_f" == *"/$_pe_pat"* ]]; then
          printf '%s\n' "$_pe_pat"; return 0
        fi
        ;;
      *[*?]*)
        # shellcheck disable=SC2053
        if [[ "$_pe_f" == $_pe_pat || "${_pe_f##*/}" == $_pe_pat ]]; then
          printf '%s\n' "$_pe_pat"; return 0
        fi
        ;;
      *)
        if [[ "$_pe_f" == "$_pe_pat" || "${_pe_f##*/}" == "$_pe_pat" || "$_pe_f" == *"/$_pe_pat" ]]; then
          printf '%s\n' "$_pe_pat"; return 0
        fi
        ;;
    esac
  done <<< "$PUBLIC_EXCLUDES_LIST"
  return 1
}

_pn_unresolved_msg() {
  echo ""
  echo "    watch list: ${PRIVATE_NAMES_COUNT} name(s) resolved from '${PRIVATE_NAMES_SOURCE:-<nothing>}'."
  echo "    Expected at least 3. The list lives OUTSIDE this repo by design, so a"
  echo "    missing private tree or a moved path disarms these guards entirely."
  echo ""
  echo "    Fix by pointing at it explicitly, once per clone:"
  echo "        git config rozzzsie.privateNamesFile /abs/path/to/private-workspace-names.txt"
  echo ""
}
