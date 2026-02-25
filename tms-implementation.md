---
title: "The Meaning Stack — Implementation Architecture"
subtitle: "From Interpretation Function to Derived Meaning Graph"
author: Data Publishing Team
date: 2026-02-15
version: 0.1
status: working-draft
---

**v0.1 — Working Document**

*Companion to tms-architecture.md (theory) and tms-discovery.md (discovery model). This document bridges both toward implementation.*

---

## 1. The Problem This Document Solves

The architecture paper derives a four-parameter interpretation function and six invariants. The discovery paper sketches how HNSW embeddings and taxonomy structures combine for semantic navigation. Neither specifies how to *build* it — what stores the bindings, what runs the queries, how the curated and similarity-based layers compose at runtime.

Three candidate architectures were evaluated and rejected:

**CozoDB** offered walkable HNSW layers via Datalog virtual relations — the most theoretically direct implementation. Rejected: the project is effectively unmaintained, making it an unacceptable single point of failure.

**Datahike + Proximum** (replikativ ecosystem) offered Clojure-native Datalog with HNSW via a coherent, actively maintained stack. The similarity layer, however, is black-box top-k search — no graph topology access. Proximum has since shipped officially (v0.1.5, January 2026) with a documented Clojure and Java API; the public interface confirms the assessment (`prox/search` returns ranked ID/distance pairs, with no layer traversal or graph topology access). Rejected for the prototype, though it remains a viable migration target if recursive query patterns prove central — the replikativ ecosystem (Datahike for Datalog, Proximum for ANN, Scriptum for full-text, konserve for pluggable storage) is now a shipping stack rather than a speculative one.

**Postgres + pgvector + middleware** offered operational safety but pushed all interesting logic — recursive traversal, perspective-hierarchy resolution — into application code, disconnecting it from the query language.

All three share a deeper flaw: they treat the HNSW index as a graph to be walked. This is a category error. HNSW layer topology is an artifact of the indexing algorithm (exponentially decaying node density for logarithmic search). It optimizes retrieval, not meaning. Walking layer 3 vs layer 0 doesn't mean "coarse meaning vs fine meaning" — it means "nodes assigned to a sparser subgraph during index construction." The correlation with semantic resolution is incidental, not structural.

This document describes the architecture that resolves the flaw.

---

## 2. Option 4: The Derived Meaning Graph

The resolution separates three concerns that the rejected options conflate:

**Candidate generation.** An ANN index (any implementation — pgvector, Proximum, hnswlib, FAISS) takes a query vector and returns approximate nearest neighbors. This is a library call, not an architectural commitment. The index is opaque and replaceable.

**Semantic topology.** Nearest-neighbor results are *materialized* into an explicit `meaning_edges` table: source, target, distance, model version, timestamp. These edges are first-class data — inspectable, versionable, queryable. They carry domain semantics (confidence, provenance, as-of time) that the ANN index structurally cannot.

**Logical inference.** Recursive traversal and rule evaluation operate over the meaning graph uniformly — whether edges originate from curated authorship or materialized similarity. Recursive CTEs or Datalog; the pattern is the same either way.

### The unification

The architecture paper's discovery document introduced a duality: authoritative structure (taxonomies, typed relationships, authored mappings) vs. adaptive similarity (embeddings, proximity graphs, usage-weighted connections). The earlier working terms were *skeleton* and *flesh* — evocative but misleading, because they imply two separate structures bolted together. The better name is **frame and body**. The frame is rigid, load-bearing, deliberately placed — curated hierarchies, typed relations, authored mappings. The body is continuous, navigable, what you actually move through — the surface of similarity and proximity that gives the frame shape and reach.

Option 4 goes further: it builds a unibody. There is one graph. Its edges differ in provenance and confidence:

| Property | Authored edges | Derived edges |
|---|---|---|
| Origin | Human curation, schema declaration | ANN materialization, inference |
| Confidence | ≈ 1.0 (asserted) | < 1.0 (computed, with distance) |
| Lifecycle | Changed by governance process | Recomputed on embedding change |
| Examples | `broader`, `partitive`, `derivedFrom` | "these concepts are 0.12 apart in embedding space" |

