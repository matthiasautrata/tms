# AGENTS.md

Context for LLMs working on TMS (The Meaning Stack).

**TMS** — white paper plus two companion documents on semantic infrastructure for enterprise data. Problem framing + principles + strategies. Technology-neutral. No code.

---

## Normative Sources

1. `tms-architecture.md` — the paper itself. Source of truth for all content. (v0.4)
2. `tms-discovery.md` — discovery as navigation in interpretation space. (v0.2, exploratory)
3. `tms-implementation.md` — implementation architecture: derived meaning graph, storage, PoC design. (v0.1, working draft)
4. `references.bib` — every factual claim must trace here.

---

## What the Paper Argues

The gap between a business question and the data that answers it is not just large — it's *structured*. It passes through irreducible levels of meaning, each with its own reasoning. No single tool spans all levels. The infrastructure that does is the meaning stack.

The argument has a spine:

1. **The problem is universal and concrete.** An analyst can't get from "product basket profitability" to the right tables. Not because she lacks tools — because no tool bridges the meaning gap. (§1)

2. **The gap has identifiable layers, but the real structure is richer.** Intent → concept → logical model → physical asset is a useful pedagogical model. The actual structure is a typed graph with partial ordering on abstraction — layers are the on-ramp, topology is the destination. The paper makes this move explicitly. (§2)

3. **Meaning has a formal structure.** Six independent intellectual traditions converge on a four-parameter interpretation function `interprets(agent, asset, concept, context)` — a partial function whose structure no tradition allows you to omit. Each tradition prescribes a concrete architectural requirement. (§3)

4. **Discovery is iterative, not lookup.** The analyst's question *evolves* through interaction with the semantic structure. Her final question may share only 30% of concepts with her initial question. Silent incompleteness — returning incomplete results the analyst doesn't know are incomplete — is worse than failure. (§4)

5. **The components exist; the integration doesn't.** Knowledge graphs, vocabulary standards, schema generators, vector similarity, LLMs — all proven individually. This is primarily a systems integration challenge, though some open questions (DL expressiveness, quality spaces, grounded information flow) are genuinely theoretical. Current catalogs do lookup well; none support exploratory search where traversal reshapes the query. (§5)

6. **Any solution must satisfy specific invariants.** Multi-level reasoning independence, bidirectional traceability, perspective coexistence, monotonicity under extension, audit as byproduct, federated evolution. Restated formally in §7 with a scoping note connecting the four-level thesis to the five formal domains. (§6–7)

7. **Three starting strategies, one steady state.** Top-down (concept-first), bottom-up (asset-first), middle-out (use-case-first). We argue for middle-out in the general case because its failure modes are more recoverable. All converge on the same operating model. (§8)

8. **Return to the analyst.** Same person, same question, different experience. Satisfying but not utopian. (§9–10)

---

## Key Intellectual Moves

**Two-level precision.** Accessible version first, precise version follows. The structural model starts as layers, reveals itself as topology. The title is the accessible name; semantic topology is the concept introduced within.

**Six traditions → one function.** Model-theoretic, semiotic, structural, pragmatic, conceptual-space, information-flow. Each tradition contributes a parameter no other provides. The convergence table in §3 makes this explicit.

**Grounded information flow.** Appendix A.7 composes Gärdenfors (geometric structure) with Barwise-Seligman (channel theory) to yield a criterion for when two interpretation bindings are "about the same thing": same quality space + constraint-preserving channel.

**Silent incompleteness.** Named concept. The system fails not by returning errors but by returning results the analyst doesn't know are incomplete. Strongest motivation for the stack.

**Protocol, not product.** The semantic layer is not owned by a team. It's a protocol teams contribute to. Like a city's street grid.

**Frame and body.** The duality between authoritative structure (taxonomies, typed relationships, authored mappings — the frame) and adaptive similarity (embeddings, proximity graphs, usage-weighted connections — the body). Frame without body is exposed scaffolding that can only find what was explicitly connected. Body without frame collapses into unauditable associations. Neither is subordinate. Introduced in `tms-discovery.md` §3, elaborated in `tms-implementation.md` §2.

