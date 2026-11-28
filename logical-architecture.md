# Logical Architecture

*The TMS2 meaning model in reference form.*

This document is "just the facts" — what TMS2 models, named once.
Operational and module choices live in
[`technical-architecture.md`](technical-architecture.md). Architectural
commitments and their rationale live in
[`../decisions.md`](../decisions.md). In the core document ladder this
is the model reference between [`motivation.md`](motivation.md) and
[`formal-model.md`](formal-model.md); the implementation in
[`technical-architecture.md`](technical-architecture.md) is downstream
and replaceable.

---

## Conventions

- **LinkML** is the canonical language for L3/L4/L5 schema and ontology
  structure.
- **CSV** is the authoring format for L2 SKOS vocabularies.
- **YAML** is the format for rules, configuration, and structured
  metadata.
- **Markdown** is the format for all prose — machine/agent-accessible
  by design.
- **Semantic web standards** (SKOS, DCAT, PROV, ODRL, OWL RL) are
  adopted as scope grows; RDF/SPARQL are projection surfaces, not
  substrate.
- **Federation-first**: domains extend the graph independently; no
  monolith.

### Namespace discipline

> **Status — design, not yet implemented (DEC-111).** The shape
> described in this section and in the §"Three 'domain' senses"
> table below is the *target* contract that the next standard
> cycle's Phase A→D work lands. Current runtime (`domains/wis/`,
> `domains/global/`, the bootstrap pipeline) still uses the legacy
> shape: free-text `data_domain` / `data_platform` top-level
> manifest fields; two-key `prefixes` block (`scheme`,
> `perspective`) per DEC-109; multi-prefix L3/L4 splits
> (`wis-q:` / `wis-prop:` / `wis-key:` / `wis-conn:`); firmwide
> `phys:`. See `decisions.md` DEC-111 for the design and
> `docs/drafts/tms-namespace-and-org-decisions.md` for the
> Phase A→D sequencing. Updates to this section land alongside
> Phase A.

Every authored row carries a CURIE that expands to a globally
resolvable URI. The shape is **uniform across all five layers and all
domains**:

```
https://vocabulary.jpmorgan/tms/{authoring-slug}/{kind}/{local-name}
```

- `{authoring-slug}` is the federation-registered name of the
  authoring unit (`wis`, `seal`, `global`, `cib-hr`, `corporate-hr`,
  …) — single-segment, lowercase, hyphen-disambiguated. Each slug is
  registered exactly once.
- `{kind}` is one of a closed enum: `concept` (L2 concepts),
  `ontological` (L3 — covers OntologicalClass and QualitySpace),
  `logical` (L4 — covers LogicalEntity, LogicalProperty, LogicalKey,
  LogicalConnection), `physical` (L5 — covers PhysicalTable,
  PhysicalColumn, ForeignKey, EncodedValue), `scheme`, `perspective`,
  `edge`, `rule`.
- The kind in the URI is the **layer-level identifier**, not a
  fine-grained sub-type. Sub-type discrimination lives in the row's
  YAML block name (L3/L4/L5/edges) or row attribute (L2's
  `tms:conceptType`). One prefix per kind, no per-sub-type splits —
  this is what makes the rule simple for new domains and authors.

A single registered exception applies to firmwide reference
taxonomies (org-units, business-functions, platforms, platform-types)
authored in `domains/global/`: those use the bare-`tms:` shape
`https://vocabulary.jpmorgan/tms/{kind}/{local-name}` (no slug
segment). The federation lake registers this under a synthetic slug
at export time.

**LoB / Sub-LoB / business-function are metadata, not URI segments.**
A re-org changes the metadata, not the URIs.

### Three "domain" senses kept separate

The word "domain" carries three distinct senses; the metamodel keeps
them apart:

| Sense | What it identifies | Where it lives | Hierarchical? |
|---|---|---|---|
| **Authoring unit** | TMS slug (`wis`, `seal`, `cib-hr`) — coherent unit of authored artefacts | URI slug + filesystem `domains/<slug>/` | No — flat single-segment slugs |
| **Org unit** | LoB / Sub-LoB (CIB, CCB, AWM, Corporate-Functions, Tech-Assets) | `business.org_unit` + `business.sub_org_unit` on `domain.yaml` | Yes — SKOS broader on firmwide `tms:org-unit/...` concepts |
| **Business function** | Subject area (HR, Finance, Risk, Application-Inventory, People-Data) | `business.business_function` on `domain.yaml` | Sometimes — broader/narrower available |

The same business function may exist in multiple LoBs (CIB/HR vs
CCB/HR vs Corporate-Functions/HR); each authoring unit carries its
own slug (e.g. `cib-hr`, `ccb-hr`, `corporate-hr`) plus `business:`
metadata identifying which LoB owns it. Federation alignment is the
mechanism that lets cross-LoB consumers reconcile.

Reference taxonomies (org-units, business-functions, platforms,
platform-types) are **authoritative outside TMS-2** — the firm has
canonical sources. TMS-2 references them by URI; hand-authoring is
bootstrap-only (rows tagged `authoring_status: bootstrap-stub`); ETL
ingestion from canonical sources replaces stubs in a future cycle.

---

## 1. The meaning gap

Enterprise data professionals spend more than half of their time not on
analysis but on finding, interpreting, and reconciling data. The root
cause is a **meaning gap** between human intent and the data that could
answer it — structured across four levels (intent, domain concepts,
logical models, physical assets), and *moving*, because questions
evolve through contact with the landscape. The deepest risk is not
visible failure but **silent incompleteness**: results that look right
because the gap was crossed by guesswork rather than by structure. TMS2
makes the gap and its crossings explicit. The longer treatment of the
gap (analyst vignette, evolution dynamics, why current tools miss it)
is deferred to the explainer.

---

## 2. Where TMS2 fits

```
Bazaar  →  what users see (find, understand, use, publish)
  TMS   →  how meaning is structured (layers, graph, interprets)
    OVM →  how schemas reason (Datalog entailment, formal semantics)
```