Both kinds are rows in the same graph. Both carry provenance. Both participate in the same recursive queries. The distinction between curated structure and discovered similarity is a *metadata property of edges*, not an *architectural boundary between subsystems*.[^bipartite-convergence] 

This is cleaner than any of the rejected options. It is also more honest: the original duality named something real (two modes of knowledge), but its reification as two data structures was an implementation assumption, not a theoretical requirement. The interpretation function `interprets(agent, asset, concept, context) → binding` doesn't care whether the edges it traverses were authored by a taxonomist or materialized by an embedding model. It cares that they are explicit, auditable, and queryable.

### What "derived" means concretely

When a new concept is added or an embedding model changes:

1. Compute the concept's embedding vector.
2. Query the ANN index for k nearest neighbors within a distance threshold.
3. Insert rows into `meaning_edges` with the concept pair, distance, model version, and timestamp.
4. Old edges from previous model versions remain — they are historical, not deleted.

The materialization policy (eager, lazy, batch, event-driven) is a tunable operational decision, not an architectural one. At prototype scale (tens to hundreds of concepts), eager materialization on every change is trivially fast. At enterprise scale (thousands), batch with distance-threshold pruning keeps edge count at O(N × k), not O(N²).

Staleness is handled explicitly: the `as_of` and `model_version` columns make it visible, not hidden. This is better than live HNSW walking, where the current index state has no audit trail.

### Directionality as a semantic property

Edges in TMS are not uniformly directional. Some are inherently directed (`broader`, `derivedFrom`, `supersedes`), while others are naturally undirected ("concepts are semantically near").

ANN output is top-k candidate generation and is therefore directional by construction (`A -> B` does not guarantee `B -> A`). The PoC treats this as a two-step process:

1. Keep raw ANN results as directed candidate edges.
2. Materialize semantic meaning edges with an explicit directionality policy (`directed`, `undirected`, or `mutual`).

For undirected materialization, canonicalize node pairs (`min(src,dst)`, `max(src,dst)`) to avoid duplicate `(A,B)` / `(B,A)` edges. This keeps graph traversal semantics stable while preserving raw ANN behavior for diagnostics.

### Multi-resolution without HNSW layers

The one capability HNSW layers provided "for free" was multi-resolution navigation — coarse similarity at upper layers, fine-grained at lower layers. Option 4 reconstructs this explicitly: materialize edges at multiple distance thresholds, or add a `resolution` tag. Unlike HNSW layers, these resolution levels carry *domain meaning* ("same concept family" vs "same general domain" vs "loosely related") rather than being algorithmic artifacts.

---

## 3. The Storage Architecture

### Postgres as temporal data store

Interpretation bindings are immutable events:

```
interpretation_events (
    id              uuid primary key,
    agent           uri not null,
    asset           uri not null,
    concept         uri not null,
    context         uri not null,
    confidence      enum('asserted','inferred','contested'),
    tx_time         timestamptz not null default now(),
    valid_from      timestamptz,
    valid_to        timestamptz,
    provenance      jsonb not null,
    supersedes      uuid references interpretation_events(id)
)
```

Meaning edges are materialized similarity:

```
meaning_edges (
    src             uri not null,
    dst             uri not null,
    relation_type   text not null,  -- broader|derived|similar|...
    directionality  text not null,  -- directed|undirected|mutual
    distance        float not null,
    model_version   text not null,
    as_of           timestamptz not null default now(),
    resolution      text,  -- 'family', 'domain', 'loose'
    primary key (src, dst, model_version)
)
```

This is a sketch, not a final DDL contract: the key point is to encode edge semantics explicitly so traversal logic can treat directed and undirected relations correctly.

Concept hierarchy (authored edges) lives in a standard adjacency structure with SKOS-typed relations, generated from LinkML (§4).

### URIs as identity fabric

Every entity — agent, asset, concept, context — is identified by URI. This is not an RDF commitment. It is the minimal identity scheme that works across organizational boundaries without central coordination: each domain mints URIs in its own namespace, and cross-domain references compose without collision. URIs are the federation protocol at the identity level.

Important caveat: URI assignment solves identifier collision, not entity resolution. Cross-system co-reference still depends on external anchors and identity services (for example LEI, MDM, ER), represented as explicit, auditable identity bindings. See §9 in this document and Appendix B.5 in `tms-architecture.md`.

