## Executive Summary

**Question**: Which storage and query paradigm best supports the TMS meaning graph — a unified, typed, weighted edge structure that must support both simple traceability and recursive, confidence-weighted semantic traversal?

**Finding**: All four paradigms handle traceability equally. Recursive traversal with accumulated path weights is where they diverge — and only Datalog supports it natively.

| Capability | PostgreSQL | SPARQL 1.1 | SPARQL + GraphDB | TypeDB | Nemo/Datalog |
|---|---|---|---|---|---|
| Simple traceability | ✓ | ✓ | ✓ | ✓ | ✓ |
| Transitive closure | Recursive CTE | Property paths | `path:search` SERVICE | Inference rules | Recursive rules |
| Path weight accumulation | ✗ | ✗ | ✗ | ✗ | ✓ native |
| Cycle prevention | Manual | Automatic | Automatic | Automatic | Automatic |
| Edge weight filter during traversal | In CTE `WHERE` | ✗ | ✗ documented | In rule body | In rule body |
| Edge metadata (weight, provenance) | Columns | Reification — verbose | RDF-star — concise | `owns` on relations | Predicate arity |
| Schema ceremony | Low | Low | Low | High | None |
| Standards / lock-in | SQL:1999 | W3C | Proprietary Enterprise | Proprietary | Academic |

**Takeaways**

- A precomputed similarity matrix lookup is trivially equal across all paradigms. It is the wrong differentiating query.
- The correct differentiating query is recursive traversal of a live meaning graph with path weight accumulation (product of edge weights along a chain).
- PostgreSQL recursive CTEs work but require manual cycle guards, edge normalization, and a depth backstop — scaffolding that must be rebuilt for each new traversal pattern.
- Standard SPARQL handles reachability cleanly via property paths but cannot aggregate path weights at any hop depth.
- GraphDB extensions (RDF-star + `path:search` SERVICE) close the ergonomics gap but not the weight accumulation gap. Enterprise license required.
- TypeDB inference rules match Datalog's ergonomics on traversal but share SPARQL's weight limitation: derived relations do not carry numeric attributes.
- Nemo/Datalog is the only paradigm where transitive closure, weight filtering, and path weight accumulation are all expressed declaratively in one rule with no caller scaffolding.

**Implication for TMS**: Postgres handles direct lookup and bounded recursion. Route to a Datalog engine (Nemo, Logica) for confidence-weighted traversal over the same materialized meaning graph. This is a routing decision, not an architectural replacement.

---

## Task

Design a data model and queries across four paradigms — Postgres, RDF/Turtle, TypeDB, Nemo (Datalog) — to represent:

- **Concepts**: a SKOS-like concept scheme
- **Logical models**: related to one or more concepts (many-to-many)
- **Physical models**: implementing one or more logical models
- **Meaning edges**: typed, weighted, provenance-bearing relationships between entities (`similar`, `broader`, `maps_to`, `implements`)

Two queries must be supported:

1. **Traceability**: given a physical asset, which concepts does it implement?
2. **Recursive semantic traversal**: starting from a concept, find all physical assets semantically reachable by following similarity edges transitively, with path weight as the product of edge weights along each chain.

The recursive traversal is the differentiating query. Lookup on a precomputed similarity matrix is trivially equal across all four paradigms.

## Answer

The key modeling decision is a **unified meaning graph**: a single edge structure with typed relationships and provenance metadata, rather than separate tables per relation type. Authored edges (human-curated taxonomy) and derived edges (embedding-similarity) participate in the same recursive queries. The `relation_type` column is what distinguishes them.

### Sample Dataset

| Entity | Type |
|--------|------|
| `Mortgage-Risk` | Concept |
| `Credit-Risk` | Concept |
| `Default-Probability` | Concept |
| `Mortgage-LM` | Logical Model |
| `Credit-Risk-LM` | Logical Model |
| `MortgageTable` | Physical Model |
| `RiskMetricsView` | Physical Model |

