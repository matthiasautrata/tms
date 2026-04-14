---
title: "Discovery as Navigation in Interpretation Space"
subtitle: "From User Intent to Deterministic Query — Implementation Ideas"
author: Data Publishing Team
date: 2026-02-15
version: 0.2
status: exploratory
bibliography: references.bib
csl: chicago-author-date.csl
reference-section-title: References
---

## 1. The Problem

A user has a question. The system has data. Between them lies interpretation — the structured act of figuring out what data means in the context of the question. The Meaning Stack formalizes this as the four-parameter interpretation function:

> `interprets(agent, asset, concept, context) → binding`

But writing a general algorithm for `interprets` is not realistic. Semantics is ultimately something that happens in the head of the observer. What we *can* do is build an environment where interpretations are discoverable, comparable, and refinable — where a good-enough approximation serves most of the time and human judgment handles the rest.

This document sketches a mechanism for doing so, grounded in vector embeddings of the interpretation space. The core insight: two evaluations of `interprets` are semantically close if their structured representations are close in vector space. This shifts the problem from "compute the right binding" to "construct a space where proximity is meaningful."

---

## 2. Structured Parameters, Not Scalars

Each parameter of `interprets` is a structure, not a scalar:

- **Agent**: role, organizational unit, authority scope, expertise domain. Not a name — a position in an organizational topology.
- **Asset**: type, lineage, domain classification, granularity. Not a database key — a described artifact with provenance.
- **Concept**: a position in a taxonomy, with related concepts, abstraction level, and sibling/parent relationships. Not a label — a *region* in concept space, carrying candidate concepts from a taxonomy.
- **Context**: purpose, regulatory regime, time horizon, audience. Still the least specified of the four — but at minimum, the answer to "why is the agent looking at this asset through this concept?"

An evaluation of `interprets` is therefore a structured 4-tuple. Embedding it means embedding this structure, preserving the relationships that matter: two agents in the same role should be close; two concepts with a common parent should be closer than two in different branches; two contexts with the same regulatory regime should cluster.

This is consistent with Gärdenfors's conceptual space theory, which gives concepts geometric and metric structure. We extend the same principle to the entire interpretation act: not just concepts, but the *act of interpreting* has geometric structure.

---

## 3. The Embedding Space

Given a candidate embedding scheme for interpretation tuples, the space of all existing bindings — every recorded evaluation of `interprets` — forms a point cloud. This cloud has structure:

- **Clusters** correspond to communities of practice: a risk team's interpretations of mortgage assets cluster together; marketing's view of the same assets forms a different cluster.
- **Gaps** between clusters reveal where perspectives diverge — exactly the places where semantic conflict lives.
- **Density** indicates consensus: a dense region means many agents, in many contexts, have converged on similar interpretations.

The mechanism for navigating this space is approximate nearest-neighbor (ANN) search. Any performant ANN implementation — HNSW, IVF, graph-based, tree-based — serves as a candidate generator: given a query vector, return the k nearest points. The choice of index is an engineering decision, not an architectural one. What matters is what happens *after* candidates are returned.

A tempting but incorrect move is to treat the internal structure of the ANN index as semantically meaningful — for instance, reading HNSW's hierarchical layers as an abstraction hierarchy where upper layers are "coarse concepts" and lower layers are "fine-grained details." This is a category error. HNSW layer topology is an artifact of the indexing algorithm: nodes are assigned to layers by exponentially decaying probability to achieve logarithmic search time. The correlation between layer position and semantic resolution is incidental, not structural. Walking layer 3 vs layer 0 means "sparser subgraph" not "coarser meaning."

Multi-resolution navigation — the ability to explore at different levels of semantic granularity — is a real requirement (it parallels the "fractal nature of discovery" described in the TMS paper). But it must be reconstructed explicitly rather than borrowed from index internals. The implementation document (`tms-implementation.md`) resolves this through materialized meaning edges with domain-meaningful resolution tags: edges at different distance thresholds carry labels like "same concept family," "same domain," or "loosely related." Unlike HNSW layers, these resolution levels carry domain semantics and are inspectable, versionable, and queryable.

Prior work in the Semantipolis project validated the hybrid approach: HNSW for fuzzy proximity combined with SKOS/LinkML taxonomies for authoritative structure. Neither pure neural nor pure symbolic search is sufficient alone. The taxonomy constrains the embedding, preventing drift and providing auditability. The embedding enables fuzzy discovery, handling "I don't know exactly what I'm looking for."

This yields a general design principle worth naming: **frame and body**. The frame is the curated, authoritative structure — taxonomies, typed relationships, authored mappings. It is rigid, load-bearing, deliberately placed: it defines what *can* exist and how things relate. The body is the adaptive, similarity-based layer — embeddings, proximity graphs, usage-weighted connections. It is continuous, navigable, what you actually move through: it captures what *activates* for a given query. Neither is subordinate. Frame without body is exposed scaffolding: it can only find what has been explicitly connected, and it fails on any formulation its authors did not anticipate. Body without frame collapses: it surfaces plausible-looking associations with no auditability, no correction mechanism, and no way to distinguish a genuine semantic relationship from an embedding artifact. The frame provides the constraints within which the body operates; the body provides the navigability that the frame alone cannot achieve.

