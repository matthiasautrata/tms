---
title: "The Meaning Stack"
subtitle: "Semantipolis and Bazaar"
author: Data Publishing Team
date: 2026-05-21
version: 0.7
bibliography: shared/references.bib
csl: shared/chicago-author-date.csl
reference-section-title: References
---

> **TMS2 status (2026-06-30): vision paper; first rung in the core
> doc ladder.** This paper names the product world — Semantipolis,
> Bazaar, and the role TMS plays inside them. The increasingly
> technical line now runs: this paper → [`motivation.md`](motivation.md)
> → [`logical-architecture.md`](logical-architecture.md) →
> [`formal-model.md`](formal-model.md) →
> [`technical-architecture.md`](technical-architecture.md). Where
> older paper prose names operational machinery from TMS-1, treat it
> as vision-level illustration; the current TMS2 implementation posture
> lives in the architecture docs.

**v0.7 — Working Document**

*Paper I of three. This paper sketches the broader vision: the governed
semantic city (Semantipolis) and the data marketplace (Bazaar) within which
The Meaning Stack operates. The companion papers, *The Meaning Stack:
Motivation and Approach* (Paper II) and *The Meaning Stack: An Architecture
for the Meaning Graph* (Paper III), make the case for and specify the
semantic infrastructure that powers Bazaar's Semantics plane.*

*In TMS2, those companion-paper roles are carried by the live docs:
Paper II's argument is now [`motivation.md`](motivation.md);
Paper III's architecture is split across
[`logical-architecture.md`](logical-architecture.md),
[`formal-model.md`](formal-model.md), and
[`technical-architecture.md`](technical-architecture.md).*

---

## Abstract

Enterprise data estates suffer from semantic entropy: the same business
concept is described differently across systems, interfaces are point-to-
point and undocumented, governance lives in PDFs disconnected from
execution, and AI agents consume ambiguous data that amplifies risk. This is
not a lack of data — it is a lack of *shared meaning* and *enforceable
rules*.

This paper presents two complementary architectural ideas. **Semantipolis**
is the federated semantic city — a governance model in which domains evolve
independently but share standards, vocabularies, and contracts at their
boundaries. **Bazaar** is the marketplace surface within Semantipolis where
producers describe and publish data products, and consumers discover,
evaluate, and obtain governed access. Bazaar does not move data; it moves
*understanding*. Both rest on The Meaning Stack (TMS), the semantic
infrastructure specified in Papers II and III. The vision is concrete enough
to plan against and federated enough that no single team owns it.

---

## 1. The Problem: Semantic Entropy

Data estates grow organically. Multiple systems describe the same concept
differently — *client*, *customer*, *counterparty*. Interfaces are
point-to-point, brittle, undocumented. Governance lives in PDFs,
disconnected from execution. AI models consume ambiguous data, amplifying
the risk that downstream decisions rest on inputs whose meaning was never
checked. Industry surveys consistently find that data professionals spend
most of their time bridging this gap rather than analysing what is on the
other side [@crowdflower2016; @figureeight2019]; nearly half of all digital
workers report difficulty finding the information they need to do their
jobs [@gartner2023]. Paper II tells this story from the analyst's
perspective in detail.

This is not a lack of data. It is a lack of **shared meaning** and
**enforceable rules**. Both have to be built, governed, and used as
infrastructure — not as a one-off project.

---

## 2. The Three-Level Hierarchy

```text
Semantipolis  →  the governed data city (governance, federation, standards)
  Bazaar      →  the marketplace (find, understand, use, publish)
    TMS       →  the semantic infrastructure (layers, graph, interprets)
      OVM     →  the reasoning substrate (Datalog entailment)
```

**Semantipolis** is the overall shape — a federated semantic city where
neighborhoods (domains) evolve independently but everyone agrees on street
names, property deeds, zoning laws, and building codes.

**Bazaar** is the product surface within Semantipolis — a governed data
marketplace where producers describe and publish data products, and
consumers discover, evaluate, and obtain governed access to them.

**TMS** is the semantic architecture that powers Bazaar's Semantics plane —
the meaning graph, concept hierarchies, interpretation function, and
construction pipeline. TMS is not user-visible; it is infrastructure. Papers
II and III specify what TMS is, why it must satisfy six load-bearing
properties, and how the meaning graph is built and reasoned over.

**OVM** is the operational-semantics layer — explicit Datalog / Logica
rules over the tuple substrate. See
[`logical-architecture.md`](logical-architecture.md) §12,
[`formal-model.md`](formal-model.md), and [`../ovm/`](../ovm/)
for the current TMS2 rule home.

