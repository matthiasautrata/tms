# HISTORY

Superseded material removed from this repository. Every removed file remains reachable at the tag
named with it.

## 2026-11-28 — the positioning layer and its build archived

**Tag:** `pre-archive-2026-11-28`

**Removed:** `motivation.md`, `semantipolis-and-bazaar.md`, `tms-architecture.md`, and — because they
exist only to serve `tms-architecture.md` — `Makefile`, `figures/` (seven files), `references.bib`,
`chicago-author-date.csl`.

**Question.** Seven documents formed the ladder, in two layers. The technical layer —
`logical-architecture.md`, `formal-model.md`, `tms-ovm.md`, `tms-rule-representation.md` — is current
and stays. The positioning layer was written for a board and product audience: the wider vision, the
problem case, and the single-entry synthesis. It had not changed since June–July 2026 while the
technical layer moved on through September.

**Decision.** Harvest the durable framing, then archive. The harvest is `FRAMING.md` in
`llm-policy-reasoning`, commit `75f3bc1`. It records the evolution of the idea, the points of contact
with the companion projects (`due2`, the warrant layer), the commitments stated once, and what the
sources leave unresolved — so the framing survives without this repository carrying a second copy of
it.

**Why the build went with it.** No remaining document cites `references.bib` or references a figure,
and the Makefile's only content source was `tms-architecture.md`. Left in place, `make` would have
failed on a missing source. The build is recoverable with the tag.

**Findings kept.**
- The meaning gap and its layered structure; the levels are levels of abstraction, not a pipeline.
- The six intellectual traditions and the parameter each contributes; the `interprets` function and
  its partiality.
- The honest answer surface (RESOLVED / CONTESTED / BLOCKED / OPEN) and its strict hierarchy.
- The wider vision: Semantipolis and Bazaar, the four planes, federation at the boundaries, and
  Bazaar governing commitment rather than delivery.
- The regulatory framing and its scoping (BCBS 239 → G-SIBs; ECB RDARR → euro area; other
  jurisdictions vary).
- The risk register, and the position that the architecture shifts failures from silent to visible
  rather than eliminating them.
- The candidate seventh tradition (inferentialism and proof-theoretic semantics), which came from the
  notes vault rather than from these documents.

**Findings reversed or dropped.** Nothing was reversed. The layer-count discrepancy — four levels in
`motivation.md` and `logical-architecture.md`, five in `tms-architecture.md` — was left unreconciled
and is recorded as such in `FRAMING.md`. The documents' board-facing phrasing was dropped in the
harvest.

**Commit range.** `2012a11` (2026-02-09, `tms-architecture.md` first added) and `7434cc7`
(2026-06-30, the TMS-2 core document ladder) through `5a80d4a` (2026-07-01, the white-paper rewrite).
The archive commit follows.

## Earlier removals — the TMS2 cleanup (2026-07-01)

**Tag:** `pre-cleanup-2026-07-01`, added retroactively on 2026-11-28.

**Removed in `08984ec`:** `CLAUDE.md`, `LLM.md`, `archive/c.md`, `archive/tms-engine.md`,
`archive/tms-implementation_1.md`, `sample.md`, `tms-design.md`, `tms-discovery.md`,
`tms-enhancements.md`, `tms-implementation.md`, `tms-queryable-schema-comparison.md`.

That cleanup recorded no tag and no history, so those files were reachable only by commit hash. The
tag now makes them reachable by name, as the housekeeping rule requires. Two of them still matter:
`tms-queryable-schema-comparison.md` holds the TypeDB / Datahike / F-logic assessment and the
replikativ-ecosystem review of 2026-04-14, and `CLAUDE.md` is the standing-rules file that `AGENTS.md`
was recovered from.
