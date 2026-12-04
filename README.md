# Rozzzsie

**A governance OS for AI agent work, and the agents that run under it.** The rules are written down, most of them are mechanically enforced, and the record of them failing is published alongside the record of them working.

**Start here:** [`_config/agent-protocols.md`](_config/agent-protocols.md) — what the rules are and which tier of enforcement each one carries. Then [`hooks/`](hooks/), which is where the Tier 1 rules actually bite.

**Live dashboard:** [**rozzzsie.github.io/Rozzzsie/dashboard/**](https://rozzzsie.github.io/Rozzzsie/dashboard/) — the OS measuring itself, rendered mechanically from the most recent retrospective sidecar in [`retros/`](retros/) on every push to `main`.

The research anchor is [EDD 2024](https://arxiv.org/abs/2411.13768) — *evaluation as a continuous governing function, not a terminal checkpoint.*

## What this is, and what it isn't

**It is** a reference architecture: an answer to *how do you govern agent work so that the governance is checkable by someone who didn't write it?* Designed at the scale an AI-governance function would need, run at the scale one operator can actually sustain — which means every mechanism here has been paid for in friction by the person who built it.

**It isn't** a product, a framework to install, or a claim that this is how anyone else should do it. It isn't employer work; it is employer-agnostic and CLI-agnostic by constraint, and where a mechanism is specific to one agent harness this repo says so rather than implying the pattern is portable.

It is also **not complete**, and the incompleteness is on the page rather than behind it. Tier 3 rules are labelled as doctrine that nothing checks. Figures that can't be reproduced are published as unreproducible. Where a bound is a filter rather than a structure, it says *filter*.

## Designed at one scale, run at another

The asymmetry is the whole design problem. A governance function at company scale has reviewers, a compliance surface, and someone else to notice when a rule stops firing. A single operator has none of that, so every rule that depends on somebody remembering is a rule that will quietly stop existing.

What survives that constraint is a narrow set of things: rules that a hook can refuse, records that are derived rather than maintained, and a periodic ritual whose own output is checkable. What doesn't survive is anything enforced by intention. Most of what this repo is, is the result of repeatedly discovering which of those two buckets a given rule was really in.

## Patterns and where to read them

Governance-architecture patterns this OS implements, each mapped to the artifact that carries it. A pattern earns a row here only if its name reads as field vocabulary **and** its pointer resolves to a real file that actually exhibits the pattern — two rows were demoted out of this table for failing the second test, which is noted below rather than quietly dropped.

| # | Pattern | What it means | Where to read it |
|---|---------|---------------|------------------|
| 1 | **Tiered enforcement classification** | Every rule declares whether a hook refuses it (T1), the miss is counted and surfaces in the retrospective (T2), or nothing checks it (T3). Severity is declared, not implied. | [`_config/agent-protocols.md`](_config/agent-protocols.md) + [`hooks/`](hooks/) |
| 2 | **Hooks as enforcement** | Mechanical enforcement at runtime, not agent self-discipline. The stop-gate refuses session close while a Tier 1 obligation is outstanding. | [`hooks/`](hooks/) |
| 3 | **Closed-loop learning** | A surprise captured during work is routed to adjacent surfaces, triaged at the retrospective, and becomes a rule change or is explicitly declined. A lesson that updates no rule is logged as an observation, not a fix. | [`agents/teacher/`](agents/teacher/) + [`retros/`](retros/) + [`LEARNINGS.md`](LEARNINGS.md) |
| 4 | **Role separation across agents** | Orchestrator / consultant / proposal-author / grader / adversary, each load-bearing against exactly one failure mode. The orchestrator never simplifies a decision for the operator — that is a different rail's job. | [`agents/`](agents/) |
| 5 | **Adversarial audit as routine** | An auditor runs against the governance documents themselves on a cadence, not as a one-time review, and its findings enter the retrospective as their own source class. | [`agents/breakline/`](agents/breakline/) |
| 6 | **Sanitization as a pipeline, not a habit** | The private narrative stays canonical; the public artifact is a derived sidecar with names dropped and paths genericized. On disagreement the private record wins, so the public one can never be the only copy. | [`retros/README.md`](retros/README.md) |
| 7 | **Evidence-required rule changes** | A proposed rule change carries an evidence count and the catchment it was drawn from, and waits on an explicit decision. Proposals never silently take effect. | [`agents/teacher/`](agents/teacher/) |
| 8 | **Three-flavour file taxonomy** | Activity (what happened) / meta (reflection on it) / reference (stable lookups). A question re-asked across sessions is promoted into reference. | [`CHANGELOG.md`](CHANGELOG.md) + [`LEARNINGS.md`](LEARNINGS.md) + [`retros/`](retros/) |
| 9 | **Bounded surfaces with declared destinations** | Every published surface declares a word or byte bound and the set of headings it may carry; every recurring ritual that writes to one declares which file it writes to. The evidence for this row is this repository's own failure, which is why it is the one row here that cannot have been written for the reader. With no declared destination, seven months of release notes defaulted to the most visible file in the repo: this README went 2,574 → 4,025 words, 11.4 → 17.9 minutes at 225 wpm, past the 15-minute ceiling its own screen-test sets — until eight release-note sections were 2,111 of its 4,023 words, 52.5% of the page a first-time reader landed on. The producer was not the writing but the referent: the retrospective's write step named a bare `README.md` two sentences after changing directory into `dashboard/`, so the instruction was ambiguous rather than absent — and every release note resolved it to the most visible file in the repo. The two halves closed unequally, which is the part worth publishing. Four commit-time guards now refuse an over-bound or off-manifest surface and prescribe a **fold** — move the narrative, keep a pointer — never a prune, so the remedy can never be deletion of the record. The destination half corrected no behaviour: it qualified a literal that already pointed at the right place, and the per-cycle release note belongs in [`dashboard/README.md`](dashboard/README.md)'s own ledger, not on this page. This page is 2,115 words, 9.4 minutes. | [`hooks/check-surface-bound.sh`](hooks/check-surface-bound.sh) + [`hooks/check-section-manifest.sh`](hooks/check-section-manifest.sh) + [`_config/surface-contract.conf`](_config/surface-contract.conf) |

**Demoted, and why.** *Versioned governance docs with a stable symlink* is a real convention in the private tree, but the published protocols page here is deliberately unversioned, so this repo does not exhibit it. *Synthesis-surface pre-render* cited a write-cap file that is neither on disk nor tracked — the one genuinely dangling pointer found when this table was last audited.

## Enforcement, and exactly how far it reaches

Hooks fire on tool use, at session start, and at session close. The session-close gate is the one with teeth: it refuses to let a session end while state files are stale, a quality trace is missing, or work is uncommitted. Several commit-time validators sit beside it and block on their own conditions.

**The honest limit, stated here because it is the kind of thing a repository normally lets you assume.** These hooks are installed as untracked symlinks under `.git/hooks/`, and git does not clone `.git/hooks/`. So a stranger can clone this repository, add a heading, commit, and trigger nothing at all. **The guards bind this machine; they do not bind the repository.** There is deliberately no CI mirror of them — a decision about scope rather than a gap discovered later, and a revisitable one.

Saying so is the demonstration, not an admission against it. A governance layer whose published description is stronger than its actual reach is the failure mode this whole repo is organised against.

## The loop, and its receipts

The retrospective runs weekly. It audits the week's capture, triages candidate rules, decides each one, and publishes a machine-readable record of itself. **Thirty-two of those records are in [`retros/`](retros/)** — one per cycle, structured fields rather than prose, which is what the dashboard renders and what its trend lines are computed across.

That corpus is the actual evidence, and it is worth more than this page. It contains cycles where a published figure was wrong and was corrected, cycles where a gate was found never to have fired, cycles whose own ritual score is published as incomplete with the failed step named, and cycles that broke a rule filed hours earlier in order to make an instrument run. [`CHANGELOG.md`](CHANGELOG.md) carries nine of them written out in full, chosen for distinct failure shapes.

A governance architecture that only published its successes would be indistinguishable from one that had none.

## Scope of the sanitization

Two limits that apply to the **current tree** and not to its history:

- Names, stakeholders and workspace specifics have been removed or genericized **at the tip**. Earlier commits remain readable, so this is a statement about what the repository shows now, not about what git contains.
- The same is true of the imagery. Five tracked image files were cut to **one** — a single character portrait under [`agents/brindle/`](agents/brindle/), no longer embedded on any page — which took about 25 MB out of the tracked tree. All of it remains in history.

## The crew

Agents are Claude Code subagents: each one's brief is its prompt. **Grants below are read from the harness frontmatter — the mechanism — not from the briefs**, which is the only description worth publishing, because a brief is prose and the frontmatter is what the runtime actually honours.

| Agent | Function | Granted | What it structurally cannot do | Output read by |
|---|---|---|---|---|
| **Root** | Orchestration, state commits, ledger, stop-gate owner | all tools | **nothing is withheld.** This is the deliberately unbounded axis; the price is paid in observability, not in reach | the operator |
| **Sumi** | Read-only grader of the OS's own outputs | `Read`, `Grep` | **cannot write anything, anywhere, by any path.** The only structural bound in the crew | Root, never the learning layer directly |
| **Breakline** | Adversarial auditor | `Read`, `Grep`, `Glob`, `Bash`, `WebFetch` | cannot `Write` or `Edit` — but `Bash` is granted, so its read-only character is a **filter, not a structure**, and its blast radius is unbounded | Root, then the retrospective |
| **Luma** | Consultant rail; reframes a decision's axis before it is locked | `Read`, `Grep`, `Glob`, `WebFetch`, `Write` | cannot `Edit` or run commands; can create a file, cannot alter an existing one | the operator |
| **Teacher** | Learning layer; authors evidence-backed rule-change proposals | `Read`, `Grep`, `Glob`, `Write`, `Edit` | **nothing stops it editing governance files.** Propose-only is doctrine carried in its prompt, not a mechanism | Root, then the retrospective's decision gate |
| **Validators** | Cross-model review; read-only by wrapper, not by grant | `Bash` | one tool, and it is the general-purpose escape hatch. Read-only is enforced by the script it is told to call — **a filter** | Root |
| **Deputies** | Zero-context task pool; a brief and nothing more | varies per dispatch | bounded per spawn, and the bound is configuration | Root |

**Two disclosures this table would be dishonest without.** A parent session running in a permissive permission mode **overrides every grant above at spawn time**, unrecorded and unobservable by any gate here — so these are the bounds under normal operation, not guarantees. And the validator row is thinner than it looks: the ranked-first validator has no brief published in [`agents/`](agents/) at all, while the second-ranked one does.

**Brindle** is a terminal companion — operator ergonomics, deliberately outside the governance surface and load-bearing for nothing. She is also the only member who ships as her own product: [`brindle-terminal-bunny`](https://github.com/Rozzzsie/brindle-terminal-bunny), MIT-licensed and clonable. Her card stays at [`agents/brindle/brindle.md`](agents/brindle/brindle.md). Seven briefs that live here, one agent that graduated out — the asymmetry is intentional.

## What's in this repo

- [`_config/agent-protocols.md`](_config/agent-protocols.md) — the protocols and their enforcement tiers. The entry point.
- [`hooks/`](hooks/) — the enforcement layer the protocols reference.
- [`retros/`](retros/) — thirty-two sanitized retrospective sidecars, one per cycle. The dashboard's input.
- [`dashboard/`](dashboard/) — the observability layer. Release notes in [`dashboard/README.md`](dashboard/README.md).
- [`agents/`](agents/) — one brief per agent.
- [`workspaces/`](workspaces/) — one [worked example](workspaces/docs-sync-2026/README.md), shown close enough to argue with. The rest are private.
- [`CHANGELOG.md`](CHANGELOG.md) — nine retrospective cycles in full, plus the release-note record.
- [`CONTEXT.md`](CONTEXT.md) / [`LEARNINGS.md`](LEARNINGS.md) — the cross-workspace state and insight surfaces, as shape rather than live content.
- [`_config/output-checklist.md`](_config/output-checklist.md) — the quality gate every deliverable runs through.
