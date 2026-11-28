# TMS — The Meaning Stack

Working repository for The Meaning Stack (TMS), a semantic infrastructure
for enterprise data. The white paper — `tms-architecture.md` — is the
single-entry overview; five deeper reference docs form the reasoning
ladder.

## The Core Document Ladder

| Document | Purpose | Audience |
|----------|---------|----------|
| [`tms-architecture.md`](tms-architecture.md) | **White paper** — synthesises the full TMS2 story in one readable document | Anyone who wants the picture in one doc |
| [`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md) | **Vision** — Semantipolis, Bazaar, the four semantic planes | Board-facing, product, vision |
| [`motivation.md`](motivation.md) | **Why** — the meaning gap, six intellectual traditions, competitive landscape | Technical readers new to TMS |
| [`logical-architecture.md`](logical-architecture.md) | **The model** — layers, `interprets`, meaning graph, constraints, AAG, OVM | Architects, implementers |
| [`formal-model.md`](formal-model.md) | **Semantic spine** — six invariants, primitive function, semiring readings, AAG outcomes | Modellers, verification |
| [`tms-ovm.md`](tms-ovm.md) | **Substrate proposal** — OVM widened to the IR: small core, open module system, engine deferral | Architects, implementers |
| [`technical-architecture.md`](technical-architecture.md) | **Implementation posture** — substrate, schema, naming, pipelines | Engineers (forthcoming) |

The ladder is increasingly technical. Start with the white paper for
the overview, `motivation.md` for the problem case, then dive into the
logical and formal docs for the model contract.

## Build

```sh
make figures   # compile TikZ figures → PDF (requires MacTeX)
make           # compile white paper → TMS.pdf via pandoc
make html      # HTML output
make docx      # DOCX output
make clean     # remove build artifacts
```

## Repository Layout

```
tms-architecture.md       — white paper (this doc)
semantipolis-and-bazaar.md — vision paper
motivation.md              — problem and approach
logical-architecture.md    — model reference
formal-model.md            — formal spine
Makefile                   — build: figures → paper
references.bib             — BibTeX bibliography
chicago-author-date.csl    — citation style (Chicago 18th AD)
figures/                   — TikZ figure source (.tex → .pdf)
```

## Status

TMS2 architecture is stable. Implementation on Postgres + Mnestic
(CozoDB) with OVM Datalog rules is in progress.