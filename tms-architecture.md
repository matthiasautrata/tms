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

## Abstract

Enterprise data professionals spend more than half their time not on
analysis but on finding, interpreting, and reconciling data. The root
cause is not a tooling gap but a *meaning gap*: a structured distance
between what a question intends and what the data can answer, spanning
five distinct levels of abstraction. This paper presents The Meaning
Stack (TMS), a semantic infrastructure that makes the gap explicit,
navigable, and audit-ready. TMS provides a five-layer abstraction
model, a typed meaning graph with authored and derived edges, an
interpretation function parameterised by agent and context, and a
formal reasoning substrate — the OVM — that unifies ontological and
data-modelling conventions under explicit Datalog semantics. The
architecture is grounded in six independent intellectual traditions,
each contributing a parameter that no other provides, and is
constrained by six load-bearing invariants. The result is a substrate
over which governance, discovery, and audit become queries rather than
documentation projects.

---

## 1. The Problem

An analyst at a large retail bank opens her laptop on a Monday morning
to a question from the head of consumer lending: *Which product
combinations are most profitable across our retail banking client
base?*

She knows this will be hard — not because the question is unusual,
but because it is ordinary. She needs transaction data from at least
three systems, pricing information from a fourth, and cost allocation
figures she suspects exist but has never used. She needs to understand
what "profitability" means in this context — risk-adjusted or gross?
Per account or per household? Over what time horizon?

She does not yet know that "product combinations" (what clients
actually hold) and "product bundles" (what the bank offers) are
different things sourced from different systems. She will discover
this in three days. She does not know that pricing varies by
geography in ways that make profitability geography-dependent. She
will discover this in four days. By the end of the week, her working
question shares only 30% of its concepts with the question she
started with. The question evolved through contact with the data
landscape — not because she was confused, but because the problem is
genuinely complex.

Industry surveys consistently find that data professionals spend
between half and three-quarters of their time on this kind of work —
finding, preparing, and reconciling data rather than analysing it
[@crowdflower2016; @figureeight2019]. Nearly half of all digital
workers report difficulty finding the information they need to do
their jobs [@gartner2023].

### Silent incompleteness

The deepest risk is not failure. Failure is visible — a query returns
an error, a table is missing. The deepest risk is **success that is
silently incomplete**: the query returns plausible results, but it
missed a product line that lives in a system the analyst never found,
or "active client" means something different in the system she queried
than in the one used by the team that asked the question. The report
goes out. The numbers are wrong. Nobody knows.

This is the failure mode TMS exists to refuse.

### What TMS is not

Before describing what TMS is, it is worth stating what it is not,
because the market has blurred several adjacent concepts:

- **Not a metric layer.** Cube, dbt Semantic Layer, MetricFlow,
  Looker, and AtScale all shelter under "semantic layer" and solve
  metric *lookup*: a fixed mapping from metric name to SQL. They
  optimise for answered questions. TMS sits *beneath* that surface,
  addressing the harder problem — the question the analyst does not
  yet know how to ask, where the vocabulary itself evolves through
  exploration.

- **Not an LLM.** LLMs translate natural language to artefacts but
  have no grounded notion of what those artefacts *mean* in the
  user's context. TMS is the grounding LLMs need to stop
  hallucinating about data.

- **Not a data warehouse.** TMS is read-only: it answers questions
  about meaning; it does not store the data being interpreted.

- **Not a system of record for ownership or lineage.** TMS records
  who asserts which binding under which scope, but does not arbitrate
  ownership disputes or rewrite source-system data.

---

## 2. The Five Layers

The gap between a business question and the data that answers it has
a structure. Every act of enterprise data analysis passes through
five levels of abstraction:

| Level | What it is | Example |
|-------|------------|---------|
| **L1 — Intent** | The user's question in natural language | "Which product combinations are most profitable?" |
| **L2 — Concepts** | Business vocabulary, taxonomies, what things *mean* | `profitability`, `customer`, `product` |
| **L3 — Ontological** | Domain classes, structural properties, what things *are* | `Person`, `FinancialAccount`, `RiskCategory` |
| **L4 — Logical** | Business entities, relationships, how things are *modelled* | `Customer`, `ProductHolding`, `ProfitabilityMeasure` |
| **L5 — Physical** | Tables, columns, files, APIs — where things *live* | `CUST_PROFILE`, `TXN_DAILY_SNAP`, `CUST_ADDR_1` |

