#!/bin/bash
# test_section_manifest.sh — contract tests for hooks/check-section-manifest.sh.
#
#   /bin/bash hooks/tests/test_section_manifest.sh
#
# The arm grades the STAGED blob (`git show :<path>`), never the worktree: a
# pre-commit gate that reads the working tree judges a file the commit may not
# contain.

set -u

HERE="$(dirname "${BASH_SOURCE[0]}")"
ROOT="$(git -C "$HERE" rev-parse --show-toplevel)"
ARM="$ROOT/hooks/check-section-manifest.sh"

[[ -f "$ARM" ]] || printf 'note: %s is absent — every case below fails by assertion, as designed\n' "$ARM"

PASSED=0
FAILED=0
ok()  { PASSED=$((PASSED + 1)); printf 'PASS  %s\n' "$1"; }
bad() { FAILED=$((FAILED + 1)); printf 'FAIL  rc=%s  %s\n      expected: %s\n      got: %s\n' \
          "$2" "$1" "$3" "$4"; }
fatal() { printf 'FATAL (fixture, not subject): %s\n' "$1"; exit 2; }

# A repo with README.md staged, and a conf declaring exactly two permitted
# headings. Derived from the real conf's shape, not from recollection of it.
mkfixture() {
  local d body
  body="$1"
  d="$(mktemp -d)" || fatal "mktemp failed"
  git -C "$d" init -q
  git -C "$d" config user.email t@example.invalid
  git -C "$d" config user.name 'Fixture'
  printf 'placeholder\n' > "$d/seed.txt"
  git -C "$d" add seed.txt
  git -C "$d" commit -qm 'fixture base'
  printf '%s' "$body" > "$d/README.md"
  git -C "$d" add README.md
  mkdir -p "$d/_config"
  {
    printf '# fixture conf\n'
    printf 'README.md|words|3375|2870\n'
    printf 'heading|README.md|Permitted one\n'
    printf 'heading|README.md|Permitted two\n'
  } > "$d/_config/surface-contract.conf"
  printf '%s\n' "$d"
}

run_arm() { # run_arm <repo> ; stdout+stderr merged, rc in $?
  SC_CONF="$1/_config/surface-contract.conf" /bin/bash "$ARM" "$1" 2>&1
}

# ---------------------------------------------------------------- case 1
F1="$(mkfixture '# Title

## Permitted one

text

## Permitted two

more text
')"
out="$(run_arm "$F1")"; rc=$?
if [[ $rc -eq 0 ]]; then
  ok 'permitted headings pass'
else
  bad 'permitted headings pass' "$rc" 'rc=0' "$out"
fi

# ---------------------------------------------------------------- case 2
# Blocks AND names the heading. The assertion is the heading text — the
# subject — not a generic "not permitted" tail.
UNLISTED='Smuggled in later'
F2="$(mkfixture "# Title

## Permitted one

## $UNLISTED

text
")"
out="$(run_arm "$F2")"; rc=$?
if [[ $rc -ne 0 && "$out" == *"$UNLISTED"* ]]; then
  ok 'an unlisted heading blocks and names the heading'
else
  bad 'an unlisted heading blocks and names the heading' "$rc" \
      "non-zero rc and the literal '$UNLISTED' in the message" "$out"
fi

# ---------------------------------------------------------------- case 3
# The predicate is `^## ` at column 0 OUTSIDE fences. A heading-shaped line
# inside a fenced block is sample text, not a section.
F3="$(mkfixture '# Title

## Permitted one

```markdown
## This lives inside a fence and is not a section
```

## Permitted two
')"
out="$(run_arm "$F3")"; rc=$?
if [[ $rc -eq 0 ]]; then
  ok 'a heading inside a fenced block does not block'
else
  bad 'a heading inside a fenced block does not block' "$rc" \
      'rc=0 (the fenced line is sample text)' "$out"
fi

# ---------------------------------------------------------------- case 4
F4="$(mkfixture '# Title

## Permitted one
')"
git -C "$F4" reset -q
staged="$(git -C "$F4" diff --cached --name-only)"
[[ -z "$staged" ]] || fatal "reset left a staged set: $staged"
out="$(run_arm "$F4")"; rc=$?
if [[ "$out" == *'input-set=0'* ]]; then
  ok 'an empty staged set reports input-set=0'
else
  bad 'an empty staged set reports input-set=0' "$rc" \
      "the literal 'input-set=0' in the output" "$out"
fi

# ---------------------------------------------------------------- case 5
# REVIEW FINDING 5 (Kimi, 2026-12-04; MEDIUM, OPEN) — a TILDE fence hides a
# real H2. The toggle matched only '```'*, so it ignored both `~~~` lines and
# treated the backtick line between them as an OPENING fence, staying in_fence
# through the heading that follows. Markdown reads it the other way: `~~~`
# opens, the backtick line is content inside it, the second `~~~` closes, and
# `## Undeclared` is a genuine undeclared H2.
F5="$(mkfixture '# Title

## Permitted one

~~~
```
~~~
## Undeclared
')"
staged="$(git -C "$F5" diff --cached --name-only)"
[[ "$staged" == *'README.md'* ]] || fatal "fixture did not stage README.md: $staged"
out="$(run_arm "$F5")"; rc=$?
if [[ $rc -ne 0 && "$out" == *'Undeclared'* ]]; then
  ok 'a tilde fence does not hide a real undeclared heading'
else
  bad 'a tilde fence does not hide a real undeclared heading' "$rc" \
      "non-zero rc and the heading 'Undeclared' named" "$out"
fi

# ---------------------------------------------------------------- case 6
# REVIEW FINDING 4 (MEDIUM, OPEN) — an unresolvable conf disabled the arm
# silently. sc_headings returned an empty manifest, the arm read that as "this
# surface has no declared manifest" and skipped every path, exiting 0. A gate
# that never fired is not a gate that passed, and at the exit code the two are
# identical. The surface here carries a heading that IS undeclared, so a clean
# pass can only mean the arm graded nothing.
F6="$(mkfixture '# Title

## Undeclared
')"
out="$(SC_CONF="$F6/_config/does-not-exist.conf" /bin/bash "$ARM" "$F6" 2>&1)"; rc=$?
if [[ $rc -eq 2 && "$out" == *'conf'* ]]; then
  ok 'an unresolvable surface conf refuses to grade instead of skipping'
else
  bad 'an unresolvable surface conf refuses to grade instead of skipping' "$rc" \
      "rc=2 and the conf named as unresolved, never a clean exit 0" "$out"
fi

rm -rf "$F1" "$F2" "$F3" "$F4" "$F5" "$F6"
printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