| Edge | Relation | Weight | Provenance |
|------|----------|--------|------------|
| Mortgage-Risk → Credit-Risk | similar | 0.85 | derived |
| Credit-Risk → Default-Probability | similar | 0.78 | derived |
| Mortgage-LM → Mortgage-Risk | maps_to | — | authored |
| Credit-Risk-LM → Credit-Risk | maps_to | — | authored |
| Credit-Risk-LM → Default-Probability | maps_to | — | authored |
| MortgageTable → Mortgage-LM | implements | — | authored |
| RiskMetricsView → Credit-Risk-LM | implements | — | authored |

Expected traversal result from `Mortgage-Risk`:

| Physical Asset | Via Concept | Path Weight | Hops |
|---------------|-------------|-------------|------|
| MortgageTable | Mortgage-Risk | 1.000 | 0 |
| RiskMetricsView | Credit-Risk | 0.850 | 1 |
| RiskMetricsView | Default-Probability | 0.663 | 2 |

---

## 1. Relational (PostgreSQL)

### Schema

```sql
CREATE TABLE concepts (
    id TEXT PRIMARY KEY,
    pref_label TEXT
);

CREATE TABLE logical_models  (id TEXT PRIMARY KEY);
CREATE TABLE physical_models (id TEXT PRIMARY KEY);

-- Unified meaning graph: authored and derived edges in one structure.
-- relation_type distinguishes 'similar', 'broader', 'maps_to', 'implements'.
-- Structural edges (maps_to, implements) have NULL weight.
CREATE TABLE meaning_edges (
    src           TEXT NOT NULL,
    dst           TEXT NOT NULL,
    relation_type TEXT NOT NULL,
    weight        DOUBLE PRECISION CHECK (weight > 0 AND weight <= 1.0),
    directionality TEXT NOT NULL DEFAULT 'directed',  -- 'directed' | 'undirected'
    provenance    TEXT NOT NULL DEFAULT 'authored',   -- 'authored' | 'derived'
    as_of         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (src, dst, relation_type)
);
```

### Query 1: Traceability

```sql
SELECT p.id AS physical, c.id AS concept
FROM physical_models p
JOIN meaning_edges e1 ON e1.src = p.id AND e1.relation_type = 'implements'
JOIN meaning_edges e2 ON e2.src = e1.dst AND e2.relation_type = 'maps_to'
JOIN concepts c ON e2.dst = c.id;
```

### Query 2: Recursive Semantic Traversal

The recursive CTE requires three manual provisions that other paradigms handle automatically:
(a) a separate CTE to normalize undirected edges into both directions,
(b) an array-based cycle guard (`NOT = ANY`),
(c) an explicit depth limit as a backstop against sparse-graph non-termination.

```sql
WITH RECURSIVE

-- (a) Normalize undirected similarity edges so we can traverse either direction.
sim_edges AS (
    SELECT src, dst, weight
    FROM meaning_edges
    WHERE relation_type = 'similar'
    UNION ALL
    SELECT dst AS src, src AS dst, weight
    FROM meaning_edges
    WHERE relation_type = 'similar'
      AND directionality = 'undirected'
),

-- (b) Recursive traversal: accumulate reachable concepts with path weight.
reachable(concept, visited, path_weight, depth) AS (
    -- Base: the start concept is reachable with weight 1.0.
    SELECT 'Mortgage-Risk'::TEXT,
           ARRAY['Mortgage-Risk'],
           1.0,
           0
    UNION ALL
    SELECT s.dst,
           r.visited || s.dst,
           r.path_weight * s.weight,
           r.depth + 1
    FROM reachable r
    JOIN sim_edges s ON s.src = r.concept
    WHERE NOT (s.dst = ANY(r.visited))   -- (b) cycle guard
      AND r.path_weight * s.weight > 0.30
      AND r.depth < 6                    -- (c) depth backstop
)

-- Join reachable concepts to their physical assets.
SELECT DISTINCT
    p.id                                AS physical_asset,
    r.concept                           AS via_concept,
    ROUND(r.path_weight::NUMERIC, 3)    AS path_weight,
    r.depth                             AS hops
FROM reachable r
JOIN meaning_edges m1 ON m1.dst = r.concept AND m1.relation_type = 'maps_to'
JOIN meaning_edges m2 ON m2.dst = m1.src   AND m2.relation_type = 'implements'
JOIN physical_models p ON p.id = m2.src
ORDER BY path_weight DESC;
```

---

