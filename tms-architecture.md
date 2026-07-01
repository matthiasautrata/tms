---
title: "The Meaning Stack"
subtitle: "Semantic Infrastructure for Enterprise Data"
author: Matthias Autrata
date: 2026-07-01
version: 1.0
bibliography: references.bib
csl: chicago-author-date.csl
reference-section-title: References
---

> **Status:** v1.0 — synthesising white paper. This document is the
> single-entry overview of TMS (The Meaning Stack), bringing together
> the four core documents in the TMS2 reasoning ladder. For the full
> treatment — motivation, logical model, formal invariants, and
> implementation posture — consult the ladder docs referenced
> throughout.

**v1.0 — White Paper**

*Enterprise data suffers from a meaning gap: a structured distance
between what a question intends and what the data can answer. This
paper presents The Meaning Stack (TMS), a semantic infrastructure
that makes that gap explicit, navigable, and audit-ready. TMS
provides a five-layer abstraction model, a typed meaning graph with
authored and derived edges, an interpretation function parameterised
by agent and context, and a formal reasoning substrate — the OVM —
that unifies ontological and data-modelling conventions under explicit
Datalog semantics.*

---

## 1. The Meaning Gap

An analyst at a large retail bank opens her laptop on a Monday morning
to a question from the head of consumer lending: *Which product
combinations are most profitable across our retail banking client
base?*

She knows this will be hard — not because the question is unusual,
but because it is ordinary. She needs data from at least three
transaction systems, pricing information from a fourth, and cost
allocation figures she suspects exist but has never needed. She needs
to understand what "profitability" means in this context — risk-
adjusted or gross? Per account or per household? Over what time
horizon? She does not yet know that "product combinations" (what
clients actually hold) and "product bundles" (what the bank offers)
are different things sourced from different systems.

Industry surveys consistently find that data professionals spend
between half and three-quarters of their time on this kind of work —
finding, preparing, and reconciling data rather than analysing it
[@crowdflower2016; @figureeight2019]. Nearly half of all digital
workers report difficulty finding the information they need to do
their jobs [@gartner2023].

This is not a lack of data. It is a lack of **shared meaning** and
**enforceable rules**.

### The Four Levels

The gap between a business question and the data that answers it has
a structure. Every act of enterprise data analysis passes through four
levels of abstraction:

| Level | What it is | Example |
|-------|------------|---------|
| **L1 — Intent** | The user's question in natural language | "Which product combinations are most profitable?" |
| **L2 — Concepts** | Business vocabulary, taxonomies, what things mean | `profitability`, `customer`, `product` |
| **L3 — Ontological** | Domain classes, structural properties, what things *are* | `Person`, `FinancialAccount`, `RiskCategory` |
| **L4 — Logical** | Business entities, relationships, how things are *modelled* | `Customer`, `ProductHolding`, `ProfitabilityMeasure` |
| **L5 — Physical** | Tables, columns, files, APIs — where things *live* | `CUST_PROFILE`, `TXN_DAILY_SNAP`, `CUST_ADDR_1` |

The levels are levels of abstraction, not a strict processing stack.
A physical asset participates in multiple concepts, and a concept
connects laterally to other concepts as well as downward. The graph
is the territory; the layers are the on-ramp.

Layer 1 (Intent) is scope, not state — it parameterises the
interpretation function rather than living in the graph. The four
addressable state layers are L2–L5.

### Why Existing Tools Fall Short

Data catalogues, business glossaries, and master data management
solutions each address part of the gap but not the whole structure.
Catalogues find tables by name or description but cannot answer "what
does this column mean in context?" Glossaries define terms but
disconnect them from the physical assets that realise them. None model
the *structured distance* between a question and its answer, and none
surface the most dangerous failure mode: **silent incompleteness** —
returning results that look correct because the meaning gap was
crossed by guesswork rather than by structure.

---

## 2. The Vision: Semantipolis and Bazaar

