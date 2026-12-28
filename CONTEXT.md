# CONTEXT.md — Rozzzsie (sanitized public snapshot)

A sanitized snapshot of the cross-workspace governance state. The full live `CONTEXT.md` is private — it carries BLOCKER flags, key-decisions tied to specific stakeholders, queued-initiatives with deadlines, and per-workspace state with private detail. What's here is the shape, not the live content: workspace map at the public grain, governance health one-liner, retro cadence anchor.

For why CONTEXT lives in two surfaces (private narrative + public sanitized): see `LEARNINGS.md` "Verify to the artifact, not to a surrogate" — sprint scoreboards and retro tables describe the artifact; the artifact itself is the file. CONTEXT here is the public *description*; the live state is on the controller's machine.

---

> **Retro cadence anchor — updated 2026-12-27 (P10 #38).** Cycle p38; window 2026-12-21 → 2026-12-27; dashboard v3.27 renders `retros/2026-12-27-p38.yaml` by default. Ten findings. The headline is a rule that lives only in prose recurring against unchanged launcher code (child SIGINT disposition inheritance and opaque `default_model` pin refusal); test-launch discipline shipped to the checklist while both code fixes are accepted for later build and unbuilt in the retro. Ritual dial reads 16 of 17 (propagation not counted; label 9 counted on the v1.4.0 basis with null revert armed if push does not land). Quality dial 3 of 3 on evidence and filename checks (checkpoint denominator caveat on one sampled trace published in finding p38-5). The current-cycle rows below are updated with this anchor.
>
> **Superseded anchor, retained for continuity — 2026-12-22 (P10 #37).** Cycle p37; window 2026-12-14 → 2026-12-20; dashboard v3.26 renders `retros/2026-12-22-p37.yaml` by default. Eight findings from a quiet week of seven sessions. The headline is that seven decided or finished items still read as open. The ritual dial reads 15 of 17: two promotions remain owed and one triage search was only partly done. The quality dial reads 3 of 3. The three retro and dashboard rows in the table below were brought up to date with this anchor.
>
> **Superseded anchor, retained for continuity — 2026-12-13 (P10 #36).** Cycle p36; window 2026-12-07 → 2026-12-13; dashboard v3.25 renders `retros/2026-12-13-p36.yaml` by default. Ten findings. The monthly housekeeping sub-ritual was not due, a retro having already run this calendar month, and that flag cannot distinguish a cycle that ran it from one that skipped it. The ritual dial reads 17 of 17 and is the first full dial — but four of those steps had not run when the cycle reached its publication step and were caught only because computing the dial requires enumerating the steps, so a full dial reached by auditing yourself at the last step is a different artifact from one reached in order, and the three cycles before this published 16 with propagation as their standing deduction. The quality dial reads 3 of 3 and is again a change of method: three traces read for evidence quality, two of them recovered from other sessions, where the prior cycle graded every record in the window for structure only. The cycle's shape is that an external review returned four findings on work minutes old, two of them defects in text already approved, and its headline finding is that the two instrument failures in its own trace audit both returned plausible numbers and were caught only by contradiction. ⚠️ The two table rows below carry values from cycle #32 and release v3.21 and have not tracked this anchor for two cycles; named here rather than back-filled.
>
> **Superseded anchor, retained for continuity — 2026-12-06 (P10 #35).** Cycle p35; window 2026-11-30 → 2026-12-06; dashboard v3.24 renders `retros/2026-12-06-p35.yaml` by default. Eleven findings. The monthly housekeeping sub-ritual was due and ran. The ritual dial reads 16 of 17, the one incomplete step being propagation — the same single deduction as the two cycles before the last, so the figure is continuous with them rather than a recovery from the last cycle's 14. The quality dial reads 32 of 32 and is a change of method: every record in the window was graded for structure only, verifying no claim inside any of them, so it is not comparable with the prior cycle's three read in full. The cycle's shape is that seven measurements were wrong or unreliable and none returned an error, and its headline finding is that a recurrence count of three was one unfixed cause observed three times.

## Governance OS state (snapshot 2026-10-03)

| Field | Value |
|-------|-------|
| Protocols version | v3.29.5 — fourteen ritual units factored under `_config/_protocols/` with the index at v3.29.5 read paginate-to-completion plus four Tier-1 eager units; ten non-eager units read at point-of-use (prior cell still read v3.29.4 and thirteen rituals; corrected at p38) |
| Last weekly retrospective (P10) | **2026-12-27** (retro #38; 17-step ritual, 16 steps complete; 10 findings; window 2026-12-21 → 2026-12-27). Detail is in `retros/2026-12-27-p38.yaml` |
| Next P10 due | 2027-01-03, for the window that opens 2026-12-28 |
| Dashboard release | **v3.27**, rendered from `retros/2026-12-27-p38.yaml` with no arguments; schema check clean at 0 warnings |
| Active fam roles | 8 (Root / Luma / Teacher / Breakline / Codex / Brindle / Deputies + the controller as architect-decider) — plus Sumi as 5th P3 enforcement layer (NEW v3.10, governance-grader for subagent output / paste-text / design specs) |
| Hook layer | Project-scope governance hooks + user-scope companion hooks; Hook fire-rate audit (Protocol 10 step 6.7) shipped v3.5.2; checkpoint-bar Tier 2 enforcement extended through v3.10.4 with PostToolUse format-validator + substantive_v2 mutation-tool-aware classification; Sumi drift-scan PostToolUse hook on output-checklist + sumi-rubrics edits (v3.10.4) |
| Synthesis-Surface Pre-Render Pattern | v1 reference implementation shipped on SessionStart briefing (2026-04-23); bidirectional contract codified v3.5.1; output-side mirror (MD-canonical + HTML-render hybrid) shipped as deliverable format convention 2026-05-10 |
| Teacher proposal lifecycle | P10 #38: 3 authored and all 3 ruled by the operator — 1 deferred, 2 approved for later build in the migration fix tracker and deliberately unbuilt in the retro; 7 post-execution re-scans all YES on audited signatures; 2 above-threshold patterns held back by budget. Supersedes the older lifecycle summary row from an earlier cycle |
| Checkpoint-bar Tier 2 hook | Live, real-traffic firelog populating per-turn audit records; v3.10.3 LOOSE_BAR_PATTERN format-validator + substantive_v2 mutation-tool-aware classification; v3.10.4 MUTATION_TOOLS frozenset extended `{Edit, Write, Bash}` → `{Edit, Write, MultiEdit, NotebookEdit, Bash}` (mcp__*-write deferred) |

---

## Workspace map (sanitized)

| Workspace | Purpose | Current state grain |
|-----------|---------|---------------------|
| `workspaces/docs-sync-2026/` | Product docs sync to the customer-facing knowledge surface, plus FAQ-agent for internal Q&A | Pipeline live; knowledge agent on Sonnet 4.6 since 2026-04-02; pipeline migrated Sonnet 4 → 4.6 in 2026-04-25 retroactive sweep |

Every other work surface is intentionally not surfaced here. Publishing sanitized mirrors of live internal state was tried and dropped — they were not useful to read and not honest about what they omitted — so this map now shows its own shape and one worked example rather than a row per workspace.

---

## What's stable vs what's evolving

**Stable** (well past the breakage point):
- Protocol skeleton P1–P10 with sub-protocols P1B / P2B / P3B for Codex validation (v3.9.3 cascade complete; P5 Focus-chain discipline added v3.7.0)
- The four-role split (Root / Luma / Teacher / controller) — each rail load-bearing against exactly one failure mode
- Symlink-canonical pattern for versioned governance docs (governance changes don't require N-file rename sweeps)
- Workspace state-update protocol (CONTEXT + CHANGELOG after every meaningful work increment)
- Verify-to-artifact §14 family — 10 sub-families codified, propagation across all workspace LEARNINGS (extended through 2026-05-09 attribution-conflation entry)
- Sumi 5th P3 enforcement layer (v1.0/v1.1/v1.2/v1.3 trilogy 2026-05-09/10) — read-only governance grader for subagent output / paste-text / design specs + drift-scan invocation walking active rubrics

**Evolving** (active development surface):
- Synthesis-Surface Pre-Render Pattern (reference implementation on SessionStart shipped v3.5.0; output-side mirror via MD-canonical+HTML-render hybrid shipped 2026-05-10 as deliverable format convention)
- Teacher proposal cadence + auto-promotion gating (P8 firmware ON as of v3.9.1 — Teacher agent + grammars + ledger + auto-promote-enabled gate; gate still controller-supervised in observation window)
- MUTATION_TOOLS doctrine (v3.10.3 introduced + v3.10.4 Conservative extended; Aggressive direction pre-staged as Teacher proposal pending SDK MCP tool surface stabilization)
- Dashboard / observability layer (sprint-2 v2.0 live — multi-retro trend rendering unlocked 2026-05-10 after 3+ retro sidecars accumulated; schema v1.0 stability review window: 2026-05-15)
- Sidecar schema v1.0 stability review window: 2026-05-15 (3+ retro cycles needed before mid-week emission unlocks)

---

## Cross-workspace ledger

The root `CHANGELOG.md` is the cross-workspace ledger — every governance-state change lands there even when the productive work happens inside a workspace. The five most-valuable architectural shifts are surfaced in the public CHANGELOG; older shifts archived in private and accessible through the session-archive retrieval primitive.