### Question-specific query routing

Not all queries need the same engine. The architecture routes by query shape:

**Direct lookup** ("what does revenue mean to Risk in regulatory context?"): a single SQL query on `interpretation_events` filtered by agent, concept, and context. Postgres handles this natively.

**Recursive traversal** ("trace all concepts transitively broader than 'auto loan profitability'"): recursive CTEs in Postgres, or a Datalog engine (Nemo, Logica) if the recursion patterns prove painful. The materialized meaning graph makes both options viable — recursive CTEs join authored and derived edges uniformly.

**Perspective analysis** ("where do Risk and Marketing disagree on the interpretation of TRANSACTIONS?"): set difference over bindings filtered by agent. If perspective hierarchies involve inheritance and override rules, ASP (Clingo) handles the non-monotonic reasoning cleanly.

**Similarity navigation** ("what concepts are near 'customer churn' that I haven't considered?"): query the ANN index for candidates, check against the materialized meaning graph, surface edges the user hasn't traversed.

This is reasoning as a library, not a platform. Each engine is a function call, not a service deployment. The storage layer (Postgres) is shared; the reasoning engines are pluggable and composable.

---

## 4. LinkML as Schema Generator

LinkML occupies a specific and bounded role: it is the *single source of truth* for schema definitions, from which multiple runtime representations are derived.

A concept like `LendingProduct` is defined once in LinkML:

```yaml
classes:
  LendingProduct:
    is_a: FinancialProduct
    class_uri: skos:Concept
    slots:
      - product_type
      - risk_category
    slot_usage:
      product_type:
        range: ProductTypeEnum
        slot_uri: skos:notation
```

From this single definition, LinkML generates:

- **Postgres DDL**: the `lending_products` table with typed columns and foreign keys.
- **JSON Schema**: for API validation and documentation.
- **SHACL shapes**: for constraint validation against the concept graph.
- **Python/Pydantic classes**: for application code.

The SKOS vocabulary appears as `slot_uri` and `class_uri` annotations — semantic metadata on the generated artifacts, not a runtime dependency. `skos:broader` becomes a self-referential foreign key in Postgres. `prov:wasAttributedTo` annotates the `agent` column on interpretation events. The URIs document what the columns *mean* in a globally interoperable vocabulary; Postgres is the engine that stores and queries them.

### What LinkML is and isn't

LinkML is a *generator*, not a catalyst. A catalyst enables a reaction without being consumed; LinkML is consumed — it becomes part of the build system, permanently. It is closer to a compiler: it transforms a high-level schema definition into multiple lower-level representations, ensuring they stay synchronized. If the schema changes, all generated artifacts change together. This eliminates the manual synchronization that causes semantic drift between documentation, validation, storage, and application code.

LinkML is also not the ontology. The ontology is the concept graph — the SKOS-structured hierarchy of domain concepts with typed relationships. LinkML is the *language in which that ontology's physical realization is specified*. The distinction matters: you can change the storage backend (from Postgres to Datahike, say) by writing a different LinkML generator, without changing the ontology.

### Why not RDF runtime?

The architecture discussion resolved this cleanly: use RDF *vocabularies* (SKOS, PROV-O, RDFS) as semantic reference, not RDF *runtime* (triple store, SPARQL, OWL reasoning).

What you lose from a real RDF runtime: RDFS subclass inference (automatic transitive closure on `broader`), SPARQL property paths, OWL consistency checking. But RDFS transitive closure is exactly what recursive CTEs or Datalog provide. SPARQL property paths are recursive graph traversal, already handled by the meaning graph. And OWL consistency checking is something TMS *doesn't want* — the entire point is that inconsistency between perspectives is legitimate, not an error to be flagged.

What you keep by using the vocabularies: precise, interoperable semantics for provenance lineage and taxonomic structure. Anyone integrating with TMS recognizes `prov:wasAttributedTo` without learning a bespoke schema. And if someone later wants to export the concept graph as RDF for interoperability, LinkML generates that serialization too — it's an export format, not an architectural commitment.

---

## 5. Positioning: Where TMS Sits

Juan Sequeda's observation that the RDF-vs-property-graph debate conflates knowledge representation with storage clarifies TMS's position. Sequeda says storage is an implementation detail. TMS agrees, and extends: so is the knowledge representation format.

