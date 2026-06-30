# TMS — Motivation

*Why this project exists, why the architecture is shaped the way it is,
and why warehouse-native semantic layers do not address the problem
this project is about.*

This is the technical-but-high-level companion to the architecture
docs. It sets the problem, derives the model's shape from six
intellectual traditions, and explains the competitive landscape. It
does not redefine the architecture — for that, read
[`logical-architecture.md`](logical-architecture.md) (the model) and
[`technical-architecture.md`](technical-architecture.md) (the
implementation).

The board-facing vision lives in
[`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md).
The core document line is increasingly technical: vision paper → this
motivation → logical architecture → formal model → technical
architecture. The last document is an implementation posture, not the
model itself; more than one implementation can satisfy the logical and
formal contract.

---

## 1. The problem — the meaning gap

Enterprise data professionals spend more than half of their time not
on analysis but on finding, interpreting, and reconciling data. The
root cause is a **meaning gap**: a structured distance between human
intent and the data that could answer it. The gap has four levels —
intent, domain concepts, logical models, physical assets — and it
**moves**: questions evolve through contact with the data landscape,
and the most dangerous failures are silently incomplete results, not
visible errors.

### The analyst's Monday morning

An analyst at a retail bank is asked: *Which product combinations are
most profitable across our retail banking client base?*

She needs transaction data from three systems, pricing from a fourth,
and cost allocation figures she suspects exist but has never used. She
must understand how "profitability" is calculated — risk-adjusted or
gross? Per account, per client, or per household? Over what time
horizon?

The bank's data catalog helps her find tables. But it tells her what
columns *contain*, not what they *mean* in the context of her question.
She does not yet know that "product combinations" (what clients hold)
and "product bundles" (what the bank sells as packages) are different
things with different data sources. She does not yet know that "active
client" means one thing in the retail system and another in the wealth
system. She does not yet know that risk-adjusted profitability uses
allocation rules that were rebuilt on different assumptions last
quarter.

By the end of the week, her working question shares only 30% of its
concepts with the question she started with. The question evolved
through contact with the data landscape — not because she was
confused, but because the problem is genuinely complex.

### Silent incompleteness

The deepest risk is not failure. Failure is visible — a query returns
an error, a table is missing, a column does not exist. The deepest
risk is **success that is silently incomplete**: the query returns
plausible results, but it missed a product line that lives in a system
the analyst never found, or "active client" means something different
in the system she queried than in the one used by the team that asked
the question. The report goes out. The numbers are wrong. Nobody
knows.

This is the failure mode the system exists to refuse. Architecturally,
it surfaces in the AAG (Asset-Anchored Graph) outputs as the
distinction between BLOCKED (no answer, and we know the candidate set
is complete) and OPEN (no answer, and we do not know whether the
candidate set is complete). The closed-world systems that dominate
today have only BLOCKED — every gap is reported as if the system had
checked everywhere. That is the closed-world lie.

### The gap is structured — and it moves

The distance between intent and data passes through identifiable
levels, each requiring a different kind of reasoning:

- **Intent** — what the question is really asking. Often shifts on
  contact with the data.
- **Domain concepts** — the vocabulary the question lives in
  ("profitability," "active client," "household"). Multi-perspective:
  the same word names different things in different teams.
- **Logical models** — how those concepts are realized as entities,
  properties, relationships in a domain model. Structurally varied
  across systems.
- **Physical assets** — the actual tables, columns, files, APIs. The
  level where SQL runs.

No single tool spans all four. Catalogs cover physical, sometimes
logical. Glossaries cover concepts. Workflow tools manage intent.
Federation is ad hoc. The crossings between levels are where meaning
is lost.

If the gap were static, it would be a one-time mapping problem. But
questions **evolve** — the analyst discovers pricing varies by
geography, learns the distinction between combinations and bundles,
finds the cost allocation model was rebuilt. The question grows new
dimensions through exploration. This is not refinement (narrowing
within scope) but evolution (structural change).

A system that treats questions as fixed inputs cannot solve this. It
must support the *transition* — the analyst's question reorganizing as
she encounters the structure of the data landscape. That transition is
the artifact this project is about.

---

## 2. What TMS is (and what it is not)

TMS is a **meaning graph for an enterprise data landscape**. It
answers questions of the form:

- *What does this column mean?*
- *Where does this concept live in the data?*
- *How do two teams see the same field differently?*
- *What is the right table to query for this question?*

The architectural shape: five abstraction layers (intent → concept →
ontological model → logical model → physical), a graph of typed edges
that crosses them (the **MeaningEdge**), a primitive function
`interprets(asset, concept, σ) → binding` that records who interprets
what in which context, and an Asset-Anchored Graph that turns the
interpretation function into a query surface with four honest outcomes
(RESOLVED / CONTESTED / BLOCKED / OPEN).

The full structure — invariants, the `interprets` and `relevance`
functions, the layered relationships, the situation reification, the
OVM operational semantics — is the subject of
[`logical-architecture.md`](logical-architecture.md). This section
names what kind of thing TMS is, not how it works.

**What TMS is not:**

- *Not a metric catalog.* Metric layers (Cube, dbt SL, MetricFlow,
  Looker, AtScale) solve metric-lookup: a fixed mapping from metric
  name to SQL. TMS sits *beneath* that surface; see §4.
- *Not an LLM.* LLMs translate natural language to artefacts (SQL,
  code, prose) but have no grounded notion of what those artefacts
  mean in the user's context. TMS is the grounding LLMs need to stop
  hallucinating about data.
- *Not a replacement for the data warehouse.* TMS is read-only at
  purpose: it answers questions about meaning; it does not store the
  data being interpreted. Tables and columns live in Postgres,
  Snowflake, Iceberg, Trino — wherever they live today.
- *Not a system of record for ownership or lineage.* TMS records who
  asserts which binding under which scope, but does not arbitrate
  ownership disputes or rewrite source-system data. Provenance flows
  through; authority is a separate governance concern.

---

## 3. Six traditions, one function

The claims that meaning is relational, multi-level, contextual, and
perspectival are not architectural opinion — they are well-established
conclusions from six independent intellectual traditions. Each
contributes a parameter or constraint that the others do not. The
architecture is *this* shape and not arbitrarily different because any
weaker shape drops a parameter that one of these traditions has shown
is load-bearing.

| Tradition | Contribution | Architectural parameter |
|---|---|---|
| **Model-theoretic semantics** (Tarski, Montague) | Meaning requires an interpretation function $\mathcal{M} = (D, I)$; same symbols, different $I$ ⇒ different semantics | The function itself: `interprets` |
| **Semiotics** (Ogden & Richards) | No direct link between symbol and referent — the concept vertex is epistemically necessary | **concept** as a first-class node |
| **Structural linguistics** (Saussure, Frege) | Meaning arises from *difference* within a system; sense/reference distinction = multi-perspective requirement | The concept graph + per-σ bindings |
| **Pragmatic philosophy** (Wittgenstein) | Meaning is constituted by *use* in language games — situated activities with rules and purposes | **context** (`σ.context`) |
| **Conceptual space theory** (Gärdenfors) | Concepts are convex regions in quality-dimension spaces; proximity and betweenness are first-class | QualitySpace + similarity relations |
| **Information flow theory** (Barwise & Seligman) | Information flows through *channels* between agent-relative *classifications*; flow is constraint-preserving and partial | **agent** (`σ.agent`) + federation criterion |

**Model-theoretic semantics** supplies the function shape. Tarski and
Montague establish that meaning is not a property of symbols in
isolation; it is a function from symbol to denotation under an
interpretation. The same string `WORKER.STATUS` has different meanings
under different $I$. TMS makes $I$ explicit and addressable.

**Semiotics** justifies the *concept vertex*. Ogden and Richards's
triangle of meaning — symbol, concept, referent — is the simplest
structure that admits multiple valid interpretations of the same
symbol. Conflating symbol and referent (catalog-as-glossary) makes
multi-perspective semantics inexpressible. The concept node is not a
modeling convenience; it is epistemically necessary.

**Structural linguistics** supplies the relational backbone. Saussure
and Frege establish that meaning is differential — a concept gets its
meaning from how it differs from neighboring concepts in the same
system. The concept graph $(C, R_C)$ with labeled relations
(broader / narrower / partitive / associative / derivedFrom) is the
minimal structure carrying that difference. The sense/reference
distinction is the multi-perspective requirement: the same referent
(a column of numbers) has different senses (gross revenue, net
revenue, accrual revenue) under different perspectives.

**Pragmatic philosophy** supplies the context parameter. Wittgenstein
established that meaning is constituted by use in situated activities
with rules and purposes — "language games." A regulator interpreting
"loan exposure" for capital adequacy and a marketing team interpreting
the same column for campaign targeting are playing different games.
Without `σ.context`, the system cannot distinguish them and silently
returns the wrong answer for at least one.

**Conceptual space theory** supplies the geometry. Gärdenfors's
insight is that concepts are not arbitrary symbols arranged in a
hierarchy; they are convex regions in quality-dimension spaces.
Geographic location, time, monetary amount, risk grade — each is a
quality dimension along which concepts are graded. This gives TMS:
graded similarity (not boolean match), concept-quality criteria
(non-convexity flags conflation), and *lateral navigation* — the
movement that lets an analyst stumble into the adjacent concept that
reshapes the question, without an explicit taxonomic link existing.

**Information flow theory** supplies the agent parameter and the
federation criterion. Barwise and Seligman's framework treats
information as flowing through *channels* between agent-relative
*classifications*. Two consequences for TMS: agent is primitive
(`σ.agent`); and two interpretation bindings are semantically
interoperable only when a channel between them preserves the relevant
constraints. This is the criterion TMS uses for federation — when can
an instance in one LoB trust an instance in another? — and it is more
discriminating than "schema match."

The minimal function satisfying all six:

> `interprets(asset, concept, σ) → binding`,
> where $\sigma = \langle \text{agent}, \text{context}, \text{intent}, \text{validity}\rangle$

Any architecture that omits any parameter — including any field of σ —
is semantically incomplete. Drop the **agent** and you cannot model
multiple valid perspectives. Drop the **concept** and you have
metadata, not semantics. Drop the **context** and you cannot
distinguish regulatory reporting from campaign analysis on the same
column. Drop the **intent** and you collapse questions into queries.
Drop **validity** and you cannot ask whether a binding was current
when the report was authored.

Recent work in ontological foundations (Guarino, Guizzardi,
Mylopoulos) reaches the same conclusion from a different direction:
making ontological commitments explicit is a *prerequisite* for
semantic interoperability, not an optional refinement. TMS is one
realization of that prerequisite for the enterprise data case.

Each tradition also justifies one or more of the six load-bearing
invariants the architecture enforces (P1–P6 in
[`logical-architecture.md`](logical-architecture.md) §3). The
strongest claim of this section: the model is not over-engineered.
Every parameter and every invariant earns its place by closing a gap
that one of these traditions has already shown is real.

---

## 4. Why not the warehouse-native semantic layer we already bought?

A note on the term first. "Semantic layer" has become a marketing
umbrella — Cube, dbt Semantic Layer, MetricFlow, Looker, AtScale, the
warehouse vendors' own surfaces, and any catalog with a glossary tab
all currently shelter under it. The label has eroded; it no longer
names a coherent thing. That erosion is itself diagnostic: the term
went generic because none of these systems solved the structural
meaning problem, so each could claim the label without contradiction.
What follows treats the *class* of systems that share the underlying
structure — metric-mapping with hard-coded agent and context — rather
than any specific product.

Since 2024, that class has converged on **warehouse-native semantic
objects**: metrics, dimensions, and relationships as governed
schema-level artefacts. They solve the *lookup* case convincingly: an
analyst who knows she wants risk-adjusted return on auto loans can now
express that in natural language and receive governed SQL.

This is a real and significant advance. It is not the problem this
project is about.

**Metric layers do not address question evolution.** A semantic layer
represents meaning as a fixed mapping from metric name to SQL, with
agent, concept, and context hard-coded at definition time and
invisible at query time. They optimize for *answered* questions —
metrics that someone already knew to define. The harder problem is
the question the analyst does not yet know how to ask. The retail
analyst's working question evolved from "product combinations" to
"product bundles in geographic context with risk-adjusted allocation"
through five days of exploration. No metric in the layer corresponds
to her final question, and no metric corresponded to her starting one
either.

**Metric layers do not surface definitional drift.** Two LoBs define
"active client" differently and both definitions are correct in their
context. A metric layer picks one. TMS records both with their
σ-scopes and surfaces the conflict as CONTESTED at query time, with
the strength preorder explaining which is authoritative for this
question.

**Metric layers do not distinguish BLOCKED from OPEN.** When the
semantic layer cannot answer a question, it returns "no result." It
does not say whether the candidate set was complete and the answer is
genuinely a dead end, or whether the candidate set was incomplete and
the question may yet be answerable elsewhere. The first is information;
the second is exactly the silent-incompleteness failure the analyst
needs warned about.

**Metric layers do not federate semantically.** The proliferation
itself created a new problem: metric definitions in Cube do not
compose with those in dbt SL; LoB-local semantic layers do not see
each other's metrics; cross-warehouse questions break the layer's
abstraction. The interoperability gap has migrated *one level up* —
from "different SQL" to "different metric semantics." TMS treats this
as primary: P6 (local additions require no global coordination) plus
the Barwise-Seligman channel criterion give a principled federation
shape.

**The right framing.** TMS does not compete with the semantic layer.
It sits *beneath* one. A semantic layer answers "give me the
risk-adjusted return on auto loans for Q3"; TMS answers "what does
risk-adjusted mean here, who computes it, in what context, and what
am I missing that the layer was not configured to know about." A
mature deployment uses both: the semantic layer is one of several
agents whose bindings TMS records and reconciles.

Every component TMS requires has been demonstrated individually at
scale in production: knowledge graphs (Google, Wikidata, FIBO),
vocabulary standards (SKOS, DCAT as W3C Recommendations in
production), schema-driven code generation (LinkML), vector
similarity at interactive speed (HNSW), and LLMs that interpret fuzzy
intent when combined with structured context. The hard part is not
fundamental research — it is systems integration with the right
architectural commitments. The commitments are this project's
contribution.

---

## 5. Risks the architecture absorbs

Six failure modes any meaning-graph project must reckon with, and how
the TMS architecture is shaped to absorb each. The architecture
cannot eliminate any of these — they are intrinsic risks of the
problem — but it can shift the failure mode from silent to visible,
which is the goal.

- **Ontology overdesign** — modeling the world instead of solving
  problems. Absorbed by Route C (use-case-first synthesis;
  [`process/synthesis-process-v2.md`](process/synthesis-process-v2.md)) and the
  graduation discipline that promotes only what is exercised by a
  competency question (CQ).
- **Contract theater** — formal agreements nobody reads or enforces.
  Absorbed by mechanical CQs ([`process/tms-graph-cqs.md`](process/tms-graph-cqs.md))
  that fail builds when the contract drifts from the data.
- **Stale mappings** — the ontology says X, the data says Y. Absorbed
  by the §10 freshness derivation: integer-penalty staleness within a
  derivation, `min` across derivations; bindings carry validity
  windows and decay observably.
- **Semantic drift** — meaning changes without detection. Absorbed by
  the contested antichain (§10/§11): a new binding that conflicts
  with an existing one surfaces as CONTESTED rather than silently
  overwriting. Drift becomes a visible question, not an invisible
  fact.
- **Adoption collapse** — the system works but nobody uses it.
  Absorbed by the read-path service surface (Module A) and the
  embedding of TMS in tools analysts already use (MCP transport;
  catalog-side integrations), not by demanding a new tool. The system
  is the substrate, not the surface.
- **AI hallucination** — LLMs without semantic grounding make
  confident wrong statements. Absorbed by the phase boundary (§9):
  fuzzy interpretation happens before the boundary (embeddings, ANN,
  LLM dialogue); deterministic computation happens after (graph
  algorithms, coverage analysis, SQL generation). The boundary is
  where `interprets` moves from approximate to authoritative.

Three of these (drift, AI hallucination, adoption) are the failure
modes most likely to bite first. They are also the ones the
architecture spends the most structure on.

---

## 6. How to start

Three routes are available; one steady state.

- **Route A (concept-first):** Start with taxonomy or ontology, map
  downward to data. Risk: comprehensive artefacts nobody uses.
- **Route B (asset-first):** Start with data products, align upward to
  concepts. Risk: local optimization without coherence.
- **Route C (use-case-first):** Start with high-value questions
  spanning domains. Build the structure needed to answer them.
  Risk: islands that do not reconcile.

**TMS-2 favors Route C.** Its failures (operational) are more
recoverable than Route A/B failures (adoption). All routes converge on
the same steady state: a thin global sketch (shared types, core
relationships, federation protocol) with domain-by-domain
implementation underneath.

**Federation is the eventual shape, and partly unresolved.** The
problem is fundamentally federated: domain owners want to run their
own instances, not extend one central graph. P6 covers a single
domain extending a shared graph; multi-instance federation — how
independent instances discover, align, and coordinate without a
central authority — is open work. The Barwise-Seligman channel
criterion (§3) is the starting point.

**Two ladders matter for grounding.** First, Pearl's causal ladder:
the architecture must support associational queries (what is
correlated?), interventional queries (what changes if I act?), and
counterfactual queries (what would have happened otherwise?). LLMs
without grounding stall at the associational rung; TMS supplies the
structure that lets them ascend. Second, the progressive concept-
density ladder of synthesis: an initial pass extracts low-density
structure (column names, table relationships); subsequent passes
densify with concept bindings, perspective assertions, and
contestation. The shortcut-learning failure mode — fitting to surface
patterns that do not generalize — is avoided by requiring each
densification step to be exercised by a CQ.

---

## 7. Reading paths

The canonical reasoning line is increasingly technical:

1. [`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md) — product vision and why the semantic city matters.
2. This document — why the meaning gap forces this architecture.
3. [`logical-architecture.md`](logical-architecture.md) — the model in reference form.
4. [`formal-model.md`](formal-model.md) — the semantic spine and invariants.
5. [`technical-architecture.md`](technical-architecture.md) — the current, replaceable implementation posture.