TMS operates inside a broader vision of enterprise data governance:
a federated semantic city (Semantipolis) with a governed data
marketplace (Bazaar) at its centre.

### The Hierarchy

```
Semantipolis  →  the governed data city
  Bazaar      →  the marketplace (find, understand, use, publish)
    TMS       →  the semantic infrastructure (layers, graph, interprets)
      OVM     →  the reasoning substrate (Datalog entailment)
```

**Semantipolis** is the overall shape — a federated semantic city
where neighbourhoods (domains) evolve independently but share
standards, vocabularies, and contracts at their boundaries. It has
three zones: City Hall (the control plane — global glossary, contract
ledger), Industrial Districts (data domains — producing systems with
local ownership), and Public Square (consumption — BI tools,
analysts, AI agents).

Three non-negotiable invariants hold at Semantipolis boundaries:

1. **Semantic Bijectivity** — every data product provides a
   bidirectional mapping to the global semantic model.
2. **Contractual State Integrity** — contracts are stateful,
   executable artefacts (Draft, Active, Suspended, Terminated).
3. **Idempotent Flux** — all data exchanges are deterministic and
   replayable.

**Bazaar** is the product surface within Semantipolis — a governed
marketplace where producers describe and publish data products, and
consumers discover, evaluate, and obtain governed access to them.
Bazaar does not move data; it moves *understanding*. It operates
across four semantic planes, each backed by W3C / community standards:

| Plane | Question | Standards |
|-------|----------|-----------|
| Inventory | What exists? | DCAT [@w3c2024dcat], DPROD |
| Semantics | What does it mean? | SKOS [@w3c2009skos], LinkML [@moxon2023] |
| Evidence | Is it trustworthy? | PROV-O [@w3c2013provo], DQV |
| Governance | Can I use it? | ODRL [@w3c2018odrl], DCON |

The four planes correspond to four cross-cutting concerns that apply
at every abstraction level. Governance, data quality, lineage, and
access control are **not** a sixth layer — they are concept hierarchies
in the meaning graph, applied as overlays on any traversal. This is
what makes compliance and audit queries rather than documentation
projects.

**TMS** is the semantic architecture that powers Bazaar's Semantics
plane — the infrastructure described in the rest of this paper.

---

## 3. The Interpretation Function

At the core of TMS is a simple but load-bearing idea: meaning is not
a property of data. It is a **relationship between a data artifact
and a conceptual framework held by an agent in a context**.

$$ \texttt{interprets}(\text{asset}, \text{concept}, \sigma) \rightarrow \text{binding} $$

Where:

- **Asset** — a table, column, file, or API (anything at L5)
- **Concept** — a business term or class (anything at L2–L3)
- **σ (scope)** — a structured record $\langle \text{agent}, \text{context}, \text{intent}, \text{validity} \rangle$
  carried as a single parameter with independently projectable fields
- **Binding** — a persistent record with provenance, confidence,
  epistemic status, timestamp, and optional supersedes pointer

The function is **partial** ($\rightharpoonup$): gaps are meaningful.
A missing binding is a first-class signal — it means the system does
not know how this asset maps to this concept in this scope, which is
different from knowing no such mapping exists.

The same physical column can mean different things to different teams:

| Agent | Asset | Concept | Meaning |
|-------|-------|---------|---------|
| *(universal)* | `CUST_ADDR_1` | PostalAddress | Default interpretation |
| Risk | `CUST_ADDR_1` | RegulatoryCorrespondenceAddress | Compliance use |
| CRM | `CUST_ADDR_1` | PrimaryMailingAddress | Customer outreach |

All three are valid simultaneously (P3 — multiple valid perspectives).
The universal binding ($\text{agent} = \top$ — the maximal element of
the agent partial order, not NULL) is the default. Agent-specific
bindings are additive overlays — they never invalidate the universal
case.

### Function Split: `interprets` vs `relevance`

A crucial TMS2 insight separates the binding *contract* from the
ranking *surface*:

- **`interprets(asset, concept, σ)`** returns a binding or none —
  the definitive answer for a given scope.
- **`relevance(c | σ, seed)`** returns an integer penalty (lower =
  more relevant) used to order candidates before interpretation is
  asked.

The relevance function is a **factor product** over weighted edges:

$$ \text{relevance}(c \mid \sigma, \text{seed}) \propto
   f_{\text{agent}}(\sigma.a,c) \cdot
   f_{\text{context}}(\sigma.x,c) \cdot
   f_{\text{intent}}(\sigma.i,c) \cdot
   f_{\text{seed}}(s_{\text{seed}},c) $$

TMS evaluates this in **log space with integer penalties**: the
product becomes a sum and MAP ranking becomes a minimum-cost
selection in the tropical $(\min, +)$ semiring — no partition
function, no floating-point underflow. The probability-domain product
on $[0,1]$ is the exponential shadow of the same factor graph; the
same structure read through a different semiring, with the same
factor potentials, at a known information loss.

Conflating `interprets` and `relevance` was a TMS-1 mistake. The
split is load-bearing: one returns truth (or its absence), the other
returns a score used to *order* candidates. They serve different
phases of the answer pipeline (Phase 2, §6).

---

## 4. The Meaning Graph

TMS models meaning as a single typed graph with two metadata-distinguished
classes of edge co-populating it.

### Frame and Body

**Frame** edges have `provenance = authored` — rigid, load-bearing,
deliberately placed: SKOS taxonomies, authored cross-layer mappings,
layered relationships. Frame is the curated structure.

**Body** edges have `provenance = derived` — continuous, navigable:
embedding-based proximity, co-usage patterns, ML-inferred associations.
ANN results materialise into explicit edges; the index is a library
call, the graph is the record.

Frame without body is exposed scaffolding (it can only find what has
been explicitly connected). Body without frame collapses (it surfaces
associations with no auditability). The distinction is a **metadata
property of edges**, not an architectural boundary between subsystems.

### Two Orthogonal Axes

Every edge carries two orthogonal dimensions:

1. **Provenance** — authored (frame) or derived (body) — who placed
   this edge in the graph.
2. **Causal type** — associational ("X correlated with Y") or
   mechanism-bearing ("intervening on X changes Y"). Naming these as
   distinct types rather than the same type with different weights
   prevents a class of subtle errors where a system asks "what follows
   from X?" and confuses correlation with intervention.

### Three Cross-Layer Edge Types

- **`maps_to`** — L5 column → L4 logical property
- **`realizes`** — L4 logical class → L3 ontological class
- **`grounded_in`** — L3 ontological class → L2 SKOS concept

Every column traces from raw data to business concept, satisfying the
bidirectional traceability invariant (P2).

### Layered Relationships

Relationships *between classes* are also layered, parallel to the
cross-layer connectors:

| Layer | Relationship type | What it captures |
|-------|-------------------|------------------|
| L3 | OntologicalRelationship | Conceptual relationship between domain classes |
| L4 | LogicalConnection | Logical-entity relationship (may narrow L3) |
| L5 | JoinKeyEvidence | Observed implementation on actual columns |

Each layer is a separate meaning act with its own cardinality. L4
connections can exist without L5 evidence (asserted but unverified);
L5 evidence can exist without L4 promotion (observed but unclassified).
Both states are graph-visible.

---

## 5. Perspectives and Situations

The σ scope record separates two distinct poles:

**Perspective** (intensional pole) — a `skos:ConceptScheme` acting
as a factor parameterisation. Different perspectives select different
conditional weights and produce different posterior rankings from the
same evidence. Concepts belong to multiple schemes; `skos:inScheme`
is many-to-many.

**Situation** (extensional pole) — a scoped subgraph under one
⟨agent, context, validity⟩ tuple, reifying the σ-state. A Situation
`satisfies` a Perspective when its bindings cover the concepts the
perspective requires.