---

## 3. Semantipolis: The Governed Data City

### 3.1 The city metaphor

A real city works because neighborhoods evolve independently, but everyone
agrees on shared infrastructure. Semantipolis applies the same principle to
data.

**Zone A: City Hall — The Control Plane.** Semantic and legal truth: the
Global Glossary/Ontology Hub (Semantics plane) and the Contract Ledger
(Governance plane). City Hall stores meaning, rules, and commitments — not
operational data.

**Zone B: Industrial Districts — Data Domains.** The producing systems:
platforms, warehouses, APIs, lakehouses. Each district retains local
ownership and technology choice, publishes Data Products (not raw tables),
and provides semantic adapters mapping local schemas to the global
glossary.

**Zone C: Public Square — Consumption Layer.** Where value is realized: BI
tools, analysts, AI agents. Consumers discover data via the Global
Registry, present credentials to the Contract Ledger, and interact through
stable semantic interfaces.

### 3.2 The building codes

Three non-negotiable invariants enforced at system boundaries:

1. **Semantic Bijectivity.** Every Data Product provides a bidirectional
   mapping to the global semantic model. A local change that violates
   global meaning is rejected before publication.

2. **Contractual State Integrity.** Contracts are stateful, executable
   artifacts. Every contract exists in exactly one state (Draft, Active,
   Suspended, Terminated). No access outside the Active state.

3. **Idempotent Flux.** All data exchanges are deterministic and replayable.

Paper III §3 specifies the architectural commitments inside TMS that make
these invariants achievable — frame and body in one graph, the 4×4 grid of
abstraction levels and concerns, perspectives as parameterization, the
phase boundary between construction and navigation. Semantipolis sits over
TMS; the architecture in Paper III is what makes the city's building codes
machine-enforceable rather than aspirational.

### 3.3 Governance as data

Governance is not a separate system — it is concept hierarchies in the
meaning graph, applied as overlays on any traversal. Policies (ODRL
[@w3c2018odrl]), contracts (DCON), quality metrics (DQV), and lineage
(PROV-O [@w3c2013provo]) are all machine-readable, queryable graph nodes.
This is what allows compliance and audit to be queries rather than
documentation projects, satisfying the audit-as-byproduct property
discussed in Paper II §6.

### 3.4 Federation topology

Domains are autonomous. They extend the graph independently. Cross-domain
interoperability comes from the *thin global sketch* — shared type concepts
at boundaries — not from centralized coordination. Paper III §5.5 makes the
cost model explicit: human authoring is bounded to per-domain conceptual
estate plus the small shared sketch, while everything that scales with the
data estate runs automatically. Federation is operational because the work
each domain owns is local and bounded.

New teams and domains create their own onboarding pipeline projects (see
[`process/synthesis-process-v2.md`](process/synthesis-process-v2.md) §1 federation
contract). A business domain and a control-function domain can start from
different source artefacts while still sharing most of the pipeline.

---

## 4. Bazaar: The Data Marketplace

### 4.1 Mission

A secure, governed data marketplace that makes it easy to find, understand,
use, and publish data.

Bazaar does not move data. It moves *understanding*. Producers register
offerings. Consumers discover them, evaluate fitness, negotiate access, and
consume through existing infrastructure. Bazaar's job ends at informed,
governed commitment.

### 4.2 The four semantic planes

| Plane | Question | Standards | Function |
|-------|----------|-----------|----------|
| **Inventory** | What exists? | DCAT [@w3c2024dcat], DPROD | Catalog of datasets, distributions, services |
| **Semantics** | What does it mean? | SKOS [@w3c2009skos], LinkML [@moxon2023] | Business concepts, taxonomies, logical models |
| **Evidence** | Is it trustworthy? | PROV-O [@w3c2013provo], DQV | Quality metrics, lineage, provenance |
| **Governance** | Can I use it? | ODRL [@w3c2018odrl], DCON | Policies, contracts, subscriptions |

The four planes correspond directly to the four cross-cutting concerns in
the 4×4 grid Paper II §3 introduces (inventory, semantics, evidence,
governance). Paper III §3.2 commits TMS to populating all sixteen cells of
that grid in one graph rather than as parallel subsystems.

### 4.3 The triangle

```text
           Data Products
          (DPROD / DCAT)
              /    \
             /      \
            /        \
    Data Contracts    Usage Policies
       (DCON)           (ODRL)
```