**Derived meaning graph (unibody).** The implementation architecture goes beyond frame/body duality: one graph, where edges differ in provenance and confidence rather than living in separate subsystems. Authored edges (asserted, governance-controlled) and derived edges (ANN-materialized, recomputed on embedding change) are rows in the same table, participate in the same recursive queries, and both carry provenance.

**Phase boundary.** Clean separation between fuzzy interpretation (embeddings, ANN, dialogue, LLM) and deterministic computation (graph algorithms, coverage analysis, SQL generation). The handoff is a confirmed set of concept-asset bindings. Everything after the boundary is mechanical. Validated empirically: zero errors on the deterministic side across 24 test questions; every failure traced to interpretation.

**ANN/HNSW category error.** HNSW layer topology is an artifact of the indexing algorithm, not semantic structure. Walking layer 3 vs layer 0 means "sparser subgraph," not "coarser meaning." Multi-resolution navigation must be reconstructed explicitly via materialized meaning edges with domain-meaningful resolution tags.

---

## Working Stance

- **Skeptical.** Every claim must be defensible. If it can't survive a hostile reader, cut it.
- **Concise.** Every word earns its place. No filler, no hedging, no academic throat-clearing.
- **Concrete.** Examples over abstractions. The banking scenario grounds everything.
- **Honest.** Name failure modes before claiming success. Sober optimism, not hype.
- **Minimal.** If two things say the same thing, unify. If something can be derived, don't declare it.

---

## Key Constraints

| Rule | Origin |
|------|--------|
| No "80%" data-cleaning claim | Use sourced 50–75% range (Crowdflower, Gartner) |
| No absolute novelty claims | Credit vendor progress; claim specific gap (exploratory search) |
| Standards only in §5 | Capability language in §1–4, 6–9 |
| Route C bias explicit and argued | Includes contraindications and failure scenarios |
| Title: "The Meaning Stack" | "Semantic Topology" introduced within paper |
| Integration claim softened | "Primarily integration" — acknowledges open theoretical questions |
| Figay as convergent perspective | Non-peer-reviewed; DL tradeoff stated independently first |
| Regulatory claims scoped | BCBS 239 → G-SIBs; ECB RDARR → euro area; other jurisdictions vary |
| Interpretation function is partial | `↛` notation; gaps are meaningful |
| ANN index is opaque candidate generation | Not walkable semantic structure; HNSW layers ≠ abstraction hierarchy |
| Frame/body naming established | Replaces earlier "skeleton/flesh" terminology |
| Identity is prerequisite, not solved by TMS | External anchors (LEI, MDM, ER); explicit auditable bindings |
| Competency questions drive PoC scope | 10 CQs with domain slice card; quality bar requires recursive, disagreement, context-dependent, and discovery cases |

---

## Project Structure

```
tms-architecture.md    — the paper (normative, v0.4)
tms-discovery.md       — discovery as navigation in interpretation space (exploratory, v0.2)
tms-implementation.md  — implementation architecture: derived meaning graph, PoC (working draft, v0.1)
references.bib         — bibliography (BibTeX)
CLAUDE.md              — entry point for Claude Code (points here)
AGENTS.md              — this file: argument spine, constraints, stance
Makefile               — build: figures → paper, discovery, implementation docs
figures/               — TikZ source for figures (standalone .tex → .pdf)
chicago-author-date.csl — citation style for pandoc
archive/               — prior explorations:
  c.md                   — tech comparison note
  tms-engine.md          — earlier delivery plan (superseded by tms-implementation.md)
  tms-implementation_1.md — earlier implementation draft
```

## Relationship to Other Projects

TMS is upstream of everything. It prescribes no technology. Downstream projects are possible implementations of principles established here.

---

## Drafting State

- `tms-architecture.md` — v0.4. All sections drafted. Figures implemented in TikZ. QC passes integrated. Ready for final polish and build testing.
- `tms-discovery.md` — v0.2. Exploratory. Covers embedding space, seed vectors, conversational refinement, phase boundary, LLM scope.
- `tms-implementation.md` — v0.1. Working draft. Covers derived meaning graph architecture, storage (Postgres + pgvector), LinkML as schema generator, query routing, domain slice with 10 competency questions, PoC scope decision, skeptical risk register.