Two kinds of Situation exist:

- **`StoredSituation`** — persisted; interned by ⟨agent, context,
  validity⟩ so the same typed scope-tuple has one home for its
  bindings. Never carries `intent`.
- **`QuerySituation`** — the AAG under construction (§6); transient
  with respect to the canonical graph; carries `σ.intent`.

Agent specificity acts as a tie-break in the strength preorder
(DEC-122): when two admissible bindings have equal penalty and their
authoring agents lie on the same subsumption path, the binding from
the narrower agent dominates. This prevents legitimate overrides from
appearing contested.

### The User Journey

1. **Ask.** "Do we have customer addresses in EU jurisdictions?"
2. **Discover.** System resolves terms to concept URIs, searches
   catalog.
3. **Investigate.** User examines schema, quality profile, lineage,
   samples.
4. **Evaluate.** System evaluates policies, shows compatible contract
   offers.
5. **Obtain Permission.** User subscribes; contract created and
   approved.
6. **Use.** Access via existing infrastructure under contractual
   terms.

---

## 6. Constraints and Reasoning

The meaning graph is not just a passive store of facts. It is a
**factor graph** — edges carry typed weights that parameterise
inference, and conditional rules attach to nodes.

### Five Levels of Graph Content at Reasoning Time

| Level | What | Source |
|-------|------|--------|
| 1 | Perspectives (σ) | agent + context, parameterising inference |
| 2 | Factors | weighted edges; structural factor potentials |
| 3 | Asserted relationships | frame: authored edges |
| 4 | Inferred relationships | body: derived edges |
| 5 | Node-attached conditional rules (κ) | preferences, definitions, authority claims, mechanism rules |

### Rule Kinds

Rules classify by **kind** along an axis orthogonal to penalty weight.
Each kind compiles to a distinct rule head, making the type executable
rather than annotational:

- **Definitional** — constitutive derivation (IDB): `activeCustomer(C) :- customer(C), txnWithin(C, 90, days).`
- **Authority** — deontic gates: `denied(C, openAccount) :- violation(C, missingKyc).`
- **Preference** — soft penalty into the factor sum: `penalty(B, 3) :- prefersStarSchema(B), snowflakeShaped(B).`
- **Mechanism** — tagged to bar associative use, not a material implication: `mechanism(intervene(X), affects(Y)) :- causalEdge(X, Y).`
- **Guard** — associative traversal must filter mechanism edges.

### Hard and Soft Constraints

- **Hard constraints** encode policy and regulatory requirements —
  violation means rejection. Lexicographically prior to soft.
- **Soft constraints** encode preferences and heuristics — violation
  means confidence reduction.

Both kinds are **data in the meaning graph** — not code in an engine.
They carry provenance, temporal validity, and agent scope. Adding a
constraint never invalidates existing bindings (P4 — non-destructive
evolution).

### One Proof Structure, Multiple Semiring Readings

TMS's clearest unification: the factor graph of weighted MeaningEdge
rows plus the Datalog derivations on top is a single provenance-
annotated proof structure (Green, Karvounarakis & Tannen 2007). The aggregator is a parameter; the proof
shape is not.

| Reading | Semiring | What it computes |
|---------|----------|------------------|
| MAP ranking | Tropical $(\min, +)$ on integer penalties | Cheapest derivation = most relevant concept |
| Probability-domain | Viterbi $(\max, \times)$ on $[0,1]$ | Exponential shadow of MAP |
| Staleness aggregation | Tropical $(\min, +)$ on staleness penalties | Freshness: sum within derivation, min across |
| Contestation antichain | Why-provenance filtered by strength preorder | Maximal non-dominated binding set |

The discipline: when a new soft-layer computation enters the system,
identify *which semiring* it is — do not re-derive a parallel
mechanism. The proof structure is authored once; the aggregator is a
parameter. Scalar readings (MAP, Viterbi, staleness) are lossy; the
top-k proofs reading is path-preserving for audit/explanation surfaces.