## 2. Linked Data (RDF/Turtle & SPARQL)

### Model

```turtle
@prefix skos: <http://www.w3.org/2004/02/skos/core#> .
@prefix xsd:  <http://www.w3.org/2001/XMLSchema#> .
@prefix dm:   <http://example.org/dm/> .

dm:DataConcepts a skos:ConceptScheme .

dm:MortgageRisk       a skos:Concept ; skos:inScheme dm:DataConcepts .
dm:CreditRisk         a skos:Concept ; skos:inScheme dm:DataConcepts .
dm:DefaultProbability a skos:Concept ; skos:inScheme dm:DataConcepts .

dm:MortgageLM    a dm:LogicalModel .
dm:CreditRiskLM  a dm:LogicalModel .

dm:MortgageTable   a dm:PhysicalModel ; dm:implements dm:MortgageLM .
dm:RiskMetricsView a dm:PhysicalModel ; dm:implements dm:CreditRiskLM .

dm:MortgageLM    dm:mapsTo dm:MortgageRisk .
dm:CreditRiskLM  dm:mapsTo dm:CreditRisk .
dm:CreditRiskLM  dm:mapsTo dm:DefaultProbability .

# Direct shortcut properties enable property-path traversal.
dm:MortgageRisk       dm:similar dm:CreditRisk .
dm:CreditRisk         dm:similar dm:DefaultProbability .

# Reified edges carry weight and provenance metadata.
dm:Sim001 a dm:SimilarityEdge ;
    dm:source dm:MortgageRisk ; dm:target dm:CreditRisk ;
    dm:weight "0.85"^^xsd:double ; dm:provenance "derived" .
dm:Sim002 a dm:SimilarityEdge ;
    dm:source dm:CreditRisk ; dm:target dm:DefaultProbability ;
    dm:weight "0.78"^^xsd:double ; dm:provenance "derived" .
```

### Query 1: Traceability

```sparql
SELECT ?phys ?concept WHERE {
  ?phys dm:implements ?lm .
  ?lm   dm:mapsTo    ?concept .
}
```

### Query 2: Recursive Semantic Traversal

SPARQL 1.1 property paths handle transitive closure natively and automatically prevent cycles. The `|^dm:similar` clause makes traversal bidirectional.

```sparql
SELECT DISTINCT ?asset ?concept WHERE {
  dm:MortgageRisk (dm:similar | ^dm:similar)+ ?concept .
  ?lm   dm:mapsTo    ?concept .
  ?asset dm:implements ?lm .
}
```

**Limitation:** Property paths do not expose intermediate edge weights or aggregate them along the path. To retrieve weights, a separate lookup over the reified edges is required — and it returns only the single-hop weight from the start node, not the product along the traversal chain. Weighted path aggregation is beyond SPARQL 1.1 and requires application-level post-processing.

### With GraphDB Extensions (non-standard)

Two GraphDB-specific features partially close the gap.

**RDF-star** (now standardizing as RDF 1.2; GraphDB has supported it since v9.2) collapses the dual-representation problem. The current model requires a shortcut property (`dm:similar`) alongside a reified statement (`dm:Sim001`) to satisfy both property-path traversal and weight retrieval simultaneously. With RDF-star, weight is annotated directly on the triple — one representation, not two:

```turtle
<<dm:MortgageRisk dm:similar dm:CreditRisk>>
    dm:weight "0.85"^^xsd:double ; dm:provenance "derived" .

<<dm:CreditRisk dm:similar dm:DefaultProbability>>
    dm:weight "0.78"^^xsd:double ; dm:provenance "derived" .
```

SPARQL-star can then retrieve edge annotations directly without reification joins:

```sparql
SELECT ?concept ?w WHERE {
  <<dm:MortgageRisk dm:similar ?concept>> dm:weight ?w .
}
```

**`path:search` SERVICE** (GraphDB Enterprise) provides four graph algorithms — shortest path, all paths, shortest distance, cyclic path — invocable from SPARQL. Traversal is expressed as a graph pattern in a nested `SERVICE <urn:path>` block; the engine handles cycle prevention and depth control automatically:

```sparql
PREFIX path: <http://www.ontotext.com/path#>

SELECT DISTINCT ?asset ?concept WHERE {
  SERVICE <http://www.ontotext.com/path#search> {
    <urn:q1> path:findPath    path:allPaths ;
             path:sourceNode  dm:MortgageRisk ;
             path:destinationNode ?concept ;
             path:maxPathLength 6 .
    SERVICE <urn:q1> {
      ?s dm:similar ?o        # only traverse similarity edges
    }
  }
  ?lm    dm:mapsTo    ?concept .
  ?asset dm:implements ?lm .
}
```

**What this resolves**: cycle prevention, bidirectional traversal via `path:bidirectional`, edge type filtering via the graph pattern block, automatic depth control.

**What remains limited**: `path:search` is hop-count-based — there is no `path:weight` mechanism documented. Edge weight filtering *during* traversal (pruning edges below a threshold) is not supported in the graph pattern block. Path weight accumulation (product along a chain) is not available in any form. This is an Enterprise feature and uses a proprietary SPARQL extension, not any current or draft W3C standard.

---

## 3. Strongly Typed Graph (TypeDB)

TypeDB's inference rules handle transitive closure declaratively: the rule fires at query time, not ahead of time. No depth limit or cycle guard is written by the caller.

### Schema and Rules

```typeql
define

    name       sub attribute, value string;
    weight     sub attribute, value double;
    provenance sub attribute, value string;

    concept        sub entity, owns name,
                       plays mapping:target,
                       plays similarity:item;

    logical-model  sub entity, owns name,
                       plays mapping:source,
                       plays implementation:logic;

    physical-model sub entity, owns name,
                       plays implementation:physic;

    mapping        sub relation, relates source, relates target;
    implementation sub relation, relates logic,  relates physic;

    similarity     sub relation,
                       relates item,
                       owns weight,
                       owns provenance;

    rule symmetric-similarity:
        when {
            $s (item: $x, item: $y) isa similarity;
        } then {
            (item: $y, item: $x) isa similarity;
        };

    rule transitive-similarity:
        when {
            (item: $x, item: $y) isa similarity;
            (item: $y, item: $z) isa similarity;
            not { $x is $z; };
        } then {
            (item: $x, item: $z) isa similarity;
        };
```

### Query 1: Traceability

```typeql
match
    $p isa physical-model;
    (logic: $lm, physic: $p)   isa implementation;
    (source: $lm, target: $c)  isa mapping;
get $p, $c;
```

### Query 2: Recursive Semantic Traversal

The rules fire automatically. The query states intent; TypeDB's inference engine handles the recursive expansion.

```typeql
match
    $start isa concept, has name "Mortgage-Risk";
    (item: $start, item: $reached) isa similarity;
    (source: $lm,  target: $reached) isa mapping;
    (logic: $lm,   physic: $p) isa implementation;
get $p, $reached;
```

**Limitation:** Inference rules assert new relation instances but do not propagate numeric attributes. The derived `similarity` relation between two transitively connected concepts carries no `weight`. Path weight aggregation is not available from TypeDB's rule engine; it would require materializing the derived edges and querying them separately.

---

## 4. Deductive Logic (Nemo / Datalog)

Datalog's fixed-point semantics handle recursive traversal as a base case plus one rule. No cycle guard, no depth limit, no normalization CTE. Arithmetic in the rule head enables native path weight accumulation, which the other three paradigms cannot express at the query level.

### Model and Rules

```datalog
% Facts (EDB)
concept("Mortgage-Risk").
concept("Credit-Risk").
concept("Default-Probability").

similar("Mortgage-Risk",   "Credit-Risk",          0.85).
similar("Credit-Risk",     "Default-Probability",  0.78).

maps_to("Mortgage-LM",    "Mortgage-Risk").
maps_to("Credit-Risk-LM", "Credit-Risk").
maps_to("Credit-Risk-LM", "Default-Probability").

implements("MortgageTable",   "Mortgage-LM").
implements("RiskMetricsView", "Credit-Risk-LM").

% Rules (IDB)

% Symmetry: similarity is undirected.
similar(?Y, ?X, ?W) :- similar(?X, ?Y, ?W).

% Transitive reachability with accumulated path weight.
% Base: every concept is reachable from itself at weight 1.0.
reachable(?X, ?X, 1.0) :- concept(?X).
% Recursive: follow one similarity edge, multiply weights.
reachable(?Start, ?Dst, ?W1 * ?W2) :-
    reachable(?Start, ?Mid, ?W1),
    similar(?Mid, ?Dst, ?W2),
    ?W1 * ?W2 > 0.30,
    ?Start != ?Dst.

% Physical assets reachable from the query concept.
reachable_assets(?Asset, ?Concept, ?Weight) :-
    reachable("Mortgage-Risk", ?Concept, ?Weight),
    maps_to(?Logic, ?Concept),
    implements(?Asset, ?Logic).

@output reachable_assets .
```