---

## 4. From Utterance to Seed Vector

A user's initial prompt is an implicit, partial, noisy evaluation of `interprets`. The user hasn't decomposed their intent into four parameters — but the information is latent:

> "I need to understand our mortgage exposure by region"

- **Agent**: implicit — the user's role and organizational context
- **Concept**: sketched — "mortgage exposure," "region"
- **Context**: partially implied — probably risk or regulatory reporting
- **Asset**: unknown — this is what the user is looking for

The system constructs an initial seed vector `i₀` by:

1. Analyzing the utterance (LLM-assisted: extract concepts, infer intent).
2. Enriching with known agent context (role, org unit, prior sessions).
3. Projecting into interpretation space: `i₀ = embed(prompt + agent_context)`.

`i₀` is not a clean tuple. It is a projection of natural language into the same space where explicit `interprets` bindings live. It does not need to be precise. It needs to be *close enough* to land in the right neighborhood.

The quality of `i₀` depends heavily on how much agent context the system injects. A bare prompt — "mortgage exposure" — could land almost anywhere. The same prompt enriched with "Risk analyst, Basel III context, quarterly reporting cycle" lands in a much tighter neighborhood. The system's utility scales with how much it already knows about the agent.

---

## 5. Discovery by Partial Specification

With `i₀` placed in interpretation space, discovery reduces to nearest-neighbor search with fixed and free dimensions:

| Fix | Vary | Question |
|-----|------|----------|
| agent, context | asset, concept | "What's relevant to my problem?" |
| agent, context, concept | asset | "I know what I mean — where's the data?" |
| asset | agent, concept, context | "Who else uses this, and how?" |
| concept | asset, agent, context | "What are the materializations and perspectives on this idea?" |

Each row is a *slice* through the same space. No new machinery — just which dimensions are pinned and which are searched over. This is how analysts actually work: they start from who they are and what they're trying to do, and navigate outward. The embedding makes that navigation computable.

The concept parameter deserves special attention. Because concept is not a single node but a region in taxonomy space, even "fixed" has width. Searching with concept pinned to "mortgage exposure" implicitly includes nearby concepts: "secured lending," "collateral valuation," "delinquency." The taxonomy backbone provides controlled fuzziness — broadening or narrowing is movement along the taxonomy, not a parameter change.

**Sparsity matters.** The space is high-dimensional and mostly empty. Real interpretations cluster because most agents never touch most assets. The useful structure lives in the clusters and the gaps between them. This argues for approximate nearest-neighbor search over exhaustive search — the index is a performance optimization, not a semantic structure — and it means embedding quality matters most at cluster boundaries, exactly where it is hardest to get right.

---

## 6. Conversational Refinement

The initial seed `i₀` is rarely precise enough to resolve to a single answer. But it lands in a *neighborhood*, and that neighborhood generates conversation.

**Disambiguation by showing the neighborhood.** "Mortgage exposure" lands near several clusters. Instead of guessing, the system presents them: "I see three areas near your query — conforming loan performance, commercial real estate exposure, and securitization pipeline. Which direction?" Each option is a real cluster of existing bindings, not a hallucinated suggestion.

**History as trajectory.** A user's past sessions are a sequence of prior `iₙ` vectors. That sequence has direction. If recent sessions moved from broad portfolio analysis toward specific default-risk queries, the system can anticipate: "You've been narrowing toward credit loss — continue, or new thread?" History becomes a prior on the user's intent.

**Social knowledge.** Other agents' bindings in the same neighborhood are visible. "Two colleagues in your group recently worked with the HELOC delinquency dataset in a Basel III context." This is not surveillance — it is reporting what exists nearby in interpretation space. The same proximity mechanism that finds assets finds collaborators and precedent.

**Structured alternatives from the taxonomy.** The frame provides *systematic* alternatives, not just nearest neighbors. "You said conforming loans. Sibling concepts: jumbo, ARM, HELOC. Parent: residential mortgage products." Frame knowledge enriches body-based navigation with the relational structure of the domain.

Each interaction sharpens the embedding. The user says "no, not retail — commercial." That's a correction vector: `i₁ = i₀ + δ`. The refinement loop is gradient descent through interpretation space, steered by human judgment. The trajectory `i₀ → i₁ → i₂ → …` *is* the fractal nature of discovery made computable.

**The system improves by being used.** Every completed session that ends in "yes, this is what I needed" is a new binding that populates the space. More bindings mean denser neighborhoods, better disambiguation, richer social context. No model retraining — just more points in interpretation space.

---

## 7. The Phase Boundary: From Interpretation to Computation

There is a clean boundary between two fundamentally different regimes:

**Before the boundary** — interpretation. Fuzzy, probabilistic, human-in-the-loop. Embeddings, ANN candidate generation, dialogue, LLM. The user and the system are collaboratively resolving what the question means and what data is relevant.

