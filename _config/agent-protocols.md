# Agent protocols

The governance layer this repo runs on. **The full specification is private; this page is an honest map of it, not a stub standing in for one.** What is published here is the part a reader can check: the enforcement code, the quality checklist, and the agent definitions. The protocols are the rules those enforce.

---

## Read these three first

Most of this system's behaviour comes from three mechanisms. All three are published in this repo, so none of what follows has to be taken on trust. If you read nothing else, read these.

**1. A Stop hook that blocks, not reminds.** [`hooks/stop-gate.sh`](../hooks/stop-gate.sh)

Session close is a gate, not a convention. The hook runs at `Stop` and refuses the close on a *named* failure — uncommitted state files, unpushed commits, a quality trace that is missing or stale or too thin to be evidence, a changelog entry too short to say what shipped. There is no silent success path: a protocol miss produces a block with a reason, and the agent has to clear it or say why it cannot.

This is the load-bearing choice in the whole design. A reminder an agent can read and move past is a suggestion; a gate it cannot close through is a constraint. Nearly every other rule here is downstream of having one surface that genuinely refuses.

**2. Marked blocks extracted from the transcript into a durable buffer.** [`hooks/insights-capture.py`](../hooks/insights-capture.py)

During a session the agent emits findings inline, marked with a known delimiter. At close, this hook parses the transcript for those markers and appends deduplicated entries to a buffer file on disk. The periodic retrospective then audits the buffer, promotes recurring patterns into rules, and archives the rest.

The point is what it removes: without it, every observation competes for space in a context window that is about to be discarded, and the agent has to decide in the moment whether something is worth keeping. With it, capture is mechanical and triage happens later, with more evidence. Findings stop being ephemeral, so there is no reason to withhold them.

**3. A grader whose read-only guarantee is a tool grant, not an instruction.** [`agents/sumi/sumi.md`](../agents/sumi/sumi.md)

Output quality is graded by a separate agent restricted to `[Read, Grep]`. No `Edit`, no `Write`, no `Bash`. It returns a tiered verdict with structured revisions; the orchestrating agent applies them. It cannot edit the thing it grades, and that is enforced by what it was granted rather than by what it was told.

Two properties follow. The agent that *produced* an output cannot grade its own work — the grader is structurally outside that loop. And a capability bound by configuration is checkable by a reader, where one bound by prose is not.

---

## What the protocols are

Numbered rituals covering the lifecycle of a working session: confirming intent before non-trivial work, detecting retry loops, a quality gate before anything ships, state updates after every meaningful increment, capturing and then *propagating* what a session learned, cross-model review of code, session close, and a periodic retrospective that audits the whole loop.

Each carries an enforcement tier, and the tier is the honest part:

| Tier | Meaning |
|---|---|
| **1** | Hard gate. A hook refuses the action. |
| **2** | Verifiable friction. Not blocked, but the miss is recorded and counted, so it surfaces in the retrospective. |
| **3** | Doctrine. Agent-executed, nothing checks it. |

Writing the tier beside each rule is what keeps the set honest. A Tier 3 rule is a stated intention, and labelling it as one stops the whole layer from reading as enforced when part of it is not.

Two structural conventions are visible in this repo and worth naming:

- **Versioned governance docs use a canonical-plus-stable-symlink shape.** The canonical file carries its version in the filename; a stable symlink beside it is what every reference points at. The symlink retargets on a version bump, and no reference needs updating. This published page is deliberately *unversioned* — it tracks the private spec's shape, not its version number, so it has no version to bump.
- **Rituals are factored into independently versioned units** rather than one monolith, so changing one ritual does not re-version the rest.

The current version and status live in [`CONTEXT.md`](../CONTEXT.md), not here. Restating them in two places is how one of them goes stale.

---

## What is published, and what is not

**Published, and checkable:** the enforcement layer in [`hooks/`](../hooks/), the quality gate in [`output-checklist.md`](output-checklist.md), the agent definitions in [`agents/`](../agents/), the response gate and state-update contract in [`CLAUDE.md`](../CLAUDE.md), and the retrospective record in [`retros/`](../retros/).

**Not published:** the full ritual specifications, the operator profile, the communication-style rules, and the cross-workspace status dashboard. These are private to the live workspace. They are not withheld to make the system look tidier — they carry an operator's stakeholder map, employer-specific working context, and private workspace content, none of which belongs on a public track.

**One caveat on the hooks, stated plainly:** the scripts in [`hooks/`](../hooks/) are a dated snapshot, and their protocol *numbering* belongs to their own generation rather than the current one. [`hooks/README.md`](../hooks/README.md) says which is which. Read them for mechanism — the gate, the buffer, the guards — and read [`CLAUDE.md`](../CLAUDE.md) for the current scheme.

---

## What this is for

A reference architecture for running agent-assisted work under governance, built and operated by one person on live work rather than designed in the abstract. It is deliberately employer-agnostic and CLI-agnostic: the three mechanisms above are a blocking close hook, a transcript parser, and a tool-restricted reviewer, and none of them depends on a particular vendor's harness.

The rules here were not drafted up front. Each has a catalyst — a specific failure, usually with a measurement attached — and the retrospective record in [`retros/`](../retros/) includes the ones that turned out to be wrong and were corrected. That history is the evidence the loop closes, and it is why the layer is worth reading as a system rather than as overhead.
