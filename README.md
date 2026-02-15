# TMS — The Meaning Stack

Working repository for the white paper on semantic infrastructure for enterprise data.

## Purpose

Frame, motivate, and justify semantic layers that bridge human intent to physical data assets. This paper is upstream of any specific implementation or standards choice.

## Files

| File | Purpose |
|------|---------|
| `tms-architecture.md` | **The paper** — source of truth (v0.4) |
| `tms-discovery.md` | Discovery as navigation in interpretation space (v0.2, exploratory) |
| `tms-implementation.md` | Implementation architecture: derived meaning graph, PoC design (v0.1, working draft) |
| `references.bib` | Bibliography (BibTeX, Chicago author-date) |
| `CLAUDE.md` | Claude Code entry point (points to AGENTS.md) |
| `AGENTS.md` | LLM context: argument spine, constraints, stance, project structure |
| `Makefile` | Build: figures, paper, companion docs |
| `figures/` | TikZ figures (standalone .tex → .pdf) |
| `chicago-author-date.csl` | Citation style for pandoc |
| `archive/` | Prior explorations (c.md, tms-engine.md, tms-implementation_1.md) |

## Building

```
make figures        # compile TikZ → PDF (requires MacTeX)
make                # compile all three documents via pandoc
make discovery      # compile discovery companion only
make implementation # compile implementation companion only
make clean          # remove build artifacts
```

## Status

Architecture paper v0.4, discovery companion v0.2, implementation companion v0.1. All sections drafted. Figures implemented in TikZ, awaiting first compilation. Ready for final polish and build testing.