### Provenance-Algebra Contract

The proof driver has one skeleton — semi-naive fixpoint over joins —
and the provenance reading supplies the algebra carried with each
tuple. The language-neutral contract is the seven-part shape:

$$ (T, \bar{0}, \bar{1}, \oplus, \otimes, \ominus, \doteq) $$

Each concrete reading must discharge three obligations: (1) it forms
a commutative semiring, (2) under recursion either idempotence or a
sound saturation rule guarantees convergence, and (3) it declares its
retraction mode (incremental or recompute).

### Completeness as Scoped Closure

The open/closed-world choice is not a global engine setting but a
per-relation, per-context assertion. `complete(rel, σ)` asserts that
a relation's extension is known complete in the relevant scope.
Without it, negation-as-failure and aggregation are unsound.

$$ \texttt{trueExposure(C, sum(A), Scope) :-
      exposure(C, \_, A, Scope),
      complete(exposure, Scope).} $$

`complete` is an external pipeline claim — the one belief in the
system that is not recomputable from the graph. It reconciles the
partial interpretation function (gaps are meaningful) with closed-world
validation: the two stop being in tension once closure is a *fact in
the graph* rather than a property of the engine.

### Epistemic Decay as Scoped Penalty

Freshness is a reading of the tropical semiring, identical in
structure to MAP ranking. Staleness sums additively within a
derivation (the $+$ of tropical); the binding takes its freshest
available derivation (the $\min$). This keeps decay inside the same
semiring rather than requiring a parallel mechanism.

---

## 7. The Four Outcomes

The partial interpretation function surfaces its honesty through the
**Asset-Anchored Graph** (AAG) — the query surface that produces one
of four first-class outcomes per situation:

| Outcome | Definition |
|---------|------------|
| **RESOLVED** | A single admissible binding under σ. |
| **CONTESTED** | Two or more admissible bindings that survive the strength preorder — the maximal antichain. Returned with separating priorities as computed attribution. |
| **BLOCKED** | No admissible binding, and `complete(candidate(σ, c), σ)` is asserted — the candidate set is known complete. The dead end is genuine. |
| **OPEN** | No admissible binding, and completeness is **not** asserted. The first-class acknowledgment that the closed-world assumption does not hold. |

The four states form a strict hierarchy: **open > blocked > contested
> resolved** (the worst per-need outcome dominates). OPEN outranks
BLOCKED because OPEN admits silent incompleteness — the system cannot
rule out a missing binding it should have known about. BLOCKED, while
negative, is honest: completeness is asserted and the dead end is
genuine.

The BLOCKED/OPEN split is the single largest semantic gain over
catalog-style systems. Without OPEN, every gap is reported as BLOCKED
and the system lies confidently.

Collapse policies handle the case where a caller requires one
deterministic answer: the formal tie-breaker applies (authority,
confidence, timestamp, URI). The two modes — *expose* the antichain
(default, audit-preserving) versus *collapse* to a winner — are
explicit caller-invokable policies.

### The Two Phases

Graph construction (Phase 1) and answer finding (Phase 2) have
different participants, latency budgets, and failure modes. The
handoff is the materialised graph.

**Phase 1 — Construction** has four passes:
- **1a: P → C/O.** Profile physical tables; seed concepts from
  metadata, prose, and query logs.
- **1b: P + C/O → L.** For each entity, propose a logical class with
  attributes; bind to physical columns via `maps_to` edges.
- **The ping-pong dynamic.** Four feedback loops fire — three at
  construction time (L gap → O refinement, O concept → L extension,
  L → P discovery), one continuous after navigation (query-pattern →
  graph evolution).

**Phase 2 — Navigation** is the mechanical downward traversal:
C → O → L → P, following binding edges and computing the minimal
covering subgraph.

### The Closed-Schema / Open-Facts Seam

One sentence, because it is the single seam most likely to confuse:

> The model is **closed over the schema** and **open over the facts**,
> and `complete(rel, σ)` is the single point at which they meet.

The schema (M2 metamodel, M1 upper vocabulary, L5 physical layer) is
a closed world: a property the schema does not declare does not exist.
The facts (bindings, derivations, encoded values) are an open world:
the absence of a binding means unknown, not false — unless
`complete(rel, σ)` is explicitly asserted.

---

## 8. The Six Invariants

Six load-bearing properties the entire architecture commits to:

| # | Property | Meaning | Enforced in |
|---|----------|---------|-------------|
| P1 | Multi-level reasoning independence | Changes at one level do not force changes at another | Layer separation in LinkML schema |
| P2 | Bidirectional traceability | Concept → asset and asset → concept, both enumerable | MeaningEdge indices |
| P3 | Multiple valid perspectives | Distinct agents may bind the same asset differently | Binding PK includes (asset, concept, σ) |
| P4 | Non-destructive evolution | Adding a binding never invalidates existing valid ones | Append-only store with supersedes pointer |
| P5 | Audit evidence as byproduct | Every binding carries non-null provenance | NOT NULL on provenance; loader contract |
| P6 | Federated evolution | Local additions require no global coordination | Manifest-driven prefix allowlist |

These six follow from six independent intellectual traditions —
model-theoretic semantics [@tarski1933; @montague1970], semiotics
[@ogden1923], structural linguistics [@saussure1916], pragmatic
philosophy [@wittgenstein1953; @frege1892], conceptual space theory
[@gardenfors2000; @gardenfors2014], and information flow theory
[@barwise1997] — each of which prescribes a concrete architectural
requirement that no other tradition provides.

### Identity as Perspectival Isomorphism

Entity identity is prerequisite for semantics but is itself
parameterised by agent and context — perspectival isomorphism, not
`owl:sameAs`:

$$ \texttt{identifies(agent, entity\_a, entity\_b, context)} \rightarrow \texttt{binding} $$

Two representations identify the same entity when they participate in
compatible roles within a relational structure — homomorphism, not
global equality. Identity decisions are first-class facts obeying the
same provenance, scope, and decay discipline as any other binding.
Scoped equivalence ($\texttt{equiv}(A, B, \sigma)$) is defeasible —
a contested resolution surfaces like any other contestation.

---

## 9. The OVM Substrate

OVM (Ontology Virtual Machine) is the formal reasoning substrate
underneath TMS — a **specification**, not a product. It defines what
LinkML and OWL constructs *mean* as executable Datalog, and how the
two languages connect via bridge predicates. Any system that
implements these rules correctly is a valid OVM runtime.

### Why OVM Exists

The ontologist thinks in classes, properties, axioms (OWL, open-world).
The data modeller thinks in tables, columns, constraints (SQL,
closed-world). LinkML sits between them — `class_uri` for the
ontologist, `required` for the modeller — but generated artefacts have
traditionally been disconnected parallel exports. OVM unifies them:
both sets of conventions are expressed as Datalog rules in the same
program, and the bridge predicates connect them.

### Entailment in TMS2

No OWL DL reasoner runs anywhere in the system. There is no implicit
description-logic entailment, no open-world inference, no chase-to-
fixpoint over OWL axioms. OWL and LinkML constructs acquire their
operational meaning by compiling into **explicit Datalog rules** that
execute over the tuple substrate. The rule program *is* the semantics
— that is what OVM names.

"Entailment" in TMS2 always means explicit, stratified, decidable rule
evaluation — never implicit DL closure.

### Three OVM Zones

- **Zone 1 — Equivalent subset (LinkML-Core ∩ OWL-RL).** Constructs
  where both languages express identical semantics and round-trip is
  lossless. Bridge predicates are load-bearing.
- **Zone 2 — LinkML-only.** `slot_usage` overrides, `designates_type`,
  `inlined` — data-modelling concerns OWL does not address.