![The five abstraction levels. Each requires a different kind of reasoning; no single tool spans all five.](figures/fig1-translation-levels.pdf)

No single tool spans all five. Catalogues cover physical, sometimes
logical. Glossaries cover concepts. Workflow tools manage intent.
The crossings between levels are where meaning is lost.

The levels are levels of abstraction, not a strict processing stack.
A physical asset participates in multiple concepts; a concept connects
laterally to other concepts as well as downward. **The graph is the
territory; the layers are the on-ramp.**

![The stack is the on-ramp. The graph is the territory. A single physical table (`transactions`) participates in multiple concepts (`revenue`, `behavior`, `exposure`) under different agents (Finance, Marketing, Risk). Cross-cutting concerns like quality and provenance overlay every level.](figures/fig2-stack-vs-topology.pdf)

Layer 1 (Intent) is scope, not stored state — it parameterises the
interpretation function rather than living in the graph. The four
addressable state layers are L2–L5.

---

## 3. Why This Shape: Six Traditions

The architecture's shape is not opinion. Six independent intellectual
traditions converge on the same minimal function, each contributing a
parameter that no other provides. Any architecture that drops a
parameter is semantically incomplete.

**Model-theoretic semantics** (Tarski, Montague) establishes that
meaning is a function from symbol to denotation under an
interpretation $\mathcal{M} = (D, I)$ [@tarski1933; @montague1970].
The same string `WORKER.STATUS` has different meanings under
different $I$. TMS makes $I$ explicit and addressable. Contribution:
**the interpretation function itself**.

**Semiotics** (Ogden & Richards) holds that the connection between a
symbol and its referent is indirect — it passes through a concept
held by an interpreter [@ogden1923]. There is no direct link between
the column name `CUST_ADDR_1` and a customer's postal address.

![The semiotic triangle. The connection between symbol and referent is indirect — it passes through the concept vertex. Without it, multi-perspective semantics are inexpressible.](figures/fig3-semiotic-triangle.pdf)

Contribution: **concept as a first-class node** — not a modelling
convenience, but an epistemic necessity.

**Structural linguistics** (Saussure, Frege) establishes that meaning
is differential — a concept gets its meaning from how it differs from
neighbours in the same system [@saussure1916; @frege1892]. The
sense/reference distinction is the multi-perspective requirement:
the same referent (a column of numbers) has different senses (gross
revenue, net revenue, accrual revenue) under different perspectives.

![Same referent, different senses. One table is interpreted as revenue by Finance, customer behavior by Marketing, and exposure by Risk — all valid simultaneously.](figures/fig4-frege-sense-reference.pdf)

Contribution: **the concept graph** with labelled relations and
per-scope bindings.

**Pragmatic philosophy** (Wittgenstein) established that meaning is
constituted by use in situated activities — "language games"
[@wittgenstein1953]. A regulator interpreting "loan exposure" for
capital adequacy and a marketing team interpreting the same column
for campaign targeting are playing different games. Contribution:
**context** as a parameter.

**Conceptual space theory** (Gärdenfors) supplies the geometry:
concepts are convex regions in quality-dimension spaces, not arbitrary
symbols in a hierarchy [@gardenfors2000; @gardenfors2014]. This gives
TMS graded similarity (not boolean match), quality-space criteria,
and *lateral navigation* — the movement that lets an analyst stumble
into the adjacent concept that reshapes the question. Contribution:
**quality spaces and similarity relations**.

**Information flow theory** (Barwise & Seligman) treats information
as flowing through channels between agent-relative classifications
[@barwise1997]. Two consequences: agent is primitive; and two
interpretation bindings are semantically interoperable only when a
channel between them preserves the relevant constraints. This is
the federation criterion — when can one domain trust another's
bindings? Contribution: **agent** as a parameter and the **federation
criterion**.

### The minimal function

The minimal function satisfying all six traditions:

$$ \texttt{interprets}(\text{asset}, \text{concept}, \sigma) \rightarrow \text{binding} $$

where $\sigma = \langle \text{agent}, \text{context}, \text{intent}, \text{validity} \rangle$ is a structured scope record carried as a single parameter.