**After the boundary** — computation. Deterministic, mechanical, auditable. Graph algorithms, coverage analysis, SQL generation. The question is resolved; what remains is assembling the answer.

The handoff point is a *confirmed set of concept-asset bindings* — an agreed, explicit set of evaluated `interprets` tuples. Once this exists, the remaining steps are deterministic. The ANN-based candidate generation described in §3–§5 operates as the `fetch_candidates()` step within the `LayerTransformer` of the Abstract Answer Graph pipeline specified in `tms-design.md §5`: ANN surfaces proximity-based candidates; the AAG's rule layer then filters, scores, and promotes them through successive abstraction levels. The two approaches are complementary, not competing — embedding-space navigation handles the fuzzy, human-in-the-loop interpretation side; the AAG handles the deterministic refinement once the intent is sufficiently resolved.

1. **Concept set is fixed.** The dialogue produced an agreed set of concepts from the taxonomy.
2. **Concept-to-logical-asset mappings are authoritative.** These are frame bindings — explicit, authored, curated.
3. **The logical assets form a subgraph.** Tables, relationships (foreign keys, join paths), attributes.
4. **Coverage is a graph problem.** Find the minimal subgraph that covers all required concepts — a Steiner tree or minimum spanning subgraph over the schema graph.
5. **SQL generation is template expansion.** The covering graph *is* the FROM/JOIN clause. The concepts determine SELECT and WHERE. Aggregation follows from context (reporting period, grouping dimensions).

No LLM is needed at this stage. No fuzziness. The covering graph is the query plan expressed in domain terms, and its translation to SQL is mechanical.

This has a direct implication for error diagnosis: if the generated SQL is wrong, the bug is almost never in generation — it is in the interpretation that preceded it. Fix the bindings; the SQL fixes itself.

The phase boundary is not just a theoretical claim. Prior experimental work tested this architecture on 24 business questions spanning multiple domains: the deterministic side — coverage analysis and SQL generation from confirmed concept-asset bindings — produced zero errors. Every failure traced to the interpretation side: ambiguous concepts, missing bindings, incomplete coverage. This is the expected pattern if the boundary is correctly placed. It also implies that investment should concentrate on the interpretation side, where the hard problems live, rather than on generation, which is mechanical once the bindings are right.

---

## 8. Where the LLM Earns Its Keep

The LLM is essential in two places and unnecessary everywhere else:

1. **Utterance analysis** (§4). Decomposing the initial prompt into candidate concepts, inferring intent, identifying implicit context. This is inherently linguistic work.
2. **Dialogue refinement** (§6). Generating natural-language disambiguation questions, interpreting the user's corrections, explaining why certain alternatives exist. This is conversational work.

Everything else — embedding construction, nearest-neighbor search, taxonomy traversal, graph coverage, SQL generation — is better served by purpose-built algorithms. The LLM is expensive, non-deterministic, and unnecessary for structured computation. Use it where language understanding is required; keep it out of the data path.

---

## 9. Summary: The Pipeline

```
utterance                         confirmed bindings
    │                                     │
    ▼                                     ▼
┌────────────┐   ┌───────────┐   ┌────────────────┐   ┌───────────┐
│ LLM-assist │──▶│ embed i₀  │──▶│ search + refine │──▶│ covering  │──▶ SQL
│ decompose  │   │ seed      │   │ dialogue loop   │   │ graph     │
└────────────┘   └───────────┘   └────────────────┘   └───────────┘
 interpretation ◀──────────────────────────▶ computation
 fuzzy, human-in-the-loop                   deterministic
```

The left side converges toward a point in interpretation space. The right side computes from that point. The boundary — confirmed bindings — is where `interprets` moves from approximate to authoritative.

---

## 10. Open Questions

- **Embedding scheme.** Embed the 4-tuple as a unit (captures interaction effects) or embed parameters separately and compose (more modular, loses gestalt)? Likely needs empirical comparison.
- **Distance metric.** Agent-distance and concept-distance mean different things. The distance function may itself need to be context-parameterized — which is either elegant recursion or a warning sign.
- **Context formalization.** Context remains the least specified parameter. At minimum: purpose, regulatory regime, time horizon, audience. But the boundaries are unclear.
- **Cold start.** The space is only useful once populated with enough bindings. Initial seeding strategy — import from existing catalogs? Bootstrap from schema metadata? — needs design.
- **Correction dynamics.** How exactly does `iₙ₊₁ = iₙ + δ` work? Is δ a vector in the same space? A re-embedding from updated parameters? This is mechanically underspecified.
- **Relation to prior work.** The frame/body architecture validated in the Semantipolis project is a partial implementation of this design. The key ideas — hybrid symbolic/neural navigation, materialized proximity graphs, the phase boundary between fuzzy interpretation and deterministic computation — have been absorbed into this document. An earlier version of this section treated HNSW index layers as a source of multi-resolution semantic structure; this was a category error corrected in the implementation architecture. See `tms-implementation.md` for the current resolution: ANN is opaque candidate generation, similarity results are materialized as explicit meaning edges with domain-meaningful resolution tags, and frame and body unify into a single graph whose edges differ in provenance and confidence rather than in kind.
