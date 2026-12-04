#!/bin/bash
# check-section-manifest.sh — pre-commit arm 1: a configured surface may carry
# only the H2 headings its manifest declares.
#
# This is the arm that would have prevented the accretion: a section arrives
# one heading at a time, and no single addition looks like a problem.
#
# Failure direction: CLOSED. An unlisted heading blocks the commit; the remedy
# is one config line, stated in the block message. Nothing is exposed by the
# arm being wrong.
#
# Grades the STAGED blob, never the worktree: a pre-commit gate reading the
# working tree judges a file the commit may not contain.
#
# Usage: check-section-manifest.sh [repo-dir]

set -u

_csm_here="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=/dev/null
. "$_csm_here/lib/surface-contract.sh"

repo="${1:-.}"
if ! top="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)"; then
  printf 'check-section-manifest: not a git repository: %s\n' "$repo" >&2
  exit 2
fi

# sc_staged_set writes `input-set=N` to stderr itself, so the arm's own output
# always carries the input set — a gate that never fired is not a gate that
# passed, and the exit code cannot tell them apart.
sc_require_conf 'check-section-manifest' || exit 2

if ! staged="$(sc_staged_set "$top")"; then
  printf 'check-section-manifest: could not enumerate the staged set — refusing to grade\n' >&2
  exit 2
fi

violations=0

while IFS= read -r path; do
  [[ -z "$path" ]] && continue
  # Only surfaces with a declared manifest are graded.
  manifest="$(sc_headings "$path" 2>/dev/null)"
  [[ -z "$manifest" ]] && continue

  blob="$(git -C "$top" show ":$path" 2>/dev/null)" || continue

  # ⛔ THE OPENING DELIMITER IS REMEMBERED, NOT JUST THE FACT OF BEING IN A
  # FENCE (Kimi review 2026-12-04, finding 5). A boolean toggle keyed on
  # '```' only ignored every `~~~` line and treated a backtick line BETWEEN
  # two of them as an opening fence, staying "inside" through the heading that
  # followed. Markdown reads it the other way round: `~~~` opens, the backtick
  # line is content within it, the second `~~~` closes, and the next `## ` is
  # a genuine undeclared heading. A fence closes only on its OWN delimiter.
  fence_delim=''
  while IFS= read -r line; do
    if [[ "$line" == '```'* || "$line" == '~~~'* ]]; then
      this_delim="${line:0:3}"
      if [[ -z "$fence_delim" ]]; then
        fence_delim="$this_delim"
      elif [[ "$this_delim" == "$fence_delim" ]]; then
        fence_delim=''
      fi
      continue
    fi
    [[ -n "$fence_delim" ]] && continue
    [[ "$line" == '## '* ]] || continue

    heading="${line#\#\# }"
    # strip trailing whitespace and CR
    heading="${heading%"${heading##*[![:space:]]}"}"

    permitted=0
    while IFS= read -r allowed; do
      [[ -z "$allowed" ]] && continue
      if [[ "$allowed" == "$heading" ]]; then permitted=1; break; fi
    done <<< "$manifest"

    if [[ $permitted -eq 0 ]]; then
      violations=$((violations + 1))
      printf 'check-section-manifest: %s carries an undeclared H2 heading: "%s"\n' \
        "$path" "$heading" >&2
      printf '  If the section belongs, declare it: heading|%s|%s\n' "$path" "$heading" >&2
      printf '  in %s. If it does not, the heading is the accretion this arm exists to stop.\n' \
        "$SC_CONF" >&2
    fi
  done <<< "$blob"
done <<< "$staged"

if [[ $violations -gt 0 ]]; then
  printf 'check-section-manifest: %s undeclared heading(s) — commit blocked\n' "$violations" >&2
  exit 1
fi
exit 0