A **Data Product** is what gets listed. A **Data Contract** is what gets
signed between producer and consumer. A **Usage Policy** is what gets
enforced at access time.

### 4.4 The capability map

| Verb | Capability | Primary Standards |
|------|-----------|-------------------|
| **Find** | Discovery, catalog, search | DCAT, DPROD, SKOS |
| **Understand** | Semantics, lineage, quality | SKOS, PROV, DQV, LinkML |
| **Use** | Access, policy evaluation, contracts | ODRL, DCON |
| **Publish** | Registration, description, lifecycle | DCAT, DPROD, DQV |

### 4.5 Standards over invention

| Concern | Proprietary path | W3C / community standard |
|---------|-------------|---------------|
| Data catalog | Invent your own | DCAT |
| Policy expression | Invent your own | ODRL |
| Provenance | Invent your own | PROV |
| Validation | Custom constraints | SHACL [@w3c2017shacl] |
| Vocabulary | Flat labels | SKOS |
| Schema modeling | Custom formats | LinkML |
| Federation | Custom per source | Standard protocols |

Standards reduce integration cost, enable regulatory interoperability, and
prevent vendor lock-in. Paper II §5 frames the same point from the
philosophical side: existing standards individually do not solve the
meaning gap, but the gap closes when they compose under TMS as a unifying
substrate. Bazaar is what consumers see; the composition under it is what
makes the consumption coherent.

---

## 5. The Standards Arrangement

```text
┌──────────────────────────────────────────────────────┐
│                  BAZAAR MARKETPLACE                    │
│                                                        │
│  ┌────────────┐   ┌────────────┐   ┌────────────┐    │
│  │ INVENTORY  │   │ SEMANTICS  │   │ GOVERNANCE │    │
│  │ DCAT       │   │ SKOS       │   │ ODRL       │    │
│  │ DPROD      │◄─►│ LinkML     │◄─►│ DCON       │    │
│  └─────┬──────┘   └────────────┘   └─────┬──────┘    │
│        │         ┌────────────┐           │           │
│        └────────►│ EVIDENCE   │◄──────────┘           │
│                  │ PROV · DQV │                        │
│                  └────────────┘                        │
│                                                        │
│  Cross-cutting: IDs · Versions · History · Audit       │
└────────────────────────────────────────────────────────┘
```

---

## 6. The User Journey

1. **Ask.** *"Do we have customer addresses in EU jurisdictions?"*
2. **Discover.** System resolves terms to concept URIs, searches catalog.
3. **Investigate.** User examines schema, quality profile, lineage, samples.
4. **Evaluate.** System evaluates policies, shows compatible contract offers.
5. **Obtain Permission.** User subscribes; contract created and approved.
6. **Use.** Access via lakehouse interface under contractual terms.

Paper II's analyst vignette (the Monday-morning lending question) walks
the same journey at a different scale — a complex multi-domain question
rather than a single-table lookup. The journey is the same; what changes
is the cognitive load on the consumer.

---

## 7. Three Operating Scenarios

**Producer publishes a Data Product.** Describe data using DPROD/DCAT
(Inventory), map to shared vocabulary (Semantics), attach quality metrics
(Evidence), define access policies and contract offers (Governance), list
in the marketplace catalog.

**Consumer discovers and evaluates.** Search by concept or natural
language (Semantics + Inventory), review quality profiles and lineage
(Evidence), inspect schema and sample data, review policies and contract
offers (Governance).

**AI agent navigates the marketplace.** Receive natural-language question,
resolve terms to concepts via TMS (Paper III §4 specifies the inference),
discover relevant data products, evaluate policies for accessibility,
prepare the approved access path with a provenance trail.

---

## 8. What Bazaar Needs from TMS

Bazaar is the surface; TMS is the substrate. The dependencies are direct:

| Bazaar capability | TMS component |
|-------------------|---------------|
| Concept-based search | SKOS vocabularies + embedding-derived similarity (Paper III §3.1, §4.2) |
| Column-level mappings | Typed `MeaningEdge`s with `maps_to`, `realizes`, `grounded_in` provenance |
| Perspective-aware interpretation | The four-parameter `interprets` function (Paper III §2) |
| Natural-language → data product discovery | Factor-graph inference over the meaning graph (Paper III §4) |
| Schema validation | LinkML schemas compiled to JSON Schema, SHACL, OWL |
| Provenance | Provenance attribute on every edge and binding (Paper III §3.1) |