**Bazaar** is the product surface — a governed data marketplace built
on four planes (Inventory / Semantics / Evidence / Governance). See
[`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md).

**TMS** (The Meaning Stack) is the internal architecture of Bazaar's
Semantics plane — five abstraction layers, a meaning graph with
authored and derived edges, the `interprets` function, and a
multi-stage NL→SQL pipeline. TMS is infrastructure, not user-visible.

**OVM** (Ontology Virtual Machine) is the formal reasoning substrate
underneath TMS (§12). LinkML and OWL constructs are expressed as
Datalog rules; the rules *are* the semantics.

---

## 3. The six invariants

| | Property | Meaning |
|---|---|---|
| P1 | Multi-level reasoning independence | Each level is reasonable on its own; no structural coupling |
| P2 | Bidirectional traceability | Asset → concept and concept → asset, both fast |
| P3 | Multiple valid perspectives | Distinct agents may bind the same asset differently — data, not error |
| P4 | Non-destructive evolution | History is append-only; the *record* is monotonic, not the verdict |
| P5 | Audit evidence as byproduct | The traversal path is the provenance record |
| P6 | Federated evolution | Domains extend the graph independently |

These six follow from six independent intellectual traditions
(model-theoretic semantics, semiotics, structural linguistics, pragmatic
philosophy, conceptual space theory, information flow theory). The
derivation lives in the explainer.

---

## 4. The five layers

| Layer | What | Storage |
|-------|------|---------|
| L1 — Intent | The user's question in natural language | not stored — it is `σ.intent` (§5) |
| L2 — Concepts | What things mean (SKOS vocabularies) | tuples |
| L3 — Ontological | What things are (domain classes, structural properties) | tuples |
| L4 — Logical | How things are modeled (business entities) | tuples |
| L5 — Physical | Where things live (tables, columns, files) | tuples |

The layers are levels of abstraction, not a strict stack. A physical
asset participates in multiple concepts; a concept connects laterally
to other concepts as well as downward. The graph is the territory; the
layers are the on-ramp.

**Layer 1 is scope, not state.** Intent is the `σ.intent` projection
of scope (§5), parameterizing interpretation rather than living in the
graph. The four addressable state layers are L2–L5.

**External ontology posture.** External ontologies (FIBO, schema.org,
Dublin Core, gist, CCO) link via `onto:ExternalAlignment` with typed
pointers (`CloseMatch`, `Subclass`, `Equivalent`) — inspiration and
interop anchors, not normative imports. The alignment is a typed IRI
pointer, not an `owl:imports`. **TMS is its own upper vocabulary**
(DEC-096); the W3C horizontals named in §8 (SKOS / DCAT / DPROD /
PROV / DQV / ODRL / DCON) are the only externally adopted vocabularies.

**Cross-layer connections.** Three named edge types:

- `maps_to` — L5 column → L4 logical property
- `realizes` — L4 logical class → L3 ontological class
- `grounded_in` — L3 ontological class → L2 SKOS concept

Every column traces from raw data to business concept (P2).

---

## 5. The interpretation function

The core formal model:

```
interprets(asset, concept, σ) → binding
```

The asset and concept are mandatory; **σ** is the *scope* — a structured
record `⟨agent, context_concept, intent, validity⟩` carried as one
parameter, with fields projected as needed (`σ.agent`,
`σ.context_concept`, `σ.intent`). σ.context is split (DEC-099) into a
typed `context_concept` (a perspective-kind concept; participates in
identity) and a free-form `context_description` (prose; not in the
intern key). Agent and context stay independently quantifiable as
projections, never
fused into one opaque token. **Meaning is a relationship between a data
artifact and a conceptual framework held by an agent in a context** —
not a property of data.

In TMS2 the primitive is a tuple row, not a reified RDF resource. Each
binding carries provenance, confidence, scope, temporal validity (in
`σ.validity`), epistemic status (categorical: `asserted` /
`inferred` / `contested`, separate from numeric confidence), and a
pointer to any superseded prior. The function is partial: gaps are
meaningful — silent incompleteness has a name.

The same physical column can mean different things to different teams:

| Agent | Asset | Concept | Meaning |
|---|---|---|---|
| *(universal)* | `CUST_ADDR_1` | `PostalAddress` | Default interpretation |
| Risk | `CUST_ADDR_1` | `RegulatoryCorrespondenceAddress` | Compliance use |
| CRM | `CUST_ADDR_1` | `PrimaryMailingAddress` | Customer outreach |

All three are valid simultaneously (P3). The universal binding
(`agent = ⊤`, the maximal element of the agent partial order — *not*
`NULL`, which would make a meaningful default look like missing data)
is the default. Agent-specific bindings are additive overlays — they
never invalidate the universal case (P4).

### Ranking candidates: `relevance`, distinct from `interprets`

`interprets` defines the binding *contract* — σ-scoped, no `seed`.
Ranking candidate concepts at query time is a *separate* function,
`relevance`, which additionally takes the ephemeral query `seed`. Both
read the same factor graph — the typed, weighted edges whose factor
potentials are the `weight` values on `MeaningEdge` rows:

$$\text{relevance}(c \mid \sigma, \text{seed}) \propto f_{\text{agent}}(\sigma.a,c) \cdot f_{\text{context}}(\sigma.x,c) \cdot f_{\text{intent}}(\sigma.i,c) \cdot f_{\text{seed}}(s_{\text{seed}},c)$$

Lowercase symbols are *instances*: $\sigma.a, \sigma.x, \sigma.i$ are
the agent, context, and intent projections of scope; $s_{\text{seed}}$
is the seed concept (disambiguated from the asset domain $S$). Intent
enters through σ; `seed` never joins the binding signature — it is
transient query state, not addressable binding state.

The factor product ranks candidate bindings by posterior relevance —
replacing unweighted graph traversal with probabilistic inference.

The engine evaluates this in **log space with integer penalties**: the
product becomes a sum and MAP ranking becomes a minimum-cost selection
in the tropical $(\min, +)$ semiring — no partition function, no
floating-point underflow. The probability-domain product is the
exponential shadow of the integer-penalty sum (formal-semantics A.5);
the same factor graph read through a different semiring.

### One proof structure, multiple semiring readings

`relevance` (above) and the freshness derivation in §10 are not two
separate machines. They are two readings of the same provenance-
annotated proof structure — the factor graph of weighted `MeaningEdge`
rows plus the Datalog derivations layered on top. Per Green,
Karvounarakis & Tannen (2007), the proof shape is fixed; the
aggregation rule is the parameter. Four readings of that structure
already appear in this document:

| Reading | Semiring | Where |
|---|---|---|
| MAP ranking (cheapest derivation) | Tropical $(\min, +)$ on integer penalties | §5 `relevance` |
| Probability-domain readings | Viterbi $(\max, \times)$ and additive probability variants on $[0,1]$ — the exponential shadow | §5 (formal-semantics A.5) |
| Staleness aggregation | Tropical $(\min, +)$ — sum within a derivation, min across | §10 freshness |
| Contestation (non-dominated set) | Why-provenance filtered by the strength preorder | §10 contested antichain, §11 |

The discipline this names: when a new soft-layer computation enters
the system, identify *which semiring* it is — do not re-derive a
parallel mechanism. The proof structure is authored once (factor
potentials on edges, derivation identity `usesInput(B, D, I)` on rule
heads — §10, ISS-123); the aggregator is a parameter. Future readings
— top-k proofs for "alternative explanations" surfaces, dual-number
aggregators if a learned weight ever enters — slot in at the same
seam without changing the rules above them.

This is a framing commitment, not an engine commitment. Module A's
hand-SQL implements the tropical reading directly; the OVM rules (§12)
carry the proof structure that other readings reuse. The unification
is in how §5 and §10 are *described* and how new soft-layer
computations are *added*, not in any new runtime component.

### Provenance-algebra contract for future readings

A future parametric evaluator should vendor the *abstraction*, not a
particular Datalog engine. The proof driver has one skeleton —
semi-naive fixpoint over joins — and the provenance reading supplies
the algebra carried with each tuple. The language-neutral contract is
the seven-part shape:

$$
(T, \bar{0}, \bar{1}, \oplus, \otimes, \ominus, \doteq)
$$

where $T$ is the tag carrier, $\bar{0}$ is no derivation,
$\bar{1}$ is the given/neutral tag, $\oplus$ combines alternative
derivations, $\otimes$ combines conjunctive rule premises,
$\ominus$ is the operation admitted for stratified negation, and
$\doteq$ is the saturation check used by the fixpoint driver.
For absorptive semirings $\doteq$ is ordinary equality; for bounded or
approximate tags it is the explicit stopping rule.

Each concrete reading must discharge three obligations:

1. $(T, \oplus, \otimes, \bar{0}, \bar{1})$ is a commutative
   semiring: $\oplus$ and $\otimes$ are associative and commutative,
   $\bar{1}$ is neutral for $\otimes$, $\bar{0}$ is neutral for
   $\oplus$ and annihilating for $\otimes$, and $\otimes$ distributes
   over $\oplus$.
2. Under recursion, either $\oplus$ is idempotent / absorptive enough
   to converge, or $\doteq$ is a sound terminating saturation rule.
   The Green et al. result covers positive recursion-free Datalog; in
   recursive settings the provenance object becomes a fixed-point
   semantics, so arbitrary tag spaces are not automatically valid.
3. The reading declares its retraction mode: **incremental** when
   deletion can be maintained by over-delete + rederive (DRed-style),
   **recompute** when the carrier loses information needed to
   decrement soundly.

The current and expected readings fit this contract as follows:

| Reading | Carrier | $\oplus$ | $\otimes$ | Exact? | Retraction | Path-preserving? |
|---|---|---|---|---|---|---|
| Existence | Boolean | $\lor$ | $\land$ | yes, idempotent | incremental | no |
| MAP ranking | non-negative integer penalties plus $\infty$ | $\min$ | $+$ | yes, absorptive | incremental | no |
| Viterbi / max-probability | $[0,1]$ | $\max$ | $\times$ | yes, absorptive | incremental | no |
| Additive probability | $[0,1]$ | $a + b - ab$ | $\times$ | approximate unless independence assumptions are explicit | recompute | no |
| Staleness / confidence decay | tropical penalty with time parameters | $\min$ | $+$ plus decay parameterization | parameter of tropical | inherits tropical | no |
| Top-k proofs | bounded proof sets | merge, keep best $k$ | pairwise concat, keep best $k$ | $k$-approximate | recompute | yes |

Aggregating readings are deliberately lossy: they rank or collapse
alternatives but cannot reconstruct a derivation path. Top-k proofs is
the path-preserving reading; use it for audit / explanation surfaces,
not as a scalar ranking substitute. Because the reading is a parameter
of the proof skeleton, the same rules may be evaluated once under a
lossy ranking algebra and again under a path-preserving proof algebra
without changing the rule text.

---

## 6. Perspectives and situations

The σ scope record `⟨agent, context_concept, intent, validity⟩` has
two distinct poles, and the metamodel distinguishes them (DEC-097,
DEC-099):

- **Perspective** (intensional pole — *the Description*). A
  `skos:ConceptScheme` acting as a factor parameterization;
  different perspectives select different conditional weights and
  produce different posterior rankings from the same evidence.
  Concepts belong to multiple schemes (`skos:inScheme` is
  many-to-many).
- **Situation** (extensional pole — *the reified σ-state*). A
  scoped subgraph under one ⟨agent, context_concept, validity⟩
  tuple. A *Situation* `satisfies` a *Perspective* when its
  bindings cover the concepts the perspective requires.

`σ.context` itself is split (DEC-099): `context_concept` is a
perspective-kind concept (i.e. one whose `denotes` resolves to a
`Perspective`) and is the typed discriminator that participates in
identity; `context_description` is free-form SME prose and is
identity-irrelevant. Two situations that share agent and validity
but differ in `context_concept` are distinct StoredSituations; the
same two with different prose are the same StoredSituation.

`Concept.denotes` is itself a polymorphic FK with four realizers
(DEC-103.A): `OntologicalClass` (thing), `QualitySpace` (property),
`Perspective` (perspective), `DualKind` (dual). At the substrate it
emits as a `denotes_id + denotes_kind` discriminator pair on the
`tms2.concept` row. The four `tms:conceptType` values map 1:1 to the
four realizer kinds — `{thing, property, perspective, dual}`. (TMS-1
used the legacy label `aspect` for what TMS-2 now names `property`;
cycle 3a aliases `aspect → property` at parse time.)

**Perspective vs QualitySpace — DnS-grounded role split.** Both are
expressible as `skos:ConceptScheme` at the SKOS layer (mechanism), but
they sit at different DnS joints and carry different roles in the
meta-graph:

- **`Perspective`** (DnS Description) — a use-scenario / framing
  ⟨agent, context, intent⟩. Few per firm: Risk, Marketing, Finance,
  Channel, Analytics, Universal. Lives in `domains/global/` and is
  imported by every domain that wants to be queryable from those
  framings. Members of a perspective are concepts the perspective
  *prioritises* — they're the vocabulary the agent reaches for first.
- **`QualitySpace`** (Gärdenfors quality region / DnS Parameter
  Region) — a property's value-range. Many per domain: every
  controlled vocabulary (state codes, country codes, SAP company
  IDs, status codes) is a QualitySpace whose members are the
  individual code values. Cycle 3a mints one QualitySpace per
  code-list scheme.

Code-list schemes are QualitySpaces, *not* Perspectives. The
distinction is load-bearing: a query "what's the credit risk
view of this account?" parameterises on a Perspective; a query
"what statuses can this column hold?" looks up the column's
QualitySpace and enumerates its members.

Two kinds of Situation exist:

- **`StoredSituation`** — persisted; interned by ⟨agent,
  context_concept, validity⟩ so the same typed scope-tuple has one
  home for its bindings. Never carries `intent`.
- **`QuerySituation`** — the AAG under construction (§11);
  transient with respect to the canonical graph; carries
  `σ.intent`. Loggable as observability artefact (§9 fourth
  feedback loop).

**Cross-cutting concern schemes** (governance, quality, lineage,
classification) are perspective instances. They are ordinary concept
hierarchies in the meaning graph, not a separate subsystem. The same
mechanism gives perspectives a hierarchy: a parent perspective is
denoted by a perspective-kind concept; child perspectives are
denoted by SKOS-narrower perspective-kind concepts. The hierarchy
*of perspectives* is realized as the hierarchy *of their denoting
concepts* — no `Perspective.broader` slot is needed.

### Worked example: same question, different rule by σ.context

A marketing question — "total sales per customer in 2026-Q2" — has
two valid answers depending on what *customer* means. The pieces:

| Element | Individual reading | Household reading |
|---|---|---|
| Perspective-kind concept (L2) | `concept:customer-as-individual` | `concept:customer-as-household` |
| Perspective denoted | `P_indiv` | `P_hh` |
| StoredSituation | σ_indiv = ⟨marketing, `customer-as-individual`, [2026-Q2]⟩ | σ_hh = ⟨marketing, `customer-as-household`, [2026-Q2]⟩ |
| `satisfies` | `P_indiv` | `P_hh` |
| Customer concept's denotation | `OntologicalClass(Person)` | `OntologicalClass(Household)` |
| Aggregation Rule | `in_situation = σ_indiv`, `applies_at = L4`, `condition`: customer ∈ Person, body: Σ products of customer | `in_situation = σ_hh`, `applies_at = L4`, `condition`: customer ∈ Household, body: Σ over members → Σ products per member |

Both StoredSituations share the same `agent_scope` (the marketing
team) and the same validity window. They are distinguished — and
interned separately — by `context_concept`. Both perspective-kind
concepts are SKOS-narrower than a parent `concept:marketing`, so
"sub-perspectives of marketing" is a property of the concept graph,
not of the metamodel.

At query time, a `QuerySituation` carries `σ.intent` (the projection
the analyst wants) and inherits its `context_concept` from the
NL-resolution step. The matching `Rule` fires by `in_situation` +
`applies_at` + `condition` (κ); the answer is aggregated under the
selected reading. P3 (multiple valid perspectives) lets the same
physical column carry both readings via separate `Binding` rows;
the system surfaces both with attribution rather than merging.

**Inheritance under ⊑_A is downward** by default — broader agents'
bindings cascade as defaults to narrower agents (parallel to
⊑_S asset inheritance, Appendix A.1). The strength preorder over
candidate bindings is (1) authority hard gate, then (2) preference
penalty, then (3) **agent specificity as tie-break** (DEC-122):
when two admissible bindings have equal penalty and their authoring
agents lie on the same ⊑_A path, the binding from the narrower
agent dominates. This eliminates the "legitimate override looks
contested" failure mode without granting agents implicit override
power — a narrower agent's binding can still be beaten by a better
preference signal from a broader one. Aggregation queries ("show me
everything under A_b") are an explicit secondary mode.

**Isolation.** Perspectives are isolated in scoped subgraphs via
`StoredSituation` — a `scope` reference in the tuple store, named
graphs in an RDF projection. Cross-perspective queries take the
union of visible bindings; conflicts are **explicit** — the system
surfaces disagreement with attribution rather than merging silently.
This stays within RDFS+ / OWL 2 RL semantics on projection (P3
requires staying out of OWL DL's single-model semantics).

---

## 7. The meaning graph: frame and body

The meaning graph is one graph. Two metadata-distinguished classes of
edge co-populate it.

### Frame (curated structure)

Rigid, load-bearing, deliberately placed: SKOS taxonomies, authored
cross-layer mappings, layered relationships. Frame edges have
`provenance = authored`.

### Body (adaptive similarity)

Continuous, navigable: embedding-based proximity edges, co-usage
patterns. Body edges have `provenance = derived`. ANN results
materialize into explicit edges — the index is a library call; the
graph is the record.

### Why one graph

Frame without body is exposed scaffolding (it can only find what has
been explicitly connected). Body without frame collapses (it surfaces
associations with no auditability). The distinction is a **metadata
property of edges**, not an architectural boundary between subsystems.

### Two orthogonal axes on edges: provenance and causal type

The frame/body axis (provenance — *who authored or derived this edge*)
is one dimension. A second, orthogonal dimension applies to every
edge: its **causal type** — *associational* ("X correlated with Y") or
*mechanism-bearing* ("intervening on X changes Y"). The two are not
the same. A high-weight authored edge can be associational; a
low-weight derived edge can be mechanism-bearing.

Naming associational and mechanism-bearing edges as distinct *types*
rather than the same type with different weights prevents a class of
subtle errors where a system asks "what follows from X?" and confuses
correlation with intervention.

The schema admits both axes. Whether a deployment uses the causal axis
at query time (rung-2/3 reasoning per Pearl) is a separate decision;
the schema-level distinction is a modeling discipline that costs
little to maintain and is hard to retrofit.

### MeaningEdge structure

A `MeaningEdge` is a tuple row connecting two entities at any layer
with a typed relationship. Columns include `src`, `tgt`, `rel_kind`,
`role`, `weight`, `provenance`, `causal_type`, `confidence`, `scope`,
validity bounds.

`rel_kind` discriminates the edge: `maps_to`, `realizes`,
`grounded_in`, `classified_by`, `broader`, `narrower`, layered
relationship subclasses (next), and others.

### Layered relationships

Relationships *between classes* are first-class and layered, parallel
to the cross-layer connectors of §4:

```
L3:  OntologicalRelationship   (src/tgt = L3 classes)
                ↑ realizes
L4:  LogicalConnection         (src/tgt = L4 classes)
                ↑ maps_to
L5:  JoinKeyEvidence           (src/tgt = L5 columns; one column-pair each)
```

Each layer is a separate meaning act with its own cardinality. L3
captures the conceptual relationship. L4 captures the logical-entity
relationship (often inheriting from L3 but may narrow). L5 captures
the *observed implementation* on actual data.

**No promotion cut-off.** L4 connections can exist without L5 evidence
(asserted but unverified). L5 evidence can exist without L4 promotion
(observed but unclassified). Both states are graph-visible. Promotion
is an authoring act, not a threshold.

**Many-many through linker tables.** A many-many L4 connection
implemented at L5 via a linker table emits two `JoinKeyEvidence` rows
sharing the same L4 target. Reconstruction is a natural join over the
evidence relation grouped by L4 target.

### Query-generation obligations (DEC-105, DEC-106)

Two L5/L4 shapes where the literal column reference is not enough
to drive the query: multiplexed-enum lookup tables (one table holds
N code-lists discriminated by a key column — DEC-105) and
case-variant property qualification (column values like `Gold` /
`gold` / `GOLD` for an intended `{GOLD, SILVER, PLATINUM}` set —
DEC-106). Both share the same failure mode (silent wrong answers,
not errors) and the same architectural posture (every
SQL/Datalog/NL-to-query generator MUST inject the filter or
qualification wrapping). Implementation discipline lives in
[`technical-architecture.md`](technical-architecture.md) §3 under
"Query-generation obligations"; the relevant slots
(`EncodedValue.belongs_to_column_filter`, `LogicalProperty.qualification`)
are M1 metamodel.

---

## 8. Cross-cutting concerns

Governance, data quality, lineage, and access control are **not** a
sixth layer. They form their own decomposition orthogonal to
abstraction level:

| Concern | Question | Standards |
|---|---|---|
| Inventory | What exists? | DCAT, DPROD |
| Semantics | What does it mean? | SKOS, LinkML |
| Evidence | Is it trustworthy? | PROV, DQV |
| Governance | Can I use it? | ODRL, DCON |

Each concern applies at every abstraction level and is modeled as
concept hierarchies within its own SKOS schemes — ordinary nodes and
edges in the meaning graph, not a separate subsystem.

---

## 9. The two phases

Graph construction (Phase 1) and answer finding (Phase 2) have
different participants, latency budgets, and failure modes. The handoff
between them is the materialized graph.

### Phase 1 — construction (the ping-pong)

**Pass 1a: P → C/O.** Profile physical tables; partition columns into
genuine (stored) vs. computed (derived/aggregated); seed concepts from
column metadata, prose, and query logs; anchor to external ontologies
where justified. Output: SKOS concept schemes (C) and class hierarchy
(O) covering required terms.

**Pass 1b: P + C/O → L.** For each required entity, propose a logical
class with attributes; bind each attribute to physical columns via
`maps_to` edges with confidence and provenance. Verify realizability:
every referenced column resolves, or its derivation is traceable.

**The ping-pong dynamic.** Four feedback loops fire — three at
construction time, one continuous after navigation begins:

- **L gap → O refinement** *(construction)* — a required attribute
  has no concept home; add a concept, or scope it out and record why.
- **O concept → L extension** *(construction)* — a confirmed concept
  needs an L realization; absence of a physical binding is a
  data-acquisition finding, not silent failure.
- **L → P discovery** *(construction)* — realizing an L attribute
  reveals that its natural source is computed from elsewhere,
  exposing latent P structure.
- **Query-pattern → graph evolution** *(continuous, post-navigation)*
  — QuerySituations stream through the AAG (§11); patterns reveal
  where the graph needs more work. High-frequency BLOCKED →
  authoring priority. High-frequency CONTESTED → resolution-
  discussion priority. High-frequency OPEN → completeness-
  population priority. Concept-coverage gaps under specific
  perspectives → new authoring scoped to that σ. Cross-perspective
  frequency mismatches → concept-merge or bridge-edge candidates.
  The harvest mechanism design is tracked in **ISS-125**.

### Phase 2 — navigation (C → O → L → P)

1. Utterance → seed concepts (C). Decompose question; ANN-retrieve
   nearest `skos:Concept` URIs.
2. C → O. Traversal of broader/narrower and similarity edges; dialogue
   may prune or extend.
3. O → L. Follow binding edges to L realizations; compute minimum
   covering subgraph.
4. L → P. Translate L-subgraph query to SQL via the `maps_to` mapping
   edges.

The **phase boundary** is the confirmed concept set. Steps 1–2 are
fuzzy (may require dialogue). Steps 3–4 are mechanical.

### L→P contract: meaning_edges, not R2RML

The `maps_to` edges in `meaning_edges` are descriptive — they record
that a logical attribute *is described by* physical columns, with
confidence and transform type. This is metadata, not query execution.
R2RML (declarative SPARQL→SQL virtualization) becomes relevant only
when executing against an RDF projection; the meaning_edges are the
spec from which R2RML mappings can be *generated* when that day comes.

### CQ availability as a design constraint

Structural competency questions (reachability, orphans, coverage) are
ours to define and automate — they gate quality. Business CQs will
remain sparse: users typically cannot articulate their questions
upfront. The realistic posture: build the graph speculatively (guided
by P profiling + ontology coverage), validate structurally, and let
business CQs accumulate retroactively as evidence that paths work.

---

## 10. Constraints as layer-scoped potentials

### Five levels of graph content at reasoning time

| Level | What | Source |
|---|---|---|
| 1 | **Perspectives (σ)** | agent + context, parameterizing inference |
| 2 | **Factors** | weighted edges; structural factor potentials |
| 3 | **Asserted relationships** | frame: authored edges |
| 4 | **Inferred relationships** | body: derived edges (similarity, closures, classification) |
| 5 | **Node-attached conditional rules (κ)** | preferences, definitions, authority claims, mechanism rules attached to specific entities |

Levels 1–4 describe what *is* in the graph. Level 5 describes what
*conditionally fires* during reasoning.

A **rule** is a tuple

$$r = (\ell, \sigma, \kappa, p, \pi, \tau)$$

— layer, scope (the *same* σ that parameterizes `interprets`), condition,
penalty, provenance, validity (= `σ.validity`). Rule factors are
*conditional* — they fire on binding metadata or asset properties, not
on edge type alone — which separates them from the structural factors
at level 2.

### Rule kinds, executable as distinct heads

Rules classify by **kind** along an axis orthogonal to penalty weight.
The kinds are not cosmetic: each compiles to a different rule *head*,
which is how the type becomes executable rather than annotational.

```prolog
% definitional — constitutive derivation (IDB)
activeCustomer(C) :- customer(C), txnWithin(C, 90, days).

% authority — deontic gates
denied(C, openAccount) :- violation(C, missingKyc).
required(C, refreshKyc)  :- violation(C, missingKyc).

% preference — soft penalty into the factor sum (§5)
penalty(B, 3) :- prefersStarSchema(B), snowflakeShaped(B).

% mechanism — tagged to bar associative use, not a material implication
mechanism(intervene(X), affects(Y)) :- causalEdge(X, Y).

% guard — associative traversal must filter mechanism edges
traversable(E) :- edge(E), edge_kind(E, K), K != mechanism.
```

`violation` / `denied` / `required` are validation and deontic heads;
`penalty` feeds the tropical-semiring sum (§5); `mechanism` edges are
*marked, not chained* — flagged so they are never used as ordinary
associative evidence. Counterfactual reasoning over them needs an
explicit causal model and is out of scope here (§7). One kind taxonomy,
five executable shapes.

### Hard and soft constraints

- **Hard constraints** encode policy and regulatory requirements —
  violation means rejection. Lexicographically prior to soft.
- **Soft constraints** encode preferences and heuristics — violation
  means confidence reduction.

Both kinds are **data in the meaning graph** — not code in an engine.
They carry provenance, temporal validity, agent scope. Adding a
constraint never invalidates existing bindings (P4).

### Completeness as scoped closure

The open/closed-world choice is not a global engine setting but a
per-relation, per-context assertion. Negation-as-failure and
aggregation are sound only over a relation whose extension is *known
complete* in the relevant scope. Completeness is therefore modeled
explicitly — a `complete(relation, σ)` assertion on the Evidence plane
(§8, DQV), scoped by agent and context like any binding. A rule that
negates or aggregates names the completeness it relies on:

```prolog
trueExposure(C, sum(A), Scope) :-
    exposure(C, _, A, Scope),
    complete(exposure, Scope).
```

This reconciles the partial interpretation function (§5 — gaps are
meaningful) with closed-world validation (§12): the two stop being in
tension once closure is a *fact in the graph* rather than a property
of the engine. Absent a completeness assertion the result is not
wrong but scoped — *the total over known facts in this context* —
which the AAG reports as such (§11).

In practice `complete` assertions are not authored by hand at scale.
They are derived programmatically — from DQV completeness scores,
from pipeline-witness facts emitted by ingest jobs that consumed every
row of a source, from schema constraints (`NOT NULL`, FK closure)
crossing a context-specific threshold, or from periodic coverage
probes against the source. Each populator carries its own freshness;
the populator type is part of the assertion's provenance.

### Epistemic decay as scoped penalty

Completeness gates trust on the absence axis; freshness gates it on
the time axis. "Decay" is three problems:

- The **referent moved** (address changed, schema migrated, `active
  customer` redefined) — the truth-value flips.
- The **evidence aged** (still true, but the asserter left and the
  profiling run predates three new sources) — confidence erodes,
  truth-value unchanged.
- The **authority lapsed** (valid under a pre-2020 rule) — scope
  expired.

The third is already static (`σ.validity`). The first two need
dynamics.

**Mechanics.** Belief is a time-parameterized *reading* of an
immutable fact, never a mutation — the stored binding and its
asserted confidence stay frozen, P4 holds, the event log stays
append-only. Trusted confidence *now* is derived; staleness
accumulates additively *within* a derivation and takes the freshest
derivation *across* alternatives — both operations of the §5 tropical
$(\min, +)$ semiring:

```prolog
trustedConfidence(B, Conf, T) :-
    binding(B, Conf0, AssertedAt),
    volatility(relationOf(B), V),
    Conf is decay(Conf0, T - AssertedAt, V).

% staleness sums along one derivation (the tropical +) ...
derivStaleness(B, D, Sd) :-
    Sd is sum { Si : usesInput(B, D, I), stepStaleness(B, I, Si) }.
% ... and the fact takes its cheapest (freshest) derivation (the tropical min)
staleness(B, S) :- S is min { Sd : derivStaleness(B, D, Sd) }.
```

Age is an additive penalty, so decay stays inside the §5 tropical
$(\min,+)$ — the *same* semiring, not a parallel mechanism. Staleness
sums along one derivation (the `+`); the fact takes its freshest
available derivation across alternatives (the `min`) —
cheapest-proof semantics, identical to MAP. The earlier flat `min`
over the whole provenance closure was wrong: it conflated independent
proof paths, decaying a fact to its stalest ancestor even when a
fresher derivation exists. Grouping by derivation fixes it without
leaving the semiring (P5; well-founded over the acyclic closure).

The provenance schema obligation: lineage facts must carry
`usesInput(B, D, I)` — derivation identity `D` distinguishes "input
to proof D₁" from "input to proof D₂" — not just a flat
`derivedFrom(B, I)`. This is tracked as a deferred OVM-spec rule
correction (`issues.md` ISS-123).

**What it enables.** *Perspectival freshness* — a binding fresh enough
for exploratory marketing is stale for BCBS 239; the adequacy
*threshold* is σ-scoped, like interpretation and identity, so decay
folds into the perspective framework rather than bolting on.
*Event-triggered invalidation* — a schema migration invalidates
dependents at once; continuous hazard is the fallback only for what
no event can catch. *Value-of-information triage* — re-verify when
$\hat{P}(\text{stale}) \times \text{cost-of-wrong} \times
\text{usage}$ exceeds re-check cost, where $\hat{P}(\text{stale})$ is
*calibrated* — a learned monotone map from the $(\min,+)$ staleness
penalty to empirical staleness, fit on random-audit labels — not read
off the unnormalized penalty directly, which carries no partition
function.

**The observational floor.** Decay cannot be measured, only inferred
from the *absence of refutation* — silent incompleteness with a clock
on it. The rarely-used binding drifts and its rate is never learned;
only deliberate random audit closes the loop, and it costs. The
residue is irreducible; naming it is the honest posture.

### Contested bindings

When two constraints with similar strength conflict, the binding is
**contested**. This is the constraint-layer analogue of perspective
disagreement (P3): the system surfaces the conflict with attribution
rather than picking a winner silently.

Concretely, the contested set is the **maximal antichain** under the
strength preorder (hard ≻ soft, then penalty): the bindings dominated
by none. The engine returns that set — never halting, never branching
nondeterministically. A singleton antichain is *resolved*; cardinality
> 1 is *contested*, returned with the priorities that failed to
separate the survivors (that is the attribution — computed, not
annotated).

When a caller instead requires one deterministic answer, the
formal-semantics A.5 tie-breaker applies (provenance authority ↓,
confidence ↓, timestamp ↑, URI ↑). The two are explicit policies —
*expose* the antichain (default, audit-preserving) versus *collapse*
it to a winner — selected by caller intent, not left implicit (§11).

---

## 11. The Abstract Answer Graph (AAG)

A question against the meaning stack is progressive refinement, not a
lookup. The AAG is filled in through successive layer transformations;
each stage **accumulates** rather than **replaces**.

| AAG level | Architecture layer | Operation |
|---|---|---|
| 0 — Intent | L1 (`σ.intent`) | Raw user question |
| 1 — Conceptual | L2 (Concepts) | Lexical concept anchoring |
| 2 — Ontological | L3 (Ontological) | Formal expansion, relationships |
| 3 — Logical | L4 (Logical) | Join patterns, aggregations |
| 4 — Physical | L5 (Physical) | Concrete tables, columns, filters |

SQL generation is a mechanical projection of Level 4.

The AAG produces one of **four first-class outputs** per situation
(single-status form: worst-per-need dominates):

- **RESOLVED** — every required concept is covered by exactly one
  surviving binding. The answer is the binding set.
- **CONTESTED** — at least one required concept has surviving
  bindings forming an antichain of cardinality > 1 (§10). The AAG
  returns the non-dominated set with the separating priorities
  that tied. Resolution policy is caller-set — *expose* (default,
  audit-preserving) or *collapse* via the formal-semantics A.5
  tie-breaker when a single binding is required.
- **BLOCKED** — at least one required concept has no covering
  binding AND `complete(candidate(σ, c), σ)` is asserted in scope.
  The candidate set is known complete; nothing satisfies; true
  dead-end. The AAG reports a structured gap — which candidates
  existed, which constraints fired, why no resolution was possible.
- **OPEN** — at least one required concept has no covering binding
  AND `complete(...)` is unasserted in scope. The honest third
  negative outcome the closed-world reading would hide: a missing
  binding whose completeness is unasserted is *unknown*, not
  *blocked*. Authoring more bindings — or asserting `complete(...)`
  for the relation — may close the gap.

The four states form a strict hierarchy at the situation level:
*open > blocked > contested > resolved* (the worst per-need outcome
dominates). **OPEN outranks BLOCKED** because OPEN admits silent
incompleteness — the candidate set is not asserted complete, so the
system cannot rule out a missing binding it should have known
about; BLOCKED is the more honest negative outcome (completeness
asserted, dead-end visible). The whole project exists to refuse
silent incompleteness, so the state that exposes that failure mode
most directly ranks highest. The wider AAG status algebra (PARTIAL /
STALE / UNAUTHORIZED / etc., forward-design backlog) builds on this
foundational four.

**The closed-schema / open-facts seam.** The model is closed over
the schema (a property the M2 metamodel does not declare does not
exist) and open over the facts (the absence of a binding means
unknown, not false). `complete(rel, σ)` is the single point at
which they meet — the assertion that collapses the open-world gap
to a known-absence for one scoped relation. The OPEN/BLOCKED split
above is the surface form of this seam: present `complete(...)` →
BLOCKED, absent → OPEN. See [`formal-model.md`](formal-model.md) §6
for the one-sentence statement.

The operational rules computing this status live in
[`../ovm/situations.dl`](../ovm/situations.dl) (DEC-098); companion
prose in [`../ovm/situations.md`](../ovm/situations.md).

---

## 12. The OVM reasoning substrate

OVM (Ontology Virtual Machine) is a **specification**, not a product.
It defines what LinkML and OWL constructs *mean* as executable
Datalog, and how the two languages connect via bridge predicates. Any
system that implements these rules correctly is a valid OVM runtime.

> A proposal to widen this scope — OVM as the IR shared by every
> frontend, with a small core and an open module system — is in
> [`tms-ovm.md`](tms-ovm.md). Nothing in it supersedes this section.

### Entailment in TMS2: explicit rule evaluation, not implicit DL closure

**Canonical position.** No OWL DL reasoner runs anywhere in the system,
and there is no implicit description-logic entailment, no open-world
inference, no chase-to-fixpoint over OWL axioms. OWL and LinkML
constructs in source files acquire their operational meaning by
compiling into **explicit Datalog rules** (or hand-SQL) that execute
over the tuple substrate. The rule program *is* the semantics — that
is what OVM names.

Where shorthand elsewhere in the docs says **"no entailment ever,"** it
means *no implicit DL closure, no open-world inference*. It does
**not** mean *no rules*: rule evaluation is the operational core, just
under explicit Datalog / SQL semantics rather than DL semantics. The
distinction matters because the two formalisms make incompatible
commitments — DL is open-world and undecidable in the general case;
the TMS2 fragment is closed-world (scoped per §10), stratified, PTIME,
and decidable. "Entailment" in TMS2 always means the second.

### The problem OVM solves

The ontologist thinks in classes, properties, axioms (OWL,
open-world). The data modeler thinks in tables, columns, constraints
(SQL, closed-world). LinkML sits between them — `class_uri` for the
ontologist, `required` for the modeler — but the generated artefacts
are disconnected parallel exports. **OVM unifies them.** Both sets of
conventions are expressed as Datalog rules in the same program; the
bridge predicates (`class_uri` / `slot_uri`) connect them.

### Three zones

- **Zone 1 — Equivalent subset (LinkML-Core ∩ OWL-RL).** Constructs
  where both languages express the same semantics and round-trip is
  lossless. Bridge predicates are load-bearing.
- **Zone 2 — LinkML-only.** `slot_usage` overrides, `designates_type`,
  `inlined` — data-modeling concerns OWL doesn't address.
- **Zone 3 — OWL-only.** Existential restrictions, property chains,
  GCIs — ontological reasoning LinkML doesn't need.

### Design commitments

- **Scoped closure, not blanket CWA.** Schema reasoning is fully
  closed — OVM knows every class and slot, so a missing required
  field is an error. Fact reasoning is not: the interpretation
  function is partial (§5), so absence of a binding is a gap, not a
  falsehood. Negation-as-failure and aggregation are sound only over
  a relation-and-scope explicitly asserted complete (§10).
- **LinkML is the foundation, not OWL.** YAML/CSV is the source of
  truth; OWL/SHACL are projections.
- **OWL RL is the ceiling, not the target.** ~60% of OWL RL
  expressiveness suffices. Complexity: AC⁰ for pure inheritance,
  PTIME for full language with stratified negation.

### Entailment-rule scope (~18 rules)

| Rule group | Count | What it does |
|---|---|---|
| Subsumption | 4 | `is_a` + `mixins` → transitive, reflexive closure |
| Effective slots | 4 | Slot inheritance with `slot_usage` override |
| Range resolution | 2 | Effective range with override precedence |
| Required propagation | 2 | Required flag inheritance with override |
| Abstract enforcement | 3 | Prevent direct instantiation |
| Enum validation | 1 | Value must be in permissible values |
| Type discrimination | 2 | `designates_type` discriminator |

The executable rules live in [`../ovm/`](../ovm/) (DEC-098):
[`linkml-entailment.dl`](../ovm/linkml-entailment.dl) for schema
entailment; [`situations.dl`](../ovm/situations.dl) for the
situations program (concept kind, antichain, AAG status). Per
DEC-098, Datalog is the normative source; SQL implementations
(Module A hand-SQL; Module B Logica → SQL; Module C native Datalog)
trace from it. Two known simplifications in the LinkML-entailment
program are tracked under ISS-115 (slot_usage override precedence;
multi-type discrimination), plus the `usesInput(B, D, I)`
provenance obligation under ISS-123 (surfaced by §10's freshness
derivation).

### Substrate and engines

Storage is passive; the engine is decoupled. The store holds tuple
relations and answers retrieval; entailment, ranking, and similarity
are computed by engines invoked over an adapter. Which store backs
it is operational, not architectural — any backing works so long as
an adapter exposes the facts. The *store* is interchangeable; the
engines below are decoupled from it and chosen by the expressiveness
a query needs:

1. **SQL over tuples (Postgres / DuckDB; default per DEC-091).**
   Recursive CTEs for transitive closure; stratum-by-stratum
   materialization for stratified negation.
2. **Datalog engine (Logica → SQL where compilation buys clarity).**
3. **External Datalog runtime** — kept available by DEC-090's
   pluggability, not currently used.
4. **Probabilistic complement.** Factor graph over `MeaningEdge`
   tuples for soft inference alongside Datalog hard entailment.

---

## 13. Identity

Entity identity is a prerequisite for semantics but is parameterized
by agent and context — *perspectival isomorphism*, not global
equality:

```
identifies(agent, entity_a, entity_b, context) → binding
```

Two representations identify the same entity when they participate in
**compatible roles** within a relational structure — homomorphism,
not `owl:sameAs`. Real-world identity is a *resolved* fact carried as
data (`assertedSameEntity` rows with provenance, confidence, source).
Scoped equivalence (`equiv(A, B, σ)`) is defeasible — a contested
resolution in scope σ surfaces, like any other contestation.

Identity decisions are first-class facts; they obey the same
provenance, scope, and decay discipline as any other binding. The full
formalism — role-based equivalence, the four levels of identity
(syntactic / record / real-world / canonical), and provenance-bearing
identity facts that prevent `owl:sameAs` semantic meltdown — lives in
the formal-semantics companion (Appendix B).

---

## 14. Key design properties (summary)

The load-bearing properties, each established where noted:

| Property | Where |
|---|---|
| Not a strict stack — partial order; the graph is the territory | §4 |
| Lateral connections — horizontal edges, not only vertical | §4, §7 |
| One graph, multiple provenances — split by metadata, not subsystem | §7 |
| Two orthogonal axes on edges — provenance and causal type | §7 |
| Perspectives are data *and* model parameters | §5, §6 |
| Cross-cutting concerns are hierarchies, not a layer | §8 |
| `interprets` is the binding contract; `relevance` is the ranking function | §5 |
| Constraints are data in the graph, not code in an engine | §10 |
| Completeness and freshness are scoped facts, not engine settings | §10 |
| Contestation surfaces, never resolves silently — *expose* by default, *collapse* on caller request | §10, §11 |
| Identity is perspectival isomorphism, not `owl:sameAs` | §13 |
| The model is the store — the describing graph is the queryable store | §7, §9, §12 |

---

## See also

- [`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md) —
  product / board-facing vision: Semantipolis, Bazaar, and TMS's
  place in that world.