Multiple paths to the same concept produce multiple tuples with different accumulated weights (reflecting different traversal routes). The fixed-point terminates because the weight threshold prunes chains that drop below 0.30.

---

## Comparison

| | PostgreSQL | RDF/SPARQL 1.1 | RDF + GraphDB¹ | TypeDB | Nemo/Datalog |
|---|---|---|---|---|---|
| **Transitive closure** | Recursive CTE | Property paths `(p)+` | `path:search` SERVICE | Inference rules | Recursive rules |
| **Path weight accumulation** | Not in recursive CTE | Not in property paths | Not supported | Not in rule inference | Native (`?W1 * ?W2` in rule head) |
| **Cycle prevention** | Manual (`NOT = ANY(array)`) | Automatic | Automatic | Automatic | Automatic (fixed-point) |
| **Depth control** | Manual backstop required | Automatic | `path:maxPathLength` | Automatic | By weight threshold |
| **Edge weight filtering during traversal** | In CTE `WHERE` clause | Not possible | Not documented | Not in rules | In rule body |
| **Edge normalization (undirected)** | Explicit CTE | `p \| ^p` pattern | `path:bidirectional` | Symmetric rule | Symmetry rule |
| **Edge metadata model** | Native columns | Reification (verbose) | RDF-star (concise) | `owns` on relations | EDB predicate arity |
| **Schema overhead** | Low | Low (open-world) | Low (open-world) | High (`plays`, `owns`) | None |
| **Standards compliance** | SQL:1999 | W3C SPARQL 1.1 | Proprietary (Enterprise) | Proprietary | Datalog (academic) |

¹ GraphDB Enterprise. `path:search` SERVICE is a proprietary extension; RDF-star is standardizing as RDF 1.2 / SPARQL 1.2.

### Where SQL complexity shows

The recursive CTE is not wrong — it produces correct results. The cost is in the scaffolding that the caller must supply: edge normalization, array-based cycle detection, and a depth backstop. For a single traversal pattern this is manageable. For a system where traversal patterns evolve (the analyst's question reshapes mid-exploration, new edge types are added, perspective filters are layered on top), each new pattern requires the same scaffolding to be rebuilt manually. Datalog expresses each new traversal pattern as one rule; SQL expresses it as a new CTE tree.

### What GraphDB resolves and what it doesn't

GraphDB eliminates two of the three SPARQL limitations: the dual-representation hack (RDF-star replaces shortcut + reification) and the traversal scaffolding (`path:search` handles cycles and depth). The third limitation — path weight accumulation — is not addressed. The `path:search` engine is hop-count-based; there is no mechanism for weighting edges during traversal or computing the product of weights along a chain. This is a fundamental architectural limit of the plugin, not a configuration gap.

The practical consequence: GraphDB is a strong choice if the primary need is reachability (does any path exist from A to B through similarity edges?) with clean edge metadata. It does not help if the need is confidence-weighted traversal (which path has cumulative weight above threshold 0.30?), which is the semantically correct model for the TMS meaning graph.

### Summary

SPARQL with GraphDB extensions closes the ergonomics gap with TypeDB on traversal. The weight accumulation gap remains: Nemo is the only paradigm where both transitive closure and weighted path aggregation are expressed declaratively without caller-supplied plumbing.

The TMS implementation conclusion holds: Postgres suffices for direct lookup and bounded recursion. When traversal patterns proliferate or weight-aware path reasoning is required, routing to a Datalog engine over the same materialized meaning graph is the path of least resistance — regardless of whether the RDF layer uses a standard triplestore or GraphDB.