Both RDF and property graphs assume that once meaning is decided, you write it down as a fact. TMS says the harder problem is upstream: the same data yields different knowledge depending on who interprets it and in what context. The `interprets` function makes that choice explicit and queryable. Its bindings can then materialize as triples, property graph edges, or relational rows — the format is downstream of the semantic choice.

The implementation architecture realizes this: Postgres stores the bindings relationally, LinkML annotates them with SKOS/PROV vocabulary, the ANN index generates similarity candidates, and the meaning graph unifies all of it into a single queryable topology. The semantic choice is the thing. Everything else is plumbing.

---

## 6. What the PoC Should Test

The architecture is designed to answer one empirical question: **is `interprets` fundamentally recursive or only occasionally recursive?**

If most queries are single-hop ("what does revenue mean in this context?"), recursive CTEs in Postgres suffice and the pragmatic path wins. If the core value requires chains — "revenue in context X resolves through perspective Y which inherits from Z which overrides binding W" — then Datalog isn't a luxury, it's load-bearing.

The PoC should:

1. Select a small cross-domain slice and define competency questions first (Route C, use-case-first).
2. Build the initial concept graph (10–20 concepts) from those questions in LinkML.
3. Implement the interpretation events and meaning edges tables in Postgres.
4. Materialize derived edges from an embedding model.
5. Write 5–10 representative queries tied directly to the competency questions: direct lookups, perspective comparisons, recursive traversals, similarity-based discovery.
6. Measure where recursive CTEs become painful. That's the signal for whether the query layer needs Datalog.

The prediction: recursive CTEs will fight on covering-graph queries across perspective hierarchies. When they do, the migration path is clear — swap the query layer to Datahike while keeping the materialized meaning-edges pattern. The pattern is the insight; the engine is interchangeable.

---

## 7. Domain and Competency Questions First

Before deciding PoC depth, make the domain slice and competency questions explicit. This keeps the implementation anchored to analyst work rather than to available tooling.

### Domain slice card (one page)

For each candidate slice, capture:

- **Decision surface**: what business decision this slice must support.
- **In-scope domains**: at least two domains with a real boundary.
- **Primary agents**: whose interpretations must coexist.
- **Primary contexts**: why the question is being asked (regulatory, risk, campaign, etc.).
- **In-scope assets**: the initial systems/tables expected to matter.
- **Boundary concepts**: the thin shared sketch (for example Party/Product/Event/Contract/Location).
- **Out-of-scope assumptions**: explicit exclusions to control drift.

### Competency question template

Use short, analyst-language questions, each represented as a CQ card:

```
CQ-ID:
Question (natural language):
Decision supported:
Primary agent(s):
Primary context(s):
Expected answer shape (metric, dimensions, grain):
Required concepts (must-have):
Likely adjacent concepts (discovery candidates):
Candidate assets (initial guess):
Done when (verifiable acceptance statement):
```

### Quality bar for the first CQ set

For the first 8–12 questions, ensure the set includes:

1. At least one question requiring recursive traversal across concept relations.
2. At least one question where two agents validly disagree (to exercise perspective coexistence).
3. At least one question where context changes the answer shape.
4. At least one question that starts ambiguous and requires discovery before resolution.

This is the minimum needed to test whether the architecture is exercising the real TMS problem rather than only the lookup case.

### Starter draft: domain slice + first CQ set (10)

Use this as a concrete starting point to replace placeholders and force early realism.

#### Domain slice card: Retail banking cards - delinquency, interventions, and reporting

- **Decision surface**: Reduce avoidable charge-offs without creating compliance or customer-treatment risk in campaigns.
- **In-scope domains**:
  - Credit risk and servicing (delinquency, hardship, collections).
  - Marketing and customer engagement (offers, suppression, channel strategy).
  - Finance and regulatory reporting (loss forecasting, complaint/fairness oversight).
- **Primary agents**: Risk analytics, Marketing analytics, Finance control, Compliance/Fair lending.
- **Primary contexts**:
  - Month-end loss forecasting.
  - Campaign planning and suppression decisions.
  - Regulatory/fairness review.
  - Daily operations monitoring.
