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

**Datahike + Proximum** (replikativ ecosystem) offered Clojure-native Datalog with HNSW via a coherent, actively maintained stack. The similarity layer, however, is black-box top-k search — no graph topology access. Rejected for the prototype, though it remains a viable migration target if recursive query patterns prove central.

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

Both kinds are rows in the same graph. Both carry provenance. Both participate in the same recursive queries. The distinction between curated structure and discovered similarity is a *metadata property of edges*, not an *architectural boundary between subsystems*. 

This is cleaner than any of the rejected options. It is also more honest: the original duality named something real (two modes of knowledge), but its reification as two data structures was an implementation assumption, not a theoretical requirement. The interpretation function `interprets(agent, asset, concept, context) → binding` doesn't care whether the edges it traverses were authored by a taxonomist or materialized by an embedding model. It cares that they are explicit, auditable, and queryable.

### What "derived" means concretely

When a new concept is added or an embedding model changes:

1. Compute the concept's embedding vector.
2. Query the ANN index for k nearest neighbors within a distance threshold.
3. Insert rows into `meaning_edges` with the concept pair, distance, model version, and timestamp.
4. Old edges from previous model versions remain — they are historical, not deleted.

The materialization policy (eager, lazy, batch, event-driven) is a tunable operational decision, not an architectural one. At prototype scale (tens to hundreds of concepts), eager materialization on every change is trivially fast. At enterprise scale (thousands), batch with distance-threshold pruning keeps edge count at O(N × k), not O(N²).

Staleness is handled explicitly: the `as_of` and `model_version` columns make it visible, not hidden. This is better than live HNSW walking, where the current index state has no audit trail.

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
    distance        float not null,
    model_version   text not null,
    as_of           timestamptz not null default now(),
    resolution      text,  -- 'family', 'domain', 'loose'
    primary key (src, dst, model_version)
)
```

Concept hierarchy (authored edges) lives in a standard adjacency structure with SKOS-typed relations, generated from LinkML (§4).

### URIs as identity fabric

Every entity — agent, asset, concept, context — is identified by URI. This is not an RDF commitment. It is the minimal identity scheme that works across organizational boundaries without central coordination: each domain mints URIs in its own namespace, and cross-domain references compose without collision. URIs are the federation protocol at the identity level.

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

1. Implement the interpretation events and meaning edges tables in Postgres.
2. Define a small concept hierarchy (10–20 concepts) in LinkML, spanning at least two domains.
3. Materialize derived edges from an embedding model.
4. Write 5–10 representative queries: direct lookups, perspective comparisons, recursive traversals, similarity-based discovery.
5. Measure where recursive CTEs become painful. That's the signal for whether the query layer needs Datalog.

The prediction: recursive CTEs will fight on covering-graph queries across perspective hierarchies. When they do, the migration path is clear — swap the query layer to Datahike while keeping the materialized meaning-edges pattern. The pattern is the insight; the engine is interchangeable.