Drop the **agent** and you cannot model multiple valid perspectives.
Drop the **concept** and you have metadata, not semantics. Drop the
**context** and you cannot distinguish regulatory reporting from
campaign analysis on the same column. Drop the **intent** and you
collapse questions into queries. Drop the **validity** and you cannot
ask whether a binding was current when the report was authored.

Recent work in ontological foundations (Guarino, Guizzardi,
Mylopoulos) reaches the same conclusion from a different direction:
making ontological commitments explicit is a *prerequisite* for
semantic interoperability, not an optional refinement
[@guarino2020; @guizzardi2022ufo; @guizzardi2020fair].

---

## 4. The Meaning Graph

TMS models meaning as a single typed graph. Two metadata-distinguished
classes of edge co-populate it.

### Frame and body

**Frame** edges have `provenance = authored` — rigid, load-bearing,
deliberately placed: SKOS taxonomies, authored cross-layer mappings,
layered relationships. This is the curated structure.

**Body** edges have `provenance = derived` — continuous, navigable:
embedding-based proximity, co-usage patterns, ML-inferred
associations. ANN results materialise into explicit edges; the index
is a library call, the graph is the record.

Frame without body is exposed scaffolding (it can only find what has
been explicitly connected). Body without frame collapses (it surfaces
associations with no auditability). The distinction is a **metadata
property of edges**, not an architectural boundary between subsystems.

### Two orthogonal axes on every edge

1. **Provenance** — authored or derived. Who placed this edge.
2. **Causal type** — associational ("X correlated with Y") or
   mechanism-bearing ("intervening on X changes Y"). Naming these as
   distinct types, rather than the same type with different weights,
   prevents a class of subtle errors where a system asks "what
   follows from X?" and confuses correlation with intervention.

### Cross-layer edge types

Three named edge types bridge the layers:

- **`maps_to`** — L5 column → L4 logical property
- **`realizes`** — L4 logical class → L3 ontological class
- **`grounded_in`** — L3 ontological class → L2 SKOS concept

Every column traces from raw data to business concept — in both
directions. Relationships *between classes* are themselves layered
(L3 ontological, L4 logical, L5 observed join-key evidence), each a
separate meaning act with its own cardinality.

### Perspectives

The σ scope record separates two distinct poles:

**Perspective** (intensional) — a `skos:ConceptScheme` acting as a
factor parameterisation [@w3c2009skos]. Different perspectives select
different conditional weights and produce different posterior rankings
from the same evidence. A query "what's the credit risk view of this
account?" parameterises on a Perspective.

**Situation** (extensional) — a scoped subgraph under one
⟨agent, context, validity⟩ tuple, reifying the σ-state. A Situation
*satisfies* a Perspective when its bindings cover the concepts the
perspective requires.

The same physical column can carry multiple valid interpretations:

| Agent | Asset | Concept | Meaning |
|-------|-------|---------|---------|
| *(universal)* | `CUST_ADDR_1` | PostalAddress | Default interpretation |
| Risk | `CUST_ADDR_1` | RegulatoryCorrespondenceAddress | Compliance use |
| CRM | `CUST_ADDR_1` | PrimaryMailingAddress | Customer outreach |

All three are valid simultaneously. The universal binding
($\text{agent} = \top$) is the default; agent-specific bindings are
additive overlays that never invalidate it.

---

## 5. From Questions to Answers

### The interpretation function

`interprets(asset, concept, σ) → binding` is the core formal model.
The asset and concept are mandatory; σ is the scope — a structured
record with independently projectable fields. Each binding carries
provenance, confidence, epistemic status, temporal validity, and a
pointer to any superseded prior.

The function is **partial** ($\rightharpoonup$): gaps are meaningful.
A missing binding is a first-class signal — the system does not know
how this asset maps to this concept in this scope, which is different
from knowing no such mapping exists.

### Ranking candidates: `relevance`

`interprets` returns a binding or none. But before interpretation is
asked, the system must *order* candidate concepts for an unanchored
question. This is a separate function:

$$ \texttt{relevance}(c \mid \sigma, \text{seed}) \propto
   f_{\text{agent}}(\sigma.a,c) \cdot
   f_{\text{context}}(\sigma.x,c) \cdot
   f_{\text{intent}}(\sigma.i,c) \cdot
   f_{\text{seed}}(s_{\text{seed}},c) $$

