# Implementing Interpretation Bindings: Companion Technical Note

**Purpose:** This companion note to `DRAFT.md` evaluates how the core TMS interpretation function maps to different graph database architectures. It focuses on tradeoffs in structural atomicity, query complexity, and naturalness of fit.

**Scope:** This is a modeling and query-design note, not a production runbook. It does not cover indexing strategy, transaction tuning, backup/recovery, or access-control implementation details.

---

## The Use Case

We use a minimal shared scenario across all technologies.

Entities:

- Agents: `Risk`, `Finance`
- Asset: `TRANSACTIONS`
- Concepts: `exposure`, `revenue`
- Contexts: `regulatory-reporting`, `profitability-analysis`

Bindings:

1. Risk interprets TRANSACTIONS as exposure in regulatory-reporting
   - `valid_from`: 2020-01-01
   - `valid_to`: unbounded
2. Finance interprets TRANSACTIONS as revenue in profitability-analysis (old)
   - `valid_from`: 2020-01-01
   - `valid_to`: 2024-09-30
3. Finance interprets TRANSACTIONS as revenue in profitability-analysis (new)
   - `valid_from`: 2024-10-01
   - `valid_to`: unbounded
   - supersedes #2

Canonical query set:

1. Coverage: Which assets realize concept `revenue`?
2. Divergence: For asset TRANSACTIONS, which agents interpret it differently?
3. Temporal: What was Finance's valid interpretation on 2024-09-15?
4. Impact: If TRANSACTIONS schema changes, which interpretation bindings are affected?

---

## Formal Requirement (from `DRAFT.md`)

```text
interprets: A x S x C x X -> B
```

Each `b in B` carries metadata such as provenance, confidence, temporal validity, scope, and supersession.

Architectural properties to preserve:

- P2: Bidirectional traceability
- P3: Perspective coexistence
- temporal validity reasoning
- provenance auditability

---

## 1. The Modeling Challenge: n-ary vs Binary

The TMS interpretation binding is a four-way relation `(agent, asset, concept, context)`. RDF triples and property-graph edges are binary, so each stack needs a pattern that reconstructs an n-ary unit.

| Strategy | Core idea | Structural scaling |
|---|---|---|
| Atomic n-ary | One relation with explicit roles | Low churn when adding parameters |
| Reified bridge | Binding node plus binary links | Linear growth in links/patterns |
| Asymmetric statement metadata | Base triple with attached annotations | Linear growth plus quote/meta patterns |

Key clarification: query text length alone is a weak proxy for complexity. The harder costs often appear in constraint enforcement, model evolution, and perspective isolation.

---

## 2. Technology Patterns and Full Query Sets

## Pattern A: TypeDB (Native n-ary)

TypeDB models the binding as a first-class relation with role interfaces.

### Schema snippet

```typeql
define
agent sub entity, owns name;
asset sub entity, owns name;
concept sub entity, owns name;
context sub entity, owns name;

interpretation-binding sub relation,
    relates interpreter,
    relates asset-interpreted,
    relates concept-used,
    relates context-applied,
    owns valid-from,
    owns valid-to,
    owns confidence,
    owns provenance;

name sub attribute, value string;
valid-from sub attribute, value datetime;
valid-to sub attribute, value datetime;
confidence sub attribute, value string;
provenance sub attribute, value string;
```

### Query 1: Coverage

```typeql
match
$c isa concept, has name "revenue";
$b (concept-used: $c, asset-interpreted: $a) isa interpretation-binding;
$a has name $asset_name;
get $asset_name;
```

### Query 2: Divergence

```typeql
match
$txn isa asset, has name "TRANSACTIONS";
$b (asset-interpreted: $txn, interpreter: $agent, concept-used: $concept) isa interpretation-binding;
$agent has name $agent_name;
$concept has name $concept_name;
get $agent_name, $concept_name;
```

### Query 3: Temporal (2024-09-15)

```typeql
match
$txn isa asset, has name "TRANSACTIONS";
$finance isa agent, has name "Finance";
$prof isa context, has name "profitability-analysis";

$b (asset-interpreted: $txn,
    interpreter: $finance,
    context-applied: $prof,
    concept-used: $concept) isa interpretation-binding;

$b has valid-from $vf;
$b has valid-to $vt;
$vf <= 2024-09-15T00:00:00;
$vt >= 2024-09-15T00:00:00;

$concept has name $concept_name;
get $concept_name;
```

### Query 4: Impact

```typeql
match
$txn isa asset, has name "TRANSACTIONS";
$b (asset-interpreted: $txn,
    interpreter: $agent,
    concept-used: $concept,
    context-applied: $context) isa interpretation-binding;

$agent has name $agent_name;
$concept has name $concept_name;
$context has name $context_name;
$b has valid-from $vf;
$b has valid-to $vt;
get $agent_name, $concept_name, $context_name, $vf, $vt;
```