- **Zone 3 — OWL-only.** Existential restrictions, property chains,
  GCIs — ontological reasoning LinkML does not need.

### Entailment-Rule Scope (~18 rules)

| Rule group | Count | What it does |
|------------|-------|-------------|
| Subsumption | 4 | `is_a` + `mixins` → transitive, reflexive closure |
| Effective slots | 4 | Slot inheritance with `slot_usage` override |
| Range resolution | 2 | Effective range with override precedence |
| Required propagation | 2 | Required flag inheritance with override |
| Abstract enforcement | 3 | Prevent direct instantiation |
| Enum validation | 1 | Value must be in permissible values |
| Type discrimination | 2 | `designates_type` discriminator |

### Substrate and Engines

Storage is passive; the engine is decoupled. The store holds tuple
relations and answers retrieval; entailment, ranking, and similarity
are computed by engines invoked over an adapter. Four engine paths:

1. **SQL over tuples** (Postgres / DuckDB; default). Recursive CTEs
   for transitive closure; stratum-by-stratum materialisation for
   stratified negation.
2. **Datalog engine** (Logica → SQL where compilation buys clarity).
3. **External Datalog runtime** — kept available by pluggability.
4. **Probabilistic complement** — factor graph over MeaningEdge tuples
   for soft inference alongside Datalog hard entailment.

### Standards over Invention

| Concern | Standard |
|---------|----------|
| Data catalog | DCAT [@w3c2024dcat] |
| Policy expression | ODRL [@w3c2018odrl] |
| Provenance | PROV-O [@w3c2013provo] |
| Validation | SHACL [@w3c2017shacl] |
| Vocabulary | SKOS [@w3c2009skos] |
| Schema modelling | LinkML [@moxon2023] |

TMS adopts W3C/community standards where they exist and composes them
under a unifying substrate. This reduces integration cost, enables
regulatory interoperability, and prevents vendor lock-in.

---

## 10. Status and Next Steps

The TMS2 architecture as described in this paper and the companion
ladder docs is the result of a deliberate refactoring from TMS-1.
The key shifts:

- **From monolithic paper to reasoning ladder** — one `tms-architecture.md`
  synthesising four deeper reference docs (motivation, logical
  architecture, formal model, technical architecture).
- **From Postgres-specific implementation to decoupled substrate** —
  tuples store with multiple engine paths.
- **From implicit entailment to explicit OVM Datalog** — the rule
  program *is* the semantics.
- **From two outcomes to four** — OPEN was the missing signal; the
  closed-schema/open-facts seam is now load-bearing.
- **From single semiring to parametric provenance algebra** — the
  seven-part shape unifies ranking, probability, staleness, and
  contestation under one proof structure.

### Next Steps

- **Technical architecture** — the fifth ladder doc, describing
  current implementation posture (substrate, schema, pipelines,
  naming conventions), is the next document to write.
- **OVM implementation** — the ~18 Datalog entailment rules exist as
  a spec; implementation across the four engine paths is in progress.
- **Domain bootstrap pipeline** — federation contract, synthesis
  process, and seven-stage domain onboarding.
- **Standards alignment** — DPROD, DCON, and federation protocol
  maturity.

---

## References

<!-- pandoc generates the References section automatically from references.bib -->

*Core TMS2 document ladder:*
- *[semantipolis-and-bazaar.md](semantipolis-and-bazaar.md) — vision paper: Semantipolis, Bazaar, and TMS's place in that world.*
- *[motivation.md](motivation.md) — why the meaning gap and the six traditions force this model shape.*
- *[logical-architecture.md](logical-architecture.md) — the model: layers, interprets, relevance, MeaningEdge, situations, AAG, OVM.*
- *[formal-model.md](formal-model.md) — semantic spine: invariants, primitive function, semiring readings, AAG outcomes, closed-schema/open-facts seam.*
- *[technical-architecture.md](technical-architecture.md) — how this model is currently implemented; the replaceable implementation posture.*