- **In-scope assets (initial)**:
  - `account_status_daily`, `delinquency_status_history`, `payment_events`.
  - `campaign_exposure`, `offer_decision_log`, `contact_center_events`.
  - `complaint_cases`, `customer_segment_snapshot`, `portfolio_dim`.
  - `concept_catalog`, `concept_asset_bindings`, `meaning_edges`.
- **Boundary concepts**:
  - Party, Account, Product, Portfolio, Campaign, Offer, Contact Event.
  - Delinquency Event, Hardship Enrollment, Complaint Event, Policy Rule.
  - Segment, Region, Time Window, Agent Perspective, Definition Version.
- **Out-of-scope assumptions**:
  - No real-time decisioning in PoC; batch/as-of analysis only.
  - No full causal attribution for treatment effects; descriptive + comparative only.
  - No enterprise master-data unification beyond URI-level identity linking.

#### First CQ set (analyst-language)

**CQ-01**

- **Question**: Which card portfolios had the largest month-over-month increase in accounts rolling from current to 30+ DPD?
- **Decision supported**: Where to increase collections capacity.
- **Primary agent(s)**: Risk analytics, Finance control.
- **Primary context(s)**: Month-end risk review.
- **Expected answer shape**: Roll-rate metric by month x portfolio x region.
- **Required concepts**: Account, Delinquency Bucket, Portfolio, Time Period, Region.
- **Candidate assets**: `account_status_daily`, `delinquency_status_history`, `portfolio_dim`.
- **Done when**: Top portfolios and roll-rate deltas reconcile to control totals within agreed tolerance.

**CQ-02**

- **Question**: How many accounts that received retention offers entered 30+ DPD within 45 days?
- **Decision supported**: Offer suppression and targeting adjustments.
- **Primary agent(s)**: Marketing analytics, Risk analytics.
- **Primary context(s)**: Campaign performance review.
- **Expected answer shape**: Cohort conversion-style rate by campaign x segment x channel.
- **Required concepts**: Offer, Campaign Exposure, Account, Delinquency Event, Time Window.
- **Candidate assets**: `campaign_exposure`, `offer_decision_log`, `delinquency_status_history`.
- **Done when**: Cohort logic is reproducible for the last three campaigns.

**CQ-03**

- **Question**: Where do Risk and Marketing disagree on who counts as an "active customer" for card growth reporting?
- **Decision supported**: KPI definition governance and reconciliation.
- **Primary agent(s)**: Risk analytics, Marketing analytics, Finance control.
- **Primary context(s)**: Quarterly KPI governance.
- **Expected answer shape**: Set-difference counts and exemplar records by segment.
- **Required concepts**: Party, Account, Activity Event, Definition Version, Agent Perspective.
- **Candidate assets**: `customer_activity_facts`, `account_status_daily`, `definition_registry`.
- **Done when**: Disagreement set is explicit with definition clauses and impact counts.

**CQ-04**

- **Question**: For delinquent accounts, what is complaint rate by segment for regulatory reporting vs campaign planning?
- **Decision supported**: Compliance filing quality and campaign guardrails.
- **Primary agent(s)**: Compliance, Marketing analytics.
- **Primary context(s)**: Regulatory review and campaign planning.
- **Expected answer shape**:
  - Regulatory context: mandated segments and filing grain.
  - Campaign context: operational microsegments and channel grain.
- **Required concepts**: Complaint Event, Delinquency Bucket, Segment, Context.
- **Candidate assets**: `complaint_cases`, `delinquency_status_history`, `customer_segment_snapshot`.
- **Done when**: Same base population can be rendered into both context-specific answer shapes with traceability.

**CQ-05**

- **Question**: Starting from "payment stress", which downstream concept clusters (fees, reversals, hardship, delinquency) are transitively related, and where are data gaps?
- **Decision supported**: Monitoring expansion and ontology refinement.
- **Primary agent(s)**: Risk analytics.
- **Primary context(s)**: Concept-model refinement sprint.
- **Expected answer shape**: Recursive traversal paths + concept clusters + unmapped concept list.
- **Required concepts**: Concept, Meaning Edge, Relation Type, Resolution.
- **Candidate assets**: `meaning_edges`, `concept_catalog`, `concept_asset_bindings`.
- **Done when**: Depth-bounded traversal produces ranked paths and explicit unmapped concepts.

