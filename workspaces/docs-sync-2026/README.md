# Docs sync — the worked example

**A sanitized derivative.** The live workspace is private; what follows is its shape, not its content — the same basis the root [`CONTEXT.md`](../../CONTEXT.md) states for itself: *"What's here is the shape, not the live content."* Names, counts and source lists are generalized or omitted. The service's code is not published, by rule rather than by oversight — executable paths sit on this repo's path-level exclusion list and are rejected by filename before anything reads them.

## The problem this exists against

A product Playbook for an influencer marketing platform lived in a team wiki. Its upstream truth did not. That truth was scattered across product-team documents, slide decks, chat channels and the platform's own public releases page, with nothing connecting the two.

So staleness was the default state, and detection was manual: the Playbook was wrong until somebody happened to notice. *Somebody happened to notice* is not a control. It has no coverage you can state, no failure you can observe, and it degrades silently as the surface grows.

The interesting part of the fix is not the syncing. It is that **publishing is gated, and the gate is the point.**

## Shape

Three ingestion paths feed one target:

| Path | Watches | Emits |
|------|---------|-------|
| Document watcher | A configured set of product documents and decks | A detected change, with a diff |
| Channel scanner | A configured set of chat channels | A candidate signal, for triage |
| Release reader | The platform's public releases page | A shipped-change record, dated |

Release tracking is the arm that makes the other two checkable. A document change says *someone edited a source*; a release says *the product actually moved*, which is the thing the Playbook is supposed to be true about. Without it the service can only chase edits, and an edit is a proxy.

All three converge on a **page map** — the correspondence between an upstream source and the Playbook page it governs. The map is the substrate rather than a convenience: without it a detected change has nowhere to land, and the service degrades into a notifier.

Two modes run on top of it:

- **Ops** — an upstream change becomes a *drafted* Playbook update.
- **Q&A** — a support question becomes an answer grounded in named Playbook pages, with links back to them.

## The governance property

**No draft is ever applied automatically.** Every publish is a manual step behind a review gate — and the gate is a tracked approval state, not a convention.

That sounds like a small distinction and is not. *A draft existing is not a draft approved.* Presence in the drafts set means **written**; publication requires a tracker to carry an explicit content-approved state for that specific page. So an instruction like "publish the batch" is ambiguous between *everything drafted* and *everything approved*, and those two sets are never equal. Resolving it to the tracker rather than to a directory listing is the whole difference between a gate you can audit and a gate you can only hope about.

Ownership splits on an axis worth naming:

| Decision | Made by |
|----------|---------|
| Whether a given page update publishes | The Playbook owner, who owns the surface directly |
| What the service covers, and in what priority | The Product Support & Engineering lead |
| Whether a new upstream source is added | The Playbook owner, with the lead |

**The owner of the surface publishes; the owner of the function decides what goes on it.**

That split is not specific to documentation. It is the general answer to *who approves?* whenever a surface and its contents have different owners — and getting it wrong in either direction is a recognizable failure. Give the function owner the publish button and the surface owner stops being accountable for their own surface; give the surface owner scope control and the function drifts to whatever is easiest to publish.

## What is deliberately not here

- **The code.** Executable paths — runners, dependency manifests, the service directories, workspace scripts — are excluded by filename before any content review. The service is described, never published.
- **Source counts and source lists.** A count is a fingerprint. The configuration that would verify one is on the same exclusion list, so a number here could only be recalled rather than checked, and an unverifiable number is worse than an omitted one.
- **Output-quality evaluation.** This service has its own, it is domain-specific, and it stays private to the workspace. It is **not** a component or a lineage of any governance-level evaluation layer described elsewhere in this repo. Presenting a domain eval as architectural evidence would be an overclaim wearing a second costume.

## Why this one is shown at this grain

Every other workspace here is described at one remove — enough to see the map, not enough to judge the work. This one is shown close enough to argue with: a real operational system, a named failure mode it was built against, an approval gate backed by tracked state rather than habit, and an ownership rule that generalizes beyond its own domain.

If the architecture is worth anything, it should survive being looked at this closely somewhere. This is the somewhere.