`relevance` is a **factor product** over the weighted edges of the
meaning graph. TMS evaluates it in **log space with integer penalties**:
the product becomes a sum, and ranking becomes a minimum-cost
selection — no partition function, no floating-point underflow.

The `interprets` / `relevance` split is load-bearing. `interprets`
returns truth (or its absence); `relevance` returns a score used to
*order* candidates. Conflating them was a design mistake in the
earlier TMS-1 architecture; the split serves different phases of the
answer pipeline.

### One proof structure, multiple readings

Here is the unifying insight. A fact in the meaning graph becomes
true through exactly two combination modes:

- **AND, within one rule firing** — the conclusion holds *because*
  every premise did. Combine the premise annotations with one
  operator, ⊗.
- **OR, across firings** — the same fact can be produced by several
  rules; it holds if *any* does. Combine those with another
  operator, ⊕.

Different choices of what ⊕ and ⊗ *compute* yield different readings
of the same proof structure. The rules do not change; only the
algebra does:

| Reading | ⊕ (OR) | ⊗ (AND) | What it computes |
|---------|--------|---------|------------------|
| **Existence** | ∨ | ∧ | Does a derivation exist? |
| **Cost / ranking** | min | + | Cheapest derivation = most relevant concept |
| **Confidence** | max | × | Most probable derivation |
| **Staleness** | min | + | Freshest derivation (sum decay within, min across) |
| **Audit trail** | merge top-k | extend proofs | The actual proof paths (k-approximate) |

The first four are *aggregating* readings: they collapse to a scalar
and lose the proof paths. The fifth — top-k proofs — is
*path-preserving*: it retains the derivations for audit and
explanation surfaces.

This is not a theoretical curiosity. The cost reading is how
`relevance` ranks candidate concepts. The staleness reading is how
freshness is computed — decay accumulates additively within a
derivation and the fact takes its freshest available derivation,
identical in structure to cheapest-cost ranking. The contestation
reading (why-provenance filtered by a strength preorder) is how the
system surfaces conflicting bindings without silently picking a
winner.

The formal backing (Green, Karvounarakis & Tannen 2007
[@green2007provenance]) is that all of these are one universal object
— a polynomial over the source-tuple ids — read through different
homomorphisms, so they cannot disagree with each other. The
discipline this names: when a new soft-layer computation enters the
system, identify *which semiring it is* — do not build a parallel
mechanism. The proof structure is authored once; the aggregator is a
parameter.

### The four outcomes

The partial interpretation function surfaces its honesty through the
**Asset-Anchored Graph** (AAG) — the query surface that produces one
of four first-class outcomes:

| Outcome | Definition |
|---------|------------|
| **RESOLVED** | A single admissible binding under σ. |
| **CONTESTED** | Two or more admissible bindings survive the strength preorder — the maximal antichain. Returned with separating priorities as computed attribution. |
| **BLOCKED** | No admissible binding, and the candidate set is known complete. The dead end is genuine. |
| **OPEN** | No admissible binding, and completeness is **not** asserted. The system does not know whether more bindings exist. |

The four states form a strict hierarchy: **open > blocked > contested
> resolved** (the worst per-need outcome dominates). OPEN outranks
BLOCKED because OPEN admits silent incompleteness — the system cannot
rule out a missing binding it should have known about. BLOCKED, while
negative, is honest: completeness is asserted and the dead end is
genuine.

The BLOCKED / OPEN split is the single largest semantic gain over
catalog-style systems. Without OPEN, every gap is reported as BLOCKED
and the system lies confidently.

### The closed-schema / open-facts seam

One sentence captures the seam most likely to confuse:

> The model is **closed over the schema** and **open over the facts**,
> and `complete(rel, σ)` is the single point at which they meet.

The schema is a closed world: a property it does not declare does not
exist. The facts are an open world: the absence of a binding means
unknown, not false — unless `complete(rel, σ)` is explicitly asserted
for the relation in scope, at which point absence collapses to
known-absence.

This reconciles the partial interpretation function (gaps are
meaningful) with closed-world validation: the two stop being in
tension once closure is a *fact in the graph* rather than a property
of the engine.

