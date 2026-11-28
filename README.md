# TMS — The Meaning Stack

Working repository for The Meaning Stack (TMS), a semantic infrastructure
for enterprise data. The framing that introduced the effort — the problem
case, the wider vision, and the single-entry synthesis — is archived; see
`HISTORY.md`. What remains is the technical ladder.

## The Technical Ladder

| Document | Purpose | Audience |
|----------|---------|----------|
| [`logical-architecture.md`](logical-architecture.md) | **The model** — layers, `interprets`, meaning graph, constraints, AAG, OVM | Architects, implementers |
| [`formal-model.md`](formal-model.md) | **Semantic spine** — six invariants, primitive function, semiring readings, AAG outcomes | Modellers, verification |
| [`tms-ovm.md`](tms-ovm.md) | **Substrate proposal** — OVM widened to the IR: small core, open module system, engine deferral | Architects, implementers |
| [`tms-rule-representation.md`](tms-rule-representation.md) | **Rule representation** — how analyst statements about data are captured, resolved, and explained | Architects, implementers |
| [`logical-model-gap-process.md`](logical-model-gap-process.md) | **Process** — filling the logical layer of the meaning-edges graph | Implementers |
| `technical-architecture.md` | **Implementation posture** — substrate, schema, naming, pipelines | Engineers (forthcoming) |

Start with `logical-architecture.md` for the model, then `formal-model.md`
for the contract it rests on.

The framing — the meaning gap, the six intellectual traditions, the wider
vision, the regulatory scoping — is harvested to `FRAMING.md` in
`llm-policy-reasoning`. The originals, and the build that typeset them, are
at the tag `pre-archive-2026-11-28`; see `HISTORY.md`.

## Repository Layout

```
logical-architecture.md      — model reference
formal-model.md              — formal spine
tms-ovm.md                   — substrate proposal
tms-rule-representation.md   — rule representation
logical-model-gap-process.md — logical-layer process
HISTORY.md                   — what was removed, and where it is reachable
```

## Status

TMS2 architecture is stable. Implementation on Postgres + Mnestic
(CozoDB) with OVM Datalog rules is in progress.
