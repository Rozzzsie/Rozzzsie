#!/bin/bash
# surface-contract.sh — the one place a bounded public surface is declared.
#
# Sourced by every bound arm; each arm adds only its own predicate. One
# mechanism with a per-surface config beats one script per surface, because
# the fold-remedy wording is what drifts, not the measurement.
#
# Provides:
#   SC_SURFACES          newline-delimited `path|unit|block|warn`
#   sc_resolve <path>    prints `unit|block|warn`; non-zero NAMING the path
#   sc_fold_message <p>  the remedy text; names CHANGELOG.md as destination
#   sc_staged_set [repo] paths on stdout, `input-set=N repo=<top>` on stderr
#
# A script must never derive its own location from cwd: the conf is resolved
# from BASH_SOURCE, and `pwd -P` is irrelevant here because no cd happens.

_sc_here="$(dirname "${BASH_SOURCE[0]}")"
SC_CONF="${SC_CONF:-$_sc_here/../../_config/surface-contract.conf}"

SC_SURFACES=''
SC_CONF_OK=0
# ⛔ SC_CONF_OK TRACKS THE READ, NOT THE EXISTENCE (Kimi review 2026-12-04,
# finding 4). It used to be set unconditionally inside the `-f` branch, so an
# existing but UNREADABLE conf produced an empty SC_SURFACES with OK=1 — a
# library reporting that it had resolved a contract it had not read. grep
# returns 1 for "no lines selected", which a comments-only conf legitimately
# produces, and >1 for a real read failure; only the latter is a failure.
if [[ -f "$SC_CONF" ]]; then
  # Strip comments and blank lines; keep declaration order.
  SC_SURFACES="$(/usr/bin/grep -vE '^[[:space:]]*(#|$)' "$SC_CONF")"
  _sc_read_rc=$?
  if [[ $_sc_read_rc -le 1 ]]; then
    SC_CONF_OK=1
  else
    SC_SURFACES=''
    printf 'surface-contract: could not read %s (grep rc=%s)\n' "$SC_CONF" "$_sc_read_rc" >&2
  fi
fi

# sc_require_conf — callers that cannot grade without a contract call this and
# exit on its status. An arm with no contract must REFUSE, never skip: a gate
# that never fired is not a gate that passed, and at the exit code the two are
# identical. Both surface arms used to `continue` past every path in exactly
# that state and exit 0.
sc_require_conf() {
  if [[ "$SC_CONF_OK" -ne 1 ]]; then
    printf '%s: the surface conf did not resolve (SC_CONF=%s) — refusing to grade\n' \
      "${1:-surface-contract}" "$SC_CONF" >&2
    return 2
  fi
  return 0
}

# sc_resolve — exact first-field comparison, never a pattern match. A regex
# or `grep -F 'README.md|'` would also match `dashboard/README.md|`: the
# uniqueness of an anchor is a property of the MATCHER, so the matcher here is
# string equality, which has no such failure mode.
sc_resolve() {
  local want="${1:-}"
  if [[ -z "$want" ]]; then
    printf 'sc_resolve: no surface path given\n' >&2
    return 2
  fi
  if [[ $SC_CONF_OK -eq 0 ]]; then
    printf 'sc_resolve: cannot resolve %s — config absent at %s\n' "$want" "$SC_CONF" >&2
    return 2
  fi
  local line field
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    field="${line%%|*}"
    if [[ "$field" == "$want" ]]; then
      printf '%s\n' "${line#*|}"
      return 0
    fi
  done <<< "$SC_SURFACES"
  printf 'sc_resolve: %s is not a bounded surface (not declared in %s)\n' "$want" "$SC_CONF" >&2
  return 1
}

# sc_fold_message — a ceiling breach is a FOLD, never a prune, and never
# outward: the narrative goes to CHANGELOG.md and the instruction plus a
# pointer stays behind.
sc_fold_message() {
  local surface="${1:-<surface>}"
  local measured="${2:-}"
  local bound="${3:-}"
  # Neutral as to WHICH threshold was crossed: this function is called from
  # both the warn and the block band, and in the warn band the surface is
  # UNDER its block bound. A status that overstates the breach looks
  # actionable, which is worse than one that is merely missing.
  printf '%s needs a fold' "$surface"
  if [[ -n "$measured" && -n "$bound" ]]; then
    printf ' (measured %s; block bound %s)' "$measured" "$bound"
  fi
  printf '.\n'
  printf 'The remedy is a FOLD, never a prune: move the narrative to CHANGELOG.md\n'
  printf 'and leave the instruction plus a pointer on %s. Say in the commit that it\n' "$surface"
  printf 'shipped folded, and state the measured figure.\n'
}

# sc_staged_set — ACMTR, not ACM. A rename and a typechange are both ways a
# bounded surface arrives at a new state, and ACM sees neither: the renamed
# path is R, the swapped one T, and a guard keyed on ACM leaves coverage with
# no error and no diff artefact.
#
# Prints its own input set on stderr, always. A gate that never fired is not a
# gate that passed, and at the exit code the two are identical.
sc_staged_set() {
  local repo="${1:-.}"
  local top
  if ! top="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)"; then
    printf 'sc_staged_set: not a git repository: %s\n' "$repo" >&2
    return 2
  fi
  local set_ n rc
  # ⛔ A FAILED `git diff` IS NOT AN EMPTY STAGED SET (Kimi review 2026-12-04,
  # finding 7). The status was discarded, so an unreadable index yielded an
  # empty set, reported `input-set=0`, and every caller read that as "nothing
  # is staged" and passed clean. A zero-size corpus is the result a close
  # cascade is LOOKING for, so it passes affirmatively and no zero-keyed
  # tripwire fires. Measured: a directory in place of the index file produced
  # `input-set=0` and rc=0 on a surface that was over its block bound.
  set_="$(git -C "$top" diff --cached --diff-filter=ACMTR --name-only)"
  rc=$?
  if [[ $rc -ne 0 ]]; then
    printf 'sc_staged_set: git diff --cached failed in %s (rc=%s) — refusing to report a staged set\n' \
      "$top" "$rc" >&2
    return 2
  fi
  n=0
  if [[ -n "$set_" ]]; then
    n="$(printf '%s\n' "$set_" | /usr/bin/grep -c '')"
    printf '%s\n' "$set_"
  fi
  printf 'input-set=%s repo=%s\n' "$n" "$top" >&2
  return 0
}

# sc_headings — the permitted H2 headings declared for a surface, one per
# line. Manifest records are `heading|<path>|<text>`; the `heading` key can
# never collide with a surface path, so sc_resolve's equality loop is
# unaffected by their presence.
sc_headings() {
  local want="${1:-}"
  if [[ -z "$want" ]]; then
    printf 'sc_headings: no surface path given\n' >&2
    return 2
  fi
  local line rest path
  while IFS= read -r line; do
    [[ "$line" == 'heading|'* ]] || continue
    rest="${line#heading|}"
    path="${rest%%|*}"
    [[ "$path" == "$want" ]] || continue
    printf '%s\n' "${rest#*|}"
  done <<< "$SC_SURFACES"
}