For specific audiences, shortcut through that line:

**Engineer or implementer** — what to build and how:
1. [`logical-architecture.md`](logical-architecture.md) — the model
2. [`formal-model.md`](formal-model.md) — the semantic spine (when
   you need to reason about invariants or proof structure)
3. [`technical-architecture.md`](technical-architecture.md) — the
  current implementation

**Architect or technical decision-maker** — why this and not
alternatives:
1. This document, then
2. [`logical-architecture.md`](logical-architecture.md)
3. [`../decisions.md`](../decisions.md) for the rationale trail

**Domain owner onboarding a new data area** —
[`process/synthesis-process-v2.md`](process/synthesis-process-v2.md).

**Executive or product audience** —
[`semantipolis-and-bazaar.md`](semantipolis-and-bazaar.md)
(Paper I — the vision and product framing).

---

## Changelog

| Date | Change |
|------|--------|
| 2026-06-29 | First proper authoring. Promoted from `drafts/tms-explainer-source.md` per the doc-architecture sweep. Slimmed from the long-form Paper II draft to a technical-but-high-level companion; folded in the homeless "Why not the semantic layer we already bought?" competitive section that was previously in the old monograph (`papers/tms-logical-architecture.md` before its retirement under DEC-092). Source drafts retired to `archive/drafts/`. |
| 2026-06-30 | Reading paths aligned to the five-document reasoning ladder: vision paper → motivation → logical architecture → formal model → technical architecture, with technical architecture framed as a replaceable implementation posture. |