**CQ-06**

- **Question**: What early signals most often appear in the 30 days before first-time 60+ DPD, including signals we do not currently model?
- **Decision supported**: Feature backlog prioritization.
- **Primary agent(s)**: Risk modeling.
- **Primary context(s)**: Discovery and feature ideation.
- **Expected answer shape**: Ranked candidate signals with lift/confidence and support counts.
- **Required concepts**: Event Sequence, Delinquency Transition, Time Lead, Account.
- **Candidate assets**: `transaction_events`, `payment_events`, `delinquency_status_history`.
- **Done when**: Candidate list includes effect size and false-positive estimate for review.

**CQ-07**

- **Question**: Do offer-suppression rules reduce offer rates disproportionately for protected-class proxy segments?
- **Decision supported**: Fairness risk triage and rule adjustments.
- **Primary agent(s)**: Compliance/Fair lending, Marketing analytics.
- **Primary context(s)**: Pre-launch policy review.
- **Expected answer shape**: Rate deltas and confidence intervals by proxy segment.
- **Required concepts**: Offer Decision, Segment Proxy, Policy Rule, Account.
- **Candidate assets**: `offer_decision_log`, `policy_rule_versions`, `customer_segment_snapshot`.
- **Done when**: Disparity report is attributable to specific rule versions.

**CQ-08**

- **Question**: Which delinquency definitions are overridden by regional teams, and how do overrides change reported roll rates?
- **Decision supported**: Definition governance and override policy.
- **Primary agent(s)**: Central risk governance, regional risk leads.
- **Primary context(s)**: Monthly governance review.
- **Expected answer shape**: Override matrix + metric deltas by region.
- **Required concepts**: Perspective Hierarchy, Definition Override, Delinquency Bucket, Region.
- **Candidate assets**: `definition_registry`, `override_events`, `delinquency_metrics_mart`.
- **Done when**: Inherited vs overridden outputs are comparable for all regions in scope.

**CQ-09**

- **Question**: Which delinquent customers contacted in the last 14 days still received outbound acquisition offers?
- **Decision supported**: Operational control remediation.
- **Primary agent(s)**: Operations control, Marketing operations.
- **Primary context(s)**: Daily control monitoring.
- **Expected answer shape**: Incident count and customer/account list by campaign x channel x region.
- **Required concepts**: Contact Event, Campaign Exposure, Delinquency Status, Party, Channel.
- **Candidate assets**: `contact_center_events`, `campaign_exposure`, `account_status_daily`, `consent_registry`.
- **Done when**: Incident list is reproducible and categorized by root-cause pattern.

**CQ-10**

- **Question**: Which concepts near "financial hardship" moved most between embedding model versions, and which CQ answers changed because of it?
- **Decision supported**: Embedding release go/no-go.
- **Primary agent(s)**: Data science, Risk analytics.
- **Primary context(s)**: Model release review.
- **Expected answer shape**: Edge-drift metrics + impacted CQ IDs.
- **Required concepts**: Concept, Meaning Edge, Model Version, CQ Dependency.
- **Candidate assets**: `meaning_edges`, `cq_concept_dependencies`, `model_release_log`.
- **Done when**: Drift report links concept movement to measurable CQ output changes.

Coverage check against quality bar:

1. Recursive traversal: CQ-05.
2. Valid agent disagreement: CQ-03 and CQ-08.
3. Context-dependent answer shape: CQ-04.
4. Ambiguous/discovery-first question: CQ-06.

---

## 8. Scope Depth Decision: Concepts-to-Tables or End-to-End SQL

After the first CQ set is drafted, decide PoC depth explicitly.

### Scope A: Concepts -> Tables (semantic coverage PoC)

Goal: prove interpretation-side value first.

Artifacts:

- CQ cards linked to concept graph nodes.
- Interpretation bindings with provenance/confidence metadata.
- Bidirectional traceability queries (concept -> assets and asset -> concepts).
- Initial meaning-edge materialization and traversal behavior.

### Scope B: Concepts -> Tables -> SQL (deterministic boundary PoC)

Goal: test the phase boundary from fuzzy interpretation to deterministic computation.

Additional artifacts:

- Coverage-graph construction from confirmed bindings.
- Deterministic query assembly from coverage subgraph.
- Repeatable evaluation on a fixed CQ suite.

### Decision gates (indicative, not contractual)

Use these as steering signals, not hard pass/fail criteria:

- If concept churn across CQ revisions remains high, stay in Scope A.
- If CQ answer shapes stabilize and mappings are mostly agreed, move to Scope B.
- If most value comes from discovery/refinement conversations, deepen Scope A before adding SQL generation.
- If disputes shift from "what does this mean?" to "is this the right computed result?", move to Scope B.
- If identity resolution is unresolved for CQ-critical joins, defer Scope B and keep focus on Scope A + identity anchoring.

In short: choose Scope A to learn the semantics; choose Scope B to verify the phase boundary.

---

## 9. Skeptical Risk Register (PoC-critical)

Two risks can invalidate otherwise good PoC results. Treat them as first-class evaluation items, not side notes.

### Risk 1: Phase boundary failure ("perfectly wrong SQL")

The boundary from fuzzy interpretation (LLM/vector candidate generation) to deterministic SQL is the most fragile point in the stack. If confirmed bindings are wrong, SQL can be internally correct and still semantically wrong.

Primary failure modes:

- False-confidence confirmation: low-quality bindings marked as settled.
- Hidden coverage gaps: required concepts missing from the coverage graph.
- Premature determinization: unresolved ambiguity collapsed too early.

Controls for the PoC:

1. Require binding state transitions (`candidate -> reviewed -> asserted|contested`) with agent and provenance metadata.
2. Gate SQL generation on coverage checks: every CQ-required concept must map to at least one asserted binding.
3. Block deterministic query assembly when contested bindings remain on CQ-critical paths; emit an explicit "insufficient semantic certainty" outcome instead.
4. Always emit an explanation bundle with each query run:
   - concept path used,
   - bindings selected/excluded,
   - unresolved or contested nodes.

PoC evidence that this risk is controlled:

- Inject at least one known-bad binding and verify that the gate blocks or degrades output to a non-deterministic warning path.
- For each CQ in scope, record binding precision/recall against a reviewed mini-gold set before enabling SQL generation.

### Risk 2: Identity prerequisite failure ("identity gap swallows meaning gap")

TMS assumes identifiable agents, assets, and concepts; cross-system analysis additionally depends on entity identity being sufficiently resolved. If identity is weak, semantic interpretation quality cannot compensate.

This aligns with the architecture paper's position in `tms-architecture.md` Appendix B.5: identity is a prerequisite layer and should be represented as explicit, auditable bindings rather than implicit assumptions.

Primary failure modes:

- Cross-system joins on local IDs that are not truly co-referent.
- Silent mixing of entity scopes (legal entity vs business unit vs household).
- One-size-fits-all identity assertions applied outside their valid context.

Controls for the PoC:

1. Treat identity outputs (LEI, MDM, ER services) as external inputs, not as solved by TMS.
2. Represent identity assertions as first-class records with agent/context/confidence/provenance, parallel to interpretation bindings.
3. Mark each CQ as `identity-critical` or `identity-light`; for identity-critical CQs, require an approved anchor strategy before cross-asset joins.
4. Support context-scoped identity equivalence (role-based), and surface conflicts instead of auto-merging.

PoC evidence that this risk is controlled:

- Maintain a small identity test pack (known same-entity and known different-entity pairs) and run it before CQ evaluations.
- For every CQ result using cross-system joins, publish the identity assumptions and unresolved conflicts as part of the audit output.

---

## Footnotes