Assessment:

- Strongest structural fit for P3 and role-centric semantics.
- Queries remain close to the formal model.
- Tradeoff is ecosystem maturity and proprietary tooling.

---

## Pattern B: Neo4j (Reified Property Graph)

Neo4j uses a reified `Binding` node to represent the four-way unit.

### Pattern snippet

```cypher
CREATE (b1:Binding {
  id: 'b1',
  valid_from: datetime('2020-01-01T00:00:00'),
  valid_to: datetime('9999-12-31T23:59:59'),
  confidence: 'asserted'
})
CREATE (:Agent {name:'Risk'})-[:BY]->(b1)
CREATE (b1)-[:OF]->(:Asset {name:'TRANSACTIONS'})
CREATE (b1)-[:AS]->(:Concept {name:'exposure'})
CREATE (b1)-[:IN]->(:Context {name:'regulatory-reporting'})
```

### Query 1: Coverage

```cypher
MATCH (c:Concept {name: 'revenue'})<-[:AS]-(b:Binding)-[:OF]->(a:Asset)
RETURN DISTINCT a.name AS asset_name
```

### Query 2: Divergence

```cypher
MATCH (txn:Asset {name: 'TRANSACTIONS'})<-[:OF]-(b:Binding)
MATCH (b)<-[:BY]-(agent:Agent)
MATCH (b)-[:AS]->(concept:Concept)
RETURN agent.name AS agent_name, concept.name AS concept_name
```

### Query 3: Temporal (2024-09-15)

```cypher
MATCH (txn:Asset {name: 'TRANSACTIONS'})<-[:OF]-(b:Binding)
MATCH (b)<-[:BY]-(finance:Agent {name: 'Finance'})
MATCH (b)-[:IN]->(:Context {name: 'profitability-analysis'})
MATCH (b)-[:AS]->(concept:Concept)
WHERE b.valid_from <= datetime('2024-09-15T00:00:00')
  AND b.valid_to >= datetime('2024-09-15T00:00:00')
RETURN concept.name AS concept_name
```

### Query 4: Impact

```cypher
MATCH (:Asset {name: 'TRANSACTIONS'})<-[:OF]-(b:Binding)
MATCH (b)<-[:BY]-(agent:Agent)
MATCH (b)-[:AS]->(concept:Concept)
MATCH (b)-[:IN]->(ctx:Context)
RETURN b.id AS binding_id,
       agent.name AS agent_name,
       concept.name AS concept_name,
       ctx.name AS context_name,
       b.valid_from AS valid_from,
       b.valid_to AS valid_to
ORDER BY agent_name, context_name, valid_from
```

Assessment:

- Operationally strong and easy to adopt.
- Reification pattern is explicit and readable.
- Complexity shows up as extra hops and convention-driven role semantics.

---

## Pattern C: GraphDB (RDF/SPARQL, Binding Resource Pattern)

RDF models the binding as a resource (`tms:Binding`) with explicit participant predicates. For this use case, this is usually cleaner than `rdf:Statement` reification.

### Binding shape (Turtle)

```turtle
@prefix tms: <http://example.org/tms#> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

:b2 a tms:Binding ;
    tms:interpreter :Finance ;
    tms:asset :TRANSACTIONS ;
    tms:concept :revenue ;
    tms:context :profitability-analysis ;
    tms:validFrom "2020-01-01T00:00:00"^^xsd:dateTime ;
    tms:validTo "2024-09-30T23:59:59"^^xsd:dateTime .
```

### Query 1: Coverage

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT DISTINCT ?asset
WHERE {
  ?b a tms:Binding ;
     tms:concept :revenue ;
     tms:asset ?asset .
}
```

### Query 2: Divergence

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT ?agent ?concept
WHERE {
  ?b a tms:Binding ;
     tms:asset :TRANSACTIONS ;
     tms:interpreter ?agent ;
     tms:concept ?concept .
}
```

### Query 3: Temporal (2024-09-15)

```sparql
PREFIX tms: <http://example.org/tms#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>

SELECT ?concept
WHERE {
  ?b a tms:Binding ;
     tms:interpreter :Finance ;
     tms:asset :TRANSACTIONS ;
     tms:context :profitability-analysis ;
     tms:concept ?concept ;
     tms:validFrom ?vf ;
     tms:validTo ?vt .
  FILTER(?vf <= "2024-09-15T00:00:00"^^xsd:dateTime &&
         ?vt >= "2024-09-15T00:00:00"^^xsd:dateTime)
}
```

