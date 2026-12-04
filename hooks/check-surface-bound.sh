#!/bin/bash
# check-surface-bound.sh — pre-commit arm 2: a configured surface stays inside
# its declared bound, and the remedy is a FOLD.
#
# ⚠️ THE PROXY AND ITS DIRECTION. For a surface graded in `words`, the bound
# exists to keep a READING TIME, and a word count is only an estimate of it:
# words ÷ wpm. The assumed rate is ~225 wpm for technical prose, and the
# estimate fails OPEN — a HIGHER assumed wpm makes a long file look
# compliant, so the unsafe error is the flattering one. Any figure quoted
# from this arm is owed its direction alongside it.
#
# `bytes` carries no such proxy: it is the quantity itself, for surfaces
# nobody skims linearly, where reading time is not the constraint.
#
# Failure direction: CLOSED on the measurement (over block blocks the
# commit), OPEN on the proxy (a generous wpm assumption under-reports). The
# two are different claims and the second is why Task 12's ratchet exists.
#
# Grades the STAGED blob, never the worktree.
#
# Usage: check-surface-bound.sh [repo-dir]

set -u
# ⛔ pipefail IS LOAD-BEARING HERE (Kimi review 2026-12-04, finding 7). The
# measurements below are `git show | wc`, and without it a failed `git show`
# leaves `wc` counting an empty stream: the result is "0", which is not empty
# — so an emptiness check cannot see it — and is comfortably under every
# bound, so the surface passes as small. An operational failure became a
# flattering MEASUREMENT rather than an error.
set -o pipefail

_csb_here="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=/dev/null
. "$_csb_here/lib/surface-contract.sh"

repo="${1:-.}"
if ! top="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)"; then
  printf 'check-surface-bound: not a git repository: %s\n' "$repo" >&2
  exit 2
fi

sc_require_conf 'check-surface-bound' || exit 2

# A failed staged-set enumeration is propagated, never read as "nothing
# staged" (Kimi review 2026-12-04, finding 7).
if ! staged="$(sc_staged_set "$top")"; then
  printf 'check-surface-bound: could not enumerate the staged set — refusing to grade\n' >&2
  exit 2
fi

violations=0

while IFS= read -r path; do
  [[ -z "$path" ]] && continue

  spec="$(sc_resolve "$path" 2>/dev/null)" || continue
  unit="${spec%%|*}"
  rest="${spec#*|}"
  block="${rest%%|*}"
  warn="${rest#*|}"

  if [[ "$unit" == 'words' ]]; then
    measured="$(git -C "$top" show ":$path" 2>/dev/null | wc -w | tr -d ' ')"
  elif [[ "$unit" == 'bytes' ]]; then
    measured="$(git -C "$top" show ":$path" 2>/dev/null | wc -c | tr -d ' ')"
  else
    # An unrecognised unit is FATAL, never a silent pass: a predicate that
    # returns "not flagged" for input it did not understand ships a plausible
    # artifact with the flag missing, and that direction is the flattering one.
    printf 'check-surface-bound: %s declares an unknown unit "%s" — refusing to grade\n' \
      "$path" "$unit" >&2
    exit 2
  fi

  if [[ -z "$measured" ]]; then
    printf 'check-surface-bound: could not measure %s — refusing to report a pass\n' "$path" >&2
    exit 2
  fi

  if [[ "$measured" -gt "$block" ]]; then
    violations=$((violations + 1))
    printf 'check-surface-bound: BLOCK %s is %s %s against a bound of %s\n' \
      "$path" "$measured" "$unit" "$block"
    sc_fold_message "$path" "$measured $unit" "$block $unit"
  elif [[ "$measured" -gt "$warn" ]]; then
    printf 'check-surface-bound: WARN %s is %s %s, past the warn line of %s (block at %s)\n' \
      "$path" "$measured" "$unit" "$warn" "$block"
    sc_fold_message "$path" "$measured $unit" "$block $unit"
    printf 'Ship it if you must, say in the commit that it shipped WARNED, and state\n'
    printf 'the measured figure. Never ship warned silently.\n'
  fi
done <<< "$staged"

if [[ $violations -gt 0 ]]; then
  printf 'check-surface-bound: %s surface(s) over bound — commit blocked\n' "$violations" >&2
  exit 1
fi
exit 0