The dependencies cut the other way too: every TMS feature has a Bazaar
consumer that justifies it. This is what keeps TMS from drifting into
ontology-for-its-own-sake.

---

## 9. What Bazaar Implies Beyond TMS

Bazaar imposes capability requirements on each of its four planes:

- **Inventory** — a queryable registry of data products described in
  DCAT/DPROD, with distributions and lifecycle state.
- **Semantics** — concept governance over SKOS vocabularies, plus a
  federation protocol that lets domain glossaries compose at the thin
  global sketch.
- **Evidence** — quality measurements (DQV) and lineage records (PROV-O)
  attached to every published artifact, with bounded staleness.
- **Governance** — machine-evaluable policies (ODRL) and stateful
  contracts (DCON), with the contract state machine as a first-class
  artifact.

Plus one cross-cutting capability: a discovery surface where producers and
consumers find each other through the meaning graph, with semantic search
over the four planes simultaneously.

These are capability requirements, not a service inventory. How any
particular organization decomposes them into deployable components depends
on existing infrastructure, scale, and which entry route (Paper II §8) it
takes.

---

## 10. Regulatory Context

For regulated institutions — particularly globally significant banks
subject to BCBS 239 [@bcbs2013] and, in the euro area, the ECB's RDARR
Guide [@ecb2024] — attribute-level lineage is a supervisory expectation,
not a design choice. Specific requirements vary by jurisdiction, but the
direction is consistent:

| Requirement | Source | What it demands |
|-------------|--------|-----------------|
| Machine-readable lineage at attribute level | BCBS 239, ECB RDARR | Complete trace from business term to physical column |
| Common taxonomy | BCBS 239 | Shared vocabulary across reporting |
| Auditable data quality | ECB RDARR | Quality metrics queryable by supervisors |

A semantic infrastructure built on LinkML, SKOS, PROV-O, and ODRL produces
artifacts regulators can query directly. Wikis, glossaries, and tribal
knowledge cannot satisfy these requirements — and the cost of producing
parallel compliance artifacts is paid every time a regulation changes.
Same investment, dramatically different return when the artifacts serve
discovery, governance, and audit simultaneously.

### The AI grounding problem

Without semantic context, AI assistants encountering a field labeled only
"address line 1" cannot know whether it means postal address,
correspondence address, residence address, or something else. The semantic
infrastructure provides the grounding:

- SKOS vocabularies that expand *FTE* → *employee* → *worker*
- Schema mappings linking physical columns to business concepts
- Type hierarchies enabling inference

Paper II §1 makes the case for this grounding from the analyst's
perspective; Paper III §4 specifies the inference engine that produces it.
Without grounding, AI amplifies the very problem the meaning stack solves:
plausible-sounding answers that are silently incomplete or wrong.

---

## 11. Cross-Cutting Principles

Five principles hold across all four planes. Without them, the parts do
not compose.

**Identifiers.** All entities are identified by URIs. Physical identifiers
(table names, API endpoints) are values on `dcat:Distribution`, not entity
URIs. URIs are the canonical identity; surrogate keys are not used at the
boundary.

**Versioning.** Entities are versioned. Version is a property, not part of
the URI. The latest version is the default; prior versions are accessible
but not navigated to by default. Schema versions follow semver; breaking
changes require migration scripts.

**History.** All mutable records carry assertion-time and validity-time
fields (bitemporal). `supersedes` references enable chain-of-custody
traversal. PROV-O covers activity-level history.

**Extension.** Extending the model never requires modifying existing
schema files. New concerns get new schema files that import from the
common upper model. SKOS concept schemes are open, supporting the
monotonicity invariant Paper II §6 names as P4.

**Provenance.** Every meaning edge carries a provenance attribute (Paper
III §3.1). Every interpretation binding carries provenance metadata. No
data enters the system without a provenance assertion.

---

## 12. Scope Decisions

Two scope decisions shape what Semantipolis and Bazaar are *not*:

**Bazaar facilitates discovery and governed commitment; it does not
deliver data.** The user journey ends at informed, contractually-bound
access. Data delivery remains with existing systems (lakehouse, API
gateway, data shares). This separation of concerns is what allows Bazaar
to be deployed over heterogeneous data infrastructure without forcing a
single delivery channel.

**Semantipolis is a federated architecture, not a single deployment.**
It works at single-organization scale and at multi-organization scale; it
does not require either. The federation invariant (P6 in Paper II §6) is
what makes both modes possible without re-architecting.

Other open questions — DPROD specification maturity, DCON adoption
strategy, multi-tenant deployment patterns — are operational rather than
architectural and live in working documents alongside the engineering
docs.