### Query 4: Impact

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT ?b ?agent ?concept ?context ?vf ?vt
WHERE {
  ?b a tms:Binding ;
     tms:asset :TRANSACTIONS ;
     tms:interpreter ?agent ;
     tms:concept ?concept ;
     tms:context ?context ;
     tms:validFrom ?vf ;
     tms:validTo ?vt .
}
ORDER BY ?agent ?context ?vf
```

Assessment:

- Query size is moderate and practical for core reads.
- Complexity is mostly structural and governance-oriented (shape constraints, perspective discipline, lifecycle management).
- Major advantage is standards interoperability across data spaces and ontology tooling.

---

## Pattern D: RDF-star (Statement Metadata)

RDF-star annotates a chosen base triple with additional metadata.

### Pattern snippet

```turtle
<< :Finance tms:interprets :TRANSACTIONS >>
    tms:concept :revenue ;
    tms:context :profitability-analysis ;
    tms:validFrom "2020-01-01T00:00:00"^^xsd:dateTime ;
    tms:validTo "2024-09-30T23:59:59"^^xsd:dateTime .
```

### Query 1: Coverage

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT ?asset
WHERE {
  << ?agent tms:interprets ?asset >>
      tms:concept :revenue .
}
```

### Query 2: Divergence

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT ?agent ?concept
WHERE {
  << ?agent tms:interprets :TRANSACTIONS >>
      tms:concept ?concept .
}
```

### Query 3: Temporal (2024-09-15)

```sparql
PREFIX tms: <http://example.org/tms#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>

SELECT ?concept
WHERE {
  << :Finance tms:interprets :TRANSACTIONS >>
      tms:context :profitability-analysis ;
      tms:concept ?concept ;
      tms:validFrom ?vf ;
      tms:validTo ?vt .
  FILTER(?vf <= "2024-09-15T00:00:00"^^xsd:dateTime &&
         ?vt >= "2024-09-15T00:00:00"^^xsd:dateTime)
}
```

### Query 4: Impact

```sparql
PREFIX tms: <http://example.org/tms#>

SELECT ?agent ?concept ?context ?vf ?vt
WHERE {
  << ?agent tms:interprets :TRANSACTIONS >>
      tms:concept ?concept ;
      tms:context ?context ;
      tms:validFrom ?vf ;
      tms:validTo ?vt .
}
ORDER BY ?agent ?context ?vf
```

Assessment:

- Cleaner than classic RDF reification for statement metadata.
- Still asymmetric because one base triple must be selected.
- Best when statement-level annotations are central and toolchain support is confirmed.

---

## 3. Comparative Matrix

| Criterion | TypeDB | Neo4j | GraphDB (RDF) | RDF-star |
|---|---|---|---|---|
| Structural atomicity | High: one n-ary relation | Medium: reified binding node | Medium: explicit binding resource | Medium: quoted base statement |
| Query line count (this note) | Low | Low to medium | Medium | Medium |
| Traversal/join complexity | Role-constrained relation | Multi-hop via binding node | Multi-pattern triple joins | Triple patterns plus quote pattern |
| Parameter evolution | Add role/attribute in schema | Add link/property and conventions | Add predicate and shape constraints | Add annotations and quote patterns |
| Perspective isolation support | Structural roles | Convention + schema discipline | Constraint-driven (e.g., SHACL) | Constraint-driven (plus quote discipline) |
| Standards/interoperability | Proprietary | De-facto graph practice | W3C RDF/SPARQL | W3C RDF-star track |
| Ecosystem maturity | Growing | Very mature | Mature | Emerging |

---

## 4. Where the Complexity Actually Sits

For TMS, complexity is usually not query character count.

1. Structural integrity and invariants
- Can a binding be validated as one coherent unit?

2. Perspective coexistence (P3)
- Can multiple agent interpretations coexist without semantic bleed?

3. Evolution cost
- What is the blast radius when adding dimensions like `scope`, `policy`, or lineage attributes?

4. Governance overhead
- How much schema/shape policy is required to keep the model consistent?

Bottom line: SPARQL can be concise for core read queries. The heavier RDF cost appears in structural discipline and governance as the model scales.

---

## 5. Engineering Recommendations

1. Choose TypeDB when role-native semantics and perspectival rigor dominate.
2. Choose Neo4j when delivery speed, operations, and ecosystem breadth dominate.
3. Choose RDF/SPARQL when standards interoperability and semantic integration are first-order requirements.
4. Choose RDF-star when statement metadata is central and your stack fully supports it.

Practical rollout path:

1. Stabilize the domain semantics with TypeDB or Neo4j.
2. Validate P3/P6 behavior, supersession, and temporal logic on realistic workloads.
3. Introduce RDF/SPARQL layers where external interoperability requirements justify governance cost.

---

## 6. Next Steps

1. Build a benchmark suite for 10K, 100K, 1M, and 10M bindings.
2. Measure the four canonical queries under warm and cold cache.
3. Track write amplification for supersession and temporal updates.
4. Compare operational overhead for schema evolution and constraint enforcement.
5. Add federated scenarios and cross-domain identity reconciliation tests.

---

**Last updated:** 2026-02-08
**Related:** `DRAFT.md` Section 7 (Formal Model), Section B.5 (Identity and Roles)