---

## 6. Building It

### Two phases

Graph construction (Phase 1) and answer finding (Phase 2) have
different participants, latency budgets, and failure modes. The
handoff is the materialised graph.

**Phase 1 — Construction** is a ping-pong between layers:

- **Pass 1a: P → C/O.** Profile physical tables; seed concepts from
  column metadata, prose, and query logs; anchor to external
  ontologies where justified.
- **Pass 1b: P + C/O → L.** For each required entity, propose a
  logical class with attributes; bind each attribute to physical
  columns via `maps_to` edges.
- **Feedback loops.** Three fire at construction time: an L gap
  triggers O refinement; a confirmed O concept triggers L extension;
  realising an L attribute reveals latent P structure. A fourth loop
  fires continuously after navigation begins: query patterns reveal
  where the graph needs more work.

**Phase 2 — Navigation** is the mechanical downward traversal:
C → O → L → P, following binding edges and computing the minimal
covering subgraph. The phase boundary is the confirmed concept set:
steps before it are fuzzy (may require dialogue); steps after it are
deterministic.

![Three movements through a concept graph: vertical navigation (blue), lateral discovery (orange), and backtracking from a dead end (red). The analyst's actual path is never the clean hierarchy.](figures/fig5-discovery-movements.pdf)

### Three routes, one steady state

There are three ways to start building the graph; all converge on the
same operating model:

- **Route A (concept-first):** Start with taxonomy or ontology, map
  downward to data. Risk: comprehensive artefacts nobody uses.
- **Route B (asset-first):** Start with data products, align upward
  to concepts. Risk: local optimisation without coherence.
- **Route C (use-case-first):** Start with high-value questions
  spanning domains. Build the structure needed to answer them.
  Risk: islands that do not reconcile.

TMS favours Route C because its failure modes are more recoverable
than Route A/B failures. All routes converge on a thin global sketch
(shared types, core relationships, federation protocol) with
domain-by-domain implementation underneath.

![Three starting strategies, one steady state. The choice is not permanent — it is a choice of entry point. Each route carries a characteristic risk.](figures/fig6-convergence.pdf)

### Constraints as data, not code

The meaning graph is not a passive store. Edges carry typed weights
that parameterise inference, and conditional rules attach to nodes.
Rules classify by **kind**, each compiling to a distinct executable
head: definitional (constitutive derivation), authority (deontic
gates), preference (soft penalty into the factor sum), mechanism
(tagged to bar associative misuse), and guard (traversal filters).

**Hard constraints** encode policy and regulatory requirements —
violation means rejection. **Soft constraints** encode preferences —
violation means confidence reduction. Both are **data in the graph**,
not code in an engine. They carry provenance, temporal validity, and
agent scope. Adding a constraint never invalidates existing bindings.

---

## 7. The OVM Substrate

OVM (Ontology Virtual Machine) is the formal reasoning substrate
underneath TMS — a **specification**, not a product. It defines what
LinkML and OWL constructs *mean* as executable Datalog, and how the
two languages connect via bridge predicates. Any system that
implements these rules correctly is a valid OVM runtime.

### Why it exists

The ontologist thinks in classes, properties, axioms (OWL,
open-world). The data modeller thinks in tables, columns, constraints
(SQL, closed-world). LinkML sits between them — `class_uri` for the
ontologist, `required` for the modeller — but generated artefacts
have traditionally been disconnected parallel exports. OVM unifies
them: both sets of conventions are expressed as Datalog rules in the
same program, and bridge predicates connect them.

### Entailment in TMS

No OWL DL reasoner runs anywhere in the system. There is no implicit
description-logic entailment, no open-world inference, no
chase-to-fixpoint over OWL axioms. OWL and LinkML constructs acquire
their operational meaning by compiling into **explicit Datalog rules**
that execute over the tuple substrate. The rule program *is* the
semantics.

"Entailment" in TMS always means explicit, stratified, decidable rule
evaluation — never implicit DL closure. The fragment is closed-world
(scoped per relation), stratified, PTIME, and decidable.

### Standards over invention

| Concern | Standard |
|---------|----------|
| Data catalog | DCAT [@w3c2024dcat] |
| Policy expression | ODRL [@w3c2018odrl] |
| Provenance | PROV-O [@w3c2013provo] |
| Validation | SHACL [@w3c2017shacl] |
| Vocabulary | SKOS [@w3c2009skos] |
| Schema modelling | LinkML [@moxon2023] |

TMS adopts W3C / community standards where they exist and composes
them under a unifying substrate. This reduces integration cost,
enables regulatory interoperability, and prevents vendor lock-in.

---

## 8. The Six Invariants

Six load-bearing properties constrain the entire architecture. Each is
enforced mechanically; each follows from one of the six traditions.

| # | Property | Meaning |
|---|----------|---------|
| P1 | Multi-level reasoning independence | Changes at one level do not force changes at another |
| P2 | Bidirectional traceability | Concept → asset and asset → concept, both enumerable |
| P3 | Multiple valid perspectives | Distinct agents may bind the same asset differently |
| P4 | Non-destructive evolution | Adding a binding never invalidates existing valid ones |
| P5 | Audit evidence as byproduct | Every binding carries non-null provenance |
| P6 | Federated evolution | Local additions require no global coordination |

### Identity as perspectival isomorphism

Entity identity is prerequisite for semantics but is itself
parameterised by agent and context — perspectival isomorphism, not
`owl:sameAs`:

$$ \texttt{identifies}(\text{agent}, \text{entity\_a}, \text{entity\_b}, \text{context}) \rightarrow \text{binding} $$

Two representations identify the same entity when they participate in
compatible roles within a relational structure — homomorphism, not
global equality. Scoped equivalence ($\texttt{equiv}(A, B, \sigma)$)
is defeasible: a contested identity resolution surfaces like any
other contestation.

---

## 9. The Wider Vision: Semantipolis and Bazaar

TMS operates inside a broader vision: a federated semantic city
(Semantipolis) with a governed data marketplace (Bazaar) at its
centre.

```
Semantipolis  →  the governed data city
  Bazaar      →  the marketplace (find, understand, use, publish)
    TMS       →  the semantic infrastructure (layers, graph, interprets)
      OVM     →  the reasoning substrate (Datalog entailment)
```

**Semantipolis** is the overall shape — a federated semantic city
where neighbourhoods (domains) evolve independently but share
standards, vocabularies, and contracts at their boundaries. Three
invariants hold at boundaries: semantic bijectivity (every data
product maps bidirectionally to the global semantic model),
contractual state integrity (contracts are stateful, executable
artefacts), and idempotent flux (all exchanges are deterministic and
replayable).

**Bazaar** is the product surface — a governed marketplace where
producers describe and publish data products, and consumers discover,
evaluate, and obtain governed access. Bazaar does not move data; it
moves *understanding*. It operates across four semantic planes:

| Plane | Question | Standards |
|-------|----------|-----------|
| Inventory | What exists? | DCAT, DPROD |
| Semantics | What does it mean? | SKOS, LinkML |
| Evidence | Is it trustworthy? | PROV-O, DQV |
| Governance | Can I use it? | ODRL, DCON |

Governance, data quality, lineage, and access control are **not** a
sixth layer. They are concept hierarchies in the meaning graph,
applied as overlays on any traversal. This is what makes compliance
and audit queries rather than documentation projects — satisfying
regulatory expectations like BCBS 239 [@bcbs2013] and the ECB RDARR
Guide [@ecb2024] by construction rather than by parallel artefact
production.

---

## 10. Document Ladder

This paper is the single-entry overview. For depth, the document
ladder is increasingly technical:

1. **[semantipolis-and-bazaar.md](semantipolis-and-bazaar.md)** —
   vision paper: Semantipolis, Bazaar, and TMS's place in that world.
2. **[motivation.md](motivation.md)** — why the meaning gap and the
   six traditions force this model shape; competitive landscape.
3. **[logical-architecture.md](logical-architecture.md)** — the model
   in reference form: layers, `interprets`, `relevance`, MeaningEdge,
   situations, AAG, OVM.
4. **[formal-model.md](formal-model.md)** — semantic spine: six
   invariants, primitive function, semiring readings, AAG outcomes,
   closed-schema / open-facts seam.
5. **[technical-architecture.md](technical-architecture.md)** — how
   this model is currently implemented; the replaceable implementation
   posture.

<!-- pandoc generates the References section automatically from references.bib -->