- [`motivation.md`](motivation.md) — why the meaning gap and the six
  traditions force this model shape.
- [`formal-model.md`](formal-model.md) — semantic spine: invariants,
  primitive function, semiring readings, AAG outcomes, and the
  closed-schema / open-facts seam.
- [`technical-architecture.md`](technical-architecture.md) — how this
  model is currently implemented (substrate, reasoning, function
  delivery, pluggability); it is the replaceable implementation
  posture, not the model contract.
- [`../decisions.md`](../decisions.md) — DEC-068 (factor graph),
  DEC-089 (layered relationships), DEC-090 (three-axis decoupling),
  DEC-091 (tuples substrate), DEC-092 (logical-architecture
  corrections), and the carryforward set.

---

## Changelog

| Date | Change |
|------|--------|
| 2026-04-25 | Initial consolidation of the long-form (TMS-1): white paper + conceptual architecture de-duplicated; OVM folded as the substrate section; Appendices A–E added. |
| 2026-06-07 | Scoped closure refined to per-relation `complete(relation, σ)`; rule kinds made executable as distinct heads; tropical (min,+) integer-penalty engine reconciled with the factor product; identity levels and provenance-bearing identity facts added (`assertedSameEntity` → scoped `equiv`, not `owl:sameAs`); decay added as scoped penalty on the time axis. |
| 2026-06-07 | Correctness pass: P4 renamed *Monotonicity* → *Non-destructive evolution*; universal agent `⊤` replaces `agent = NULL`; physical layer reframed from "ground truth" to observational substrate; mechanism edges aligned with §7 (bar associative misuse; counterfactual reasoning needs explicit causal model). |
| 2026-06-08 | Editorial pass: factor product variable shadowing fixed (lowercase instances $a,c,x,i$; seed $s_{\text{seed}}$ disambiguated from asset domain $S$); universal agent `⊤` defined as maximal element of the agent partial order; deterministic A.5 tie-breaker added. |
| 2026-06-09 | Split categorical `epistemic_status ∈ {asserted, inferred, contested}` from numeric `confidence` in the binding metadata (§5). Disambiguates the categorical lifecycle from the time-varying belief strength. |
| 2026-06-14 | Correctness + structural pass per external review. **Scope unification:** collapsed agent / context split, metadata `scope`, and rule-`σ` into one structured scope record `σ = ⟨agent, context, intent, validity⟩` carried as a single parameter (§5, §10). Signature is now `interprets(asset, concept, σ) → binding`. Reclassified Intent off the layer stack — `σ.intent`, scope not addressable state (§4, AAG L0). **Function split:** `relevance(c | σ, seed)` separated from `interprets`; the factor product is `relevance`, not `interprets` (§5). **Freshness fix in-semiring:** flat `min` over the provenance closure replaced with additive staleness within a derivation and `min` across derivations — cheapest-proof, identical to MAP, in the §5 tropical $(\min,+)$ (§10). Requires `usesInput(B, D, I)` provenance — tracked as deferred OVM-spec correction. **VoI calibration:** `P(stale)` is a calibrated monotone map from the $(\min,+)$ penalty to empirical staleness (§10). **Contested = maximal antichain** under the strength preorder, returned with separating priorities as computed attribution; **CONTESTED** promoted to first-class AAG output beside **BLOCKED** (§10, §11). A.5 tie-breaker reconciled with §10 via *expose* / *collapse* policies. |
| 2026-06-15 | Architecture-only condensation. Old long-form `papers/tms-logical-architecture.md` superseded and removed; explainer prose (Monday-morning vignette, six-traditions derivation, routes / risk register) parked in `drafts/tms-explainer-source.md`; formal-semantics appendices (A–E) parked in `drafts/tms-formal-semantics-source.md`. Both deferred to later authoring. See DEC-092. |
| 2026-06-18 | DEC-096 / DEC-097 / DEC-098 follow-through. (1) §4 external-ontology posture cross-references DEC-096 (TMS is its own upper). (2) §6 separates Perspective (intensional) from Situation (extensional, reified σ-state) per DEC-097; downward-inheritance default under ⊑_A noted. (3) §9 ping-pong gains a fourth feedback loop: Query-pattern → graph evolution (continuous, post-navigation; ISS-125 owns harvest design). (4) §11 AAG outputs extended to four first-class states: RESOLVED, CONTESTED, BLOCKED, **OPEN** (the honest OWA gap). (5) §12 cross-refs `../ovm/` for executable rules per DEC-098; the formal-semantics-source Appendix C content has moved there. |
| 2026-06-27 | §5 gains a "One proof structure, multiple semiring readings" subsection naming the unification framing: `relevance` (§5 tropical MAP), the probability-domain shadow (§5), staleness aggregation (§10), and the contested antichain (§10/§11) are four readings of the *same* provenance-annotated proof structure under different semirings (Green, Karvounarakis & Tannen 2007). Discipline: identify which semiring a new soft-layer computation is, rather than re-deriving a parallel mechanism. Framing only — no new runtime component. Appendix E gains the Green et al. citation. |
| 2026-06-29 | Surgical fixes from the post-bigbank review. **§11 AAG ordering revised** from `blocked > open > contested > resolved` to **`open > blocked > contested > resolved`**: OPEN admits silent incompleteness (candidate set not asserted complete); BLOCKED at least makes the dead-end honest by asserting completeness. Since refusing silent incompleteness is the project's deepest commitment, the state where that failure mode is in scope outranks the state where the system has done its bookkeeping. Synced in `../ovm/situations.dl`. **§6 ⊑_A inheritance clarified**: agent specificity is a strict tie-break in the strength preorder (DEC-122) — narrower agent dominates on equal penalty only, never overriding by specificity alone. Closes the "legitimate-override-looks-contested" gap. **§11 gains the closed-schema / open-facts seam statement** with cross-ref to `formal-model.md` §6; `complete(rel, σ)` named explicitly as the single point of meeting. **§7 DEC-105 / DEC-106 narrative trimmed** to a 1-paragraph pointer; full query-generation discipline moved to `technical-architecture.md` §3 (each artefact carries the part of the story that belongs to its layer). |
| 2026-06-30 | §5 adopts the provenance-algebra contract behind future semiring readings: a seven-part shape $(T, \bar{0}, \bar{1}, \oplus, \otimes, \ominus, \doteq)$ with explicit obligations for semiring laws, recursive saturation, and retraction mode. Scallop remains only a comparative reference for pluggable provenance interfaces; no engine dependency or substrate change is implied. Intro / see-also pointers aligned to the five-document reasoning ladder and stale draft links removed. |