[^bipartite-convergence]: **Convergent evidence from agentic memory research.** Pavlyshyn (2026) arrives at a structurally similar architecture from the orthogonal problem of modeling humanlike agent memory. Starting from the limitations of RDF triples and progressing through hypergraphs and metagraphs, he concludes that a *bipartite layered graph* — where edges are promoted to first-class nodes (E-nodes) that can themselves be connected and queried — is the practical substrate that approximates metagraph expressiveness on conventional databases. This is structurally isomorphic to TMS's `meaning_edges` table: both treat the relationship between two entities as a reified, inspectable row rather than an opaque arc.

    Three points of convergence are worth noting. First, the bipartite framing validates the reification choice independently: it is not a Postgres workaround but a principled response to the need for queryable, composable relationships. Second, Pavlyshyn's multipartite extension — where Layer 3 "S-nodes" group Layer 2 hyperedge-nodes into subgraph-level structures — maps loosely to TMS's `context` parameter in `interprets(agent, asset, concept, context)`. If organizational perspectives were reified as S-nodes rather than plain context identifiers, cross-perspective structural analysis (overlap, inheritance, conflict) would become directly queryable. Whether this is in scope for TMS is an open question. Third, the article hints at integrating temporal learning — graph structure evolving as the agent accumulates experience — which is consistent with TMS's event-sourced interpretation bindings and the `as_of` / `model_version` columns on meaning edges, though TMS does not yet specify how accumulated bindings should feed back into edge weights.

    The article's principal gap is that it treats all edges as binary presence/absence and does not address edge weight as a semantic primitive. In TMS, `distance` on derived edges and `confidence` on interpretation bindings are first-class properties that participate in traversal decisions — a concept near a target but low-confidence is treated differently from one that is distant but asserted. The bipartite structure is necessary but not sufficient: without weights, the graph cannot express degrees of relevance, and traversal becomes depth-first rather than meaning-first.

    Source: Volodymyr Pavlyshyn, "From Triples to Metagraphs: Modeling Humanlike Agentic Memory with Complex Graph Structures," Medium, February 2026. <https://volodymyrpavlyshyn.medium.com/from-triples-to-metagraphs-modeling-humanlike-agentic-memory-with-complex-graph-structures-fa4e71e47bb7>

---

## Appendix: Tool Radar

*Loose collection of tools flagged as potentially relevant to TMS. Not evaluated, not endorsed — just noted here so they don't get lost.*

**LadybugDB** (<https://ladybugdb.com>) — Active continuation of the Kùzu embedded graph database (Kùzu itself came up independently in earlier architecture evaluation for its Cypher support and embedded deployment model). LadybugDB is the live successor project and deserves evaluation before any PoC commit on the query layer.

Pavlyshyn (2026b) demonstrates the full TMS unibody graph expressed natively in LadybugDB/Kùzu Cypher. Three findings are directly relevant:

*Schema-level bipartite enforcement.* Two polymorphic rel tables — `CONNECTS (FROM EntityNode TO edge-node types)` and `BINDS (FROM edge-node types TO EntityNode)` — enforce the bipartite constraint at write time, not by convention. Any entity-to-entity direct arc is rejected at insert. TMS implements the same structure in Postgres by convention; LadybugDB would enforce it by schema.

*Meta layer for reified contexts.* The schema's `layer: 'meta'` with `kind: 'edge-ref'` nodes enables relations-about-relations directly queryable in Cypher. This is a concrete implementation path for the open question in footnote [^bipartite-convergence]: if TMS's `context` parameter needs to participate in graph traversal (e.g., context subsumption, perspective inheritance), reifying it as a meta-layer entity rather than a scalar URI is the natural move in this model.

*Temporal soft-expiry uniformly on edge-nodes.* `learned_at`/`expired_at` on every edge-node (not just entity nodes) produces the same historical-state pattern as TMS's `as_of`/`model_version` on `meaning_edges`, but with a uniform query idiom across all node types rather than per-column filters.

The traversal idiom `(Entity)-[:CONNECTS]->(EdgeNode)-[:BINDS]->(Entity)` with Cypher variable-length paths would handle TMS's recursive traversal patterns more naturally than Postgres recursive CTEs — directly relevant to the PoC's central empirical question (§6). Source: Volodymyr Pavlyshyn, "Semantic Spacetime in LadybugDB: Hypergraphs, Metagraphs, and Memory — Without Leaving Cypher," Medium, February 2026. <https://volodymyrpavlyshyn.medium.com/semantic-spacetime-in-ladybugdb-hypergraphs-metagraphs-and-memory-without-leaving-cypher-b753bf7e8464>

**Pometry** (<https://www.pometry.com>) — Graph analytics library, likely relevant if TMS's event-sourced interpretation bindings ever require temporal graph analysis (e.g., how perspective disagreements evolve over time, or which concept clusters gain/lose centrality across binding history).

**Prometheux** — Flagged by a colleague; not yet evaluated. To be described when more detail is available.