---

## 13. Closing

Semantipolis is a city; Bazaar is a marketplace; TMS is the semantic
infrastructure that makes both navigable. The three are conceptually
distinct — vision, surface, and substrate — but functionally inseparable.
A vision without a surface has no consumers. A surface without infrastructure
has no truth. Infrastructure without a vision has no purpose.

Paper II makes the case for the substrate from the analyst's perspective.
Paper III specifies the architecture that satisfies the case. This paper
sketches the city the substrate enables. Together, the three are how a
governed semantic estate becomes operational — federated where it must be,
standardized where it can be, and audit-ready by construction.

---

*Core TMS2 document ladder:*
*[motivation.md](motivation.md) — why the meaning gap requires this shape.*
*[logical-architecture.md](logical-architecture.md) — the model: layers, `interprets`, `relevance`, MeaningEdge, situations, AAG, OVM.*
*[formal-model.md](formal-model.md) — the semantic spine: invariants, primitive function, semiring readings, AAG outcomes.*
*[technical-architecture.md](technical-architecture.md) — the current implementation posture; intentionally replaceable beneath the model contract.*
*[process/synthesis-process-v2.md](process/synthesis-process-v2.md) — domain onboarding (federation contract + seven stages).*

---

## Appendix A. Worked Example: Customer Data Product

Abstract planes and standards need grounding. This appendix walks a small
regulated customer-data product through TMS and Bazaar end-to-end. The
point is not to prescribe an implementation — that is the engineering
documentation's job — but to show what each plane and each layer looks like
when populated with representative content.

### A.1 The source shape

The source estate contributes three representative record families:

| Source record family | Example content | Semantic role |
|----------------------|-----------------|---------------|
| Party profile | identifiers, names, contact addresses, segmentation attributes | Describes the party the product is about |
| Account position | account identifiers, party links, product type, currency, balance | Describes financial positions related to the party |
| Activity history | event identifiers, account links, dates, activity categories, amounts | Describes events that explain how positions changed |

This is intentionally illustrative. The product paper needs only enough
structure to show how Bazaar and TMS reason over the estate; implementation
details belong in engineering documentation.

### A.2 Through TMS — physical to concept

The source record families become nodes at the lowest layer of the meaning
graph. Fields group into logical entities such as party, financial account,
and activity event. Logical entities ground in ontological classes that can
align to external standards such as FIBO or schema.org. Concepts (SKOS) sit
above: *Party*, *FinancialAccount*, *FinancialActivity*, with narrower terms
for organization-specific product and activity categories.

The same source field can carry different perspectives. The interpretation
function (Paper III §2) records each without changing the source data:

| Perspective | Same source field read as | Why the distinction matters |
|-------------|---------------------------|-----------------------------|
| Compliance | Regulatory correspondence address | Notices and obligations depend on it |
| Relationship management | Primary mailing address | Customer communication depends on it |
| General catalog | Postal address | Discovery needs a perspective-neutral fallback |

Same field, three valid interpretations. The general binding is the
default; perspective-specific bindings are additive overlays preserving
monotonicity.

### A.3 In Bazaar — four planes

A producer publishes the data product:

- **Inventory.** A DCAT/DPROD record names the product *Customer Activity
  Product*, attached to the SKOS concepts *Customer*, *FinancialAccount*,
  *FinancialActivity*; distribution is via approved warehouse sharing and
  managed API channels.
- **Evidence.** Quality measurements record completeness (94%) and
  timeliness (T+1). PROV-O records that the product is generated nightly
  by an ETL activity from two upstream sources.
- **Governance.** An ODRL policy permits *read* by analysts and data
  scientists in EU jurisdictions; prohibits *distribute* outside the EU. A
  DCON contract offer carries SLAs (99.5% availability), retention (5
  years), and refresh schedule.

A consumer discovers, evaluates, and uses:

> *"Do we have customer transaction history for the last 12 months?"*

TMS resolves *customer* and *activity history* to concepts; the catalog
returns *Customer Activity Product*. The consumer reviews quality (94%) and
lineage. The policy engine evaluates the consumer's role and jurisdiction:
permitted. The consumer subscribes; the contract transitions to Active;
PROV records the subscription event. The consumer uses an approved delivery
channel under the contract's terms. Every step traces back to a node in the
meaning graph; every standard is exercised.

This is what *moving understanding rather than data* looks like in practice.

<!-- pandoc generates the References section automatically from references.bib -->
