---
title: "The Meaning Stack — Extension Design"
subtitle: "Rule Layer, Progressive Answer Graph, and Graph-RAG Integration"
date: 2026-04-11
version: 0.2
status: design — not yet implemented
---

*Companion to `tms-architecture.md` (theory), `tms-implementation.md` (current build), and `tms-enhancements.md` (source transcript). This document is normative for the next implementation phase.*

---

## 1. Starting Point

The current implementation realizes the Derived Meaning Graph (Option 4, `tms-implementation.md`). In production:

- `interpretation_events` — four-parameter binding record
- `meaning_edges` — materialized similarity and typed relations, with provenance and confidence
- `pgvector` — ANN candidate generation (opaque, replaceable)
- LinkML — single source of truth for schema DDL
- Factor graphs — ranked neighbor computation over the meaning graph

The `interprets(agent, asset, concept, context) → binding` function runs. The stack resolves concepts to assets and traverses the meaning graph. In the implementation, `resolve()` is the operational entry point for this function: it takes an intent and an agent/context, runs the state machine described in §5, and returns either a confirmed binding or a structured gap report. `resolve()` is not a separate concept — it is the concrete realization of `interprets` as an executable pipeline.

**The gap:** TMS resolves *what* maps to *what*, under *which perspective*. It does not yet describe *how assets compose into an answer*, how governance constraints apply to that composition, or how to surface the result to an analyst or LLM without bypassing the semantic layer.

This document designs the extension that closes that gap.

---

## 2. The Central Idea: Abstract Answer Graph

### The insight

A question directed at the meaning stack is not a lookup — it is a progressive refinement of an answer. The answer exists at multiple levels of abstraction simultaneously. Realizing it means adding specificity at each level, shaped by the meaning edges, rules, and weights available at that level.

The representation is an **Abstract Answer Graph (AAG)**: a structured description of the answer, present from the moment the question is asked, filled in through successive layer transformations. The control structure is a state machine that currently advances linearly through abstraction levels (§5). What distinguishes it from a conventional pipeline is that each stage *accumulates* rather than *replaces*: earlier levels persist as frozen objects, intent and rule traces are carried forward, and the AAG at any point is the full product of all transformations so far. Future extensions — feedback loops, conditional skips, parallel level evaluation — may make the traversal non-linear, but the accumulation property is the invariant.

The pattern — query-as-AST with progressive refinement across abstraction layers — has a concrete precedent: a system where the query was a structured graph from the ontological layer onward, filled in through successive transformations. Crucially, it was not about queries only. It was about constructing a graph that described *the answer to the original question* at increasing levels of precision. SQL generation was a late-stage projection of that graph, not its purpose.

### What this looks like

```
Level 0 (Intent)
  { question: "rank customers by credit-card default risk" }
        ↓  concept anchoring
Level 1 (Conceptual)
  { concepts: [customer, payment-history, default-risk],
    context: risk-modeling, agent: Risk }
        ↓  ontological resolution + ontological rules
Level 2 (Ontological)
  { relationships: [customer → has_payment_history,
                    payment-history → predictive_of → default-risk],
    domain_coverage: {lending: auto|mortgage|personal; not credit-card},
    rules_applied: [r_ont_01, ...],
    confidence: 0.95 }
        ↓  logical resolution + logical rules
Level 3 (Logical)
  { join_pattern: customer × payment-history on customer_id,
    aggregation: default_risk_score per customer, ordering: DESC,
    rules_applied: [r_log_03, ...],
    confidence: 0.93 }
        ↓  physical binding + physical rules
Level 4 (Physical)
  { tables: [PAYMENT_HIST_CC_V3, BUREAU_CC_SCORES],
    join: LEFT ON cust_id,
    filters: [pmt_date >= now()-24m, promo_flag != 'true'],
    projections: [cust_id, pmt_date, amt, status_code, COALESCE(bureau_pd, internal_pd)],
    confidence: 0.91,
    rule_trace: [(r_def_cc_04, φ=1, w=1000), (r_bureau_pref, φ=0, w=0.6)] }
        ↓  SQL projection
Level 5 (SQL)
  SELECT cust_id, ... FROM PAYMENT_HIST_CC_V3 LEFT JOIN BUREAU_CC_SCORES ...
```

Each level is a *transformation*, not a replacement. The conceptual structure persists in the Level 4 `rule_trace`. The SQL carries an audit path back to the original concepts and rules that shaped it.

### What the AAG is not

- Not a conventional pipeline. The state machine advances linearly through levels today, but each stage accumulates into the same object rather than handing off to the next. The full transformation history is always present.
- Not a traditional query plan. Physical choices are determined by TMS binding resolution and rule weights, not query cost estimation.
- Not a query-only structure. The AAG describes the answer — what entities, relationships, and data are relevant to the question. SQL is one output. An explanation, a visualization schema, or a confidence report are equally valid projections of the same graph.

### Relationship to the architecture's abstraction order

The architecture paper (`tms-architecture.md §7`) defines a four-level abstraction order: Intent → Concept → LogicalModel → PhysicalAsset. The AAG refines this by splitting the architecture's single "Concept" level into two distinct stages — Conceptual (Level 1, lexical concept anchoring: identifying which domain terms apply) and Ontological (Level 2, formal expansion: resolving relationships, domain coverage, and derivation constraints among those terms). This split reflects an operational reality: anchoring a term to a concept in the taxonomy and then reasoning over that concept's ontological relationships are different computations, benefit from different rule types (term-governance rules vs. domain-coverage rules), and fail in different ways. The four-level architecture is the correct theoretical structure; the five-level AAG is its operational realization.

### Relationship to QCS

The Query Constraint Spec introduced in `tms-enhancements.md` is Level 4 of the AAG — the physical-layer materialization after all graph evaluation and rule application is complete. It is not a separate compilation artifact; it is what the AAG looks like when it is fully resolved. SQL compilation is then a mechanical projection: the AAG at Level 4 has all the information required, and generating SQL from it involves no further semantic reasoning.

### Type sketch

The AAG is a typed object. Each level carries a common envelope and a level-specific payload:

```python
class AAGLevelName(enum.Enum):
    INTENT = 0
    CONCEPTUAL = 1
    ONTOLOGICAL = 2
    LOGICAL = 3
    PHYSICAL = 4

class ResolutionStatus(enum.Enum):
    RESOLVED = "resolved"
    BLOCKED = "blocked"

@dataclass(frozen=True)
class RuleTrace:
    rule_id: str
    phi: int              # 0 or 1
    weight: float

@dataclass(frozen=True)
class AAGResult:
    """Envelope carried by every AAG level."""
    level: AAGLevelName   # which level this represents
    intent: str           # Original user question (persistent through all levels)
    agent: str
    context: str
    confidence: float
    rule_trace: tuple[RuleTrace, ...]
    status: ResolutionStatus

@dataclass(frozen=True)
class AAGLevel(AAGResult):
    payload: LevelPayload  # level-specific data (dict or typed class)
```

`LevelPayload` is a union: a `dict` during exploration, or a typed dataclass once the shape stabilizes. The `frozen=True` contract ensures that each transformation produces a new object — no in-place mutation, no hidden state. The AAG is always the accumulated product of its transformations.

The expected payload shape per level (sketch, not yet normative):

| Level | Key fields | Notes |
|-------|-----------|-------|
| INTENT | `question: str` | Raw user utterance |
| CONCEPTUAL | `concepts: list[str]`, `context: str`, `agent: str` | After concept anchoring |
| ONTOLOGICAL | `relationships: list[tuple]`, `domain_coverage: dict`, `rules_applied: list[str]` | After ontological expansion |
| LOGICAL | `join_pattern: str`, `aggregation: str`, `ordering: str`, `rules_applied: list[str]` | After logical resolution |
| PHYSICAL | `tables: list[str]`, `join: str`, `filters: list[str]`, `projections: list[str]`, `rule_trace: list[RuleTrace]` | After physical binding |

---

## 3. Component Architecture

This design is specified at two levels of abstraction, each with its own component boundaries. The goal: any implementation that satisfies the protocols is a valid substitution. Swap Postgres for Datahike, Python for Go or Rust, recursive CTEs for Datalog — the design remains intact.

### 3.1 Two separation axes

**Data axis — the meaning graph.** The abstract model is a labeled directed graph with two node classes (entities and relationships) and three edge provenances (authored, derived, asserted). What varies is the storage and query engine. `tms-implementation.md §2` establishes the **frame-and-body** structure of this graph: the frame (authored edges — curated hierarchies, typed relations, explicit mappings) is load-bearing and deliberate; the body (derived edges — ANN-materialized similarity, inferred relations) is continuous and navigable. The unified meaning graph is a *unibody*: both edge types are rows in the same table, distinguished by provenance and confidence metadata, participating in the same recursive queries. This design builds on that foundation.

| Concern | Abstract model | Current impl. | Alternatives |
|---------|---------------|---------------|--------------|
| Node/edge storage | Graph with reified edges | Postgres tables | Datahike (EAV), Ontotext GraphDB (RDF), TypeDB |
| Candidate generation | ANN over embeddings | pgvector | hnswlib, FAISS, Proximum |
| Recursive traversal | Path-finding over typed edges | Recursive CTEs | Datalog, Cypher, SPARQL property paths |
| Rule storage | First-class graph nodes with layer scope | Postgres `rules` table | Any key-value or document store |
| Audit log | Immutable evaluation records | Postgres `rule_evaluations` | Append-only log, event store |

The invariant: every component exposes the same logical operations (traverse, search, evaluate, emit audit) over the same logical entities (bindings, rules, edges). The storage engine is a configuration choice, not an architectural one.

**Process axis — resolution and transformation.** The abstract model is a state machine over AAG levels, driven by pure-function layer transformers and rule evaluators. What varies is the implementation language and runtime:

| Concern | Abstract model | Current impl. | Alternatives |
|---------|---------------|---------------|--------------|
| State machine | States + guarded transitions | Python `Enum` + dispatch | Go state machine, Rust match |
| Layer transformer | `AAGLevel → [AAGLevel]` | Python `LayerTransformer` impl | Any callable with same signature |
| Rule evaluator | `Binding × Context → (φ, w)` | Python `RuleEvaluator` impl | Any language with FFI or RPC |
| Condition checker | `Condition × Asset → bool` | Dispatched by `condition.type` | Same dispatch, different language |
| Factor graph solver | Potentials → marginal/confidence | Python (to be selected) | Custom solver, library call |

The invariant: protocols define input/output shapes. Implementations are hidden behind them. A Go service that satisfies `LayerTransformer` is indistinguishable to the state machine from a Python function.

### 3.2 Protocol definitions as the primary abstraction

The three protocols are the *design contract*, not a Python implementation detail. Any language that can express them — Python `typing.Protocol`, Go interfaces, Rust traits, OpenAPI specs — defines a valid component boundary. They are spelled out in full in §5; the signatures here are the summary:

```
LayerTransformer:  AAGLevel → [AAGLevel]     (ranked candidates)
RuleEvaluator:     Binding × EvalContext → (phi: int, weight: float)
ConditionChecker:  Condition × Asset × EvalContext → bool
```

Each protocol is a *functional contract*. It says nothing about storage, language, or deployment. A `ConditionChecker` that queries TypeDB via TypeQL and one that runs Postgres JSON operators are interchangeable if they return the same `bool` for the same inputs.

### 3.3 Component registry

At runtime, a registry maps abstract roles to concrete implementations:

```python
# Conceptual (design-time) — what needs to exist
COMPONENT_REGISTRY = {
    "layer_transformer.conceptual": ConceptAnchor,
    "layer_transformer.ontological": OntologicalExpand,
    "layer_transformer.logical": LogicalResolve,
    "layer_transformer.physical": PhysicalBind,
    "condition_checker.schema_constraint": SchemaConstraintChecker,
    "condition_checker.temporal_scope": TemporalScopeChecker,
    "condition_checker.derivation_constraint": DerivationConstraintChecker,
    "ann_provider": PgVectorProvider,       # swap to FAISS, hnswlib, etc.
    "graph_provider": PostgresCTEProvider,  # swap to Datalog, Cypher, etc.
    "factor_graph_solver": ...,             # swap solver independently
}
```

The registry above is one concrete realization in Python. The abstract pattern — a mapping from roles to implementations — applies in any language with a module system or service registry. This is not dependency injection boilerplate. It is the mechanism that makes "swap Postgres for Datahike" an operational change rather than a redesign. If the Datahike provider implements the same `GraphProvider` protocol as the Postgres one, the state machine never knows.

### 3.4 What this means for migration

The design is not over-engineered for swap-for-swap's sake. The value is in *targeted migration*:

- **Postgres CTEs hit a recursion wall?** Replace only `graph_provider` with a Datalog engine. All other components stay.
- **Python factor graph solver too slow?** Replace only `factor_graph_solver`. Protocols guarantee the same `(φ, w)` output shape.
- **Need Go for a high-throughput deployment?** Rewrite the state machine and transformers in Go. The abstract model — AAG levels, rules, protocols — is language-independent.
- **Datahike for a new environment?** Implement `GraphProvider`, `AnnProvider`, and rule storage against Datahike's API. Same protocols, same state machine.

The cost of migration is proportional to the number of components replaced, not the size of the codebase. Replacing the graph provider touches one protocol implementation, not every query in the system.

### 3.5 What is *not* portable

Some choices are inherently coupled to their implementation:

- **Factor graph weight calibration** depends on the solver's numerical range. A solver using log-space potentials has different `w` scaling than one using raw probabilities. The `RuleEvaluator` protocol hides this, but the weights themselves are solver-specific.
- **Embedding model** determines vector dimension and distance metric. Swapping `text_embedding vector(1536)` for a different model requires re-embedding all rules and reconfiguring the ANN provider. The abstract model (ANN-based candidate generation) survives; the vectors do not.
- **LLM prompt formatting** for Graph-RAG (§6) is inherently model-specific. The abstract contract ("inject TMS-resolved context, never raw schema") is portable; the prompt template is not.

These are expected limitations. They do not invalidate the component model — they define where the component boundaries naturally fall.

---

## 4. Rules as Layer-Scoped Constraints

Rules are factor-graph potentials applied at the level where they carry semantic meaning.

| Layer | Rule type | Example | Effect on AAG |
|-------|-----------|---------|---------------|
| Conceptual | Term governance, equivalence | "'Revenue' means gross, not net, in Finance context" | Concept disambiguation at Level 1 |
| Ontological | Domain coverage, derivation | "Lending excludes credit cards" | Relationship nodes filtered or flagged at Level 2 |
| Logical | Model preferences | "Star schema preferred over snowflake for reporting" | Join pattern preferred or confidence-adjusted at Level 3 |
| Physical | Schema, freshness, access | "PAYMENT_HIST_CC_V3 requires 24-month temporal coverage" | Binding accepted/rejected; confidence adjusted at Level 4 |

Rules at each layer are evaluated as part of the transformation to the next level. The AAG carries `confidence` and `rule_trace` forward from each layer. Hard constraints (`w → ∞`, `φ=0`) block the branch. Soft constraints (`w ∈ ℝ`) reduce confidence and demote the path without eliminating it.

The rule predicate schema:

```json
{
  "rule_id": "r_def_cc_04",
  "layer": "physical",
  "scope": { "agent": "Risk", "context": "risk-modeling" },
  "applies_to": { "concept": "payment-history", "asset_pattern": "CC_%" },
  "condition": {
    "type": "schema_constraint",
    "requires_columns": ["status_code", "pmt_date"],
    "min_temporal_coverage_months": 24
  },
  "weight": 1000,
  "provenance": { "domain": "risk", "source": "data-contract-2024", "reviewed": true },
  "valid_from": "2024-01-01",
  "valid_to": null
}
```

The `layer` field maps the rule to the correct AAG transformation step. `weight ≥ 10³` is a hard constraint. `weight ∈ (0, 2)` is a heuristic. Weights are set by domain owners; usage signals inform periodic review but do not trigger automatic adjustment.

### Rule quality gate

Rules extracted by LLM are validated against JSON schema at ingest time — but schema validity is not semantic correctness. A well-formed rule can encode the wrong constraint. The `provenance.reviewed` field exists for this reason, and rules with `reviewed: false` carry a weight penalty at evaluation time:

```
w_effective = w_declared × REVIEWED_PENALTY
```

where `REVIEWED_PENALTY` is a configuration constant (default `0.5`). This ensures that unreviewed rules contribute to scoring but cannot single-handedly block a binding or dominate a contest. Domain owner review removes the penalty.

### Implementation priority

Start with physical and ontological rules in parallel:

- **Physical rules** deliver immediate operational value and are extractable from existing data contracts.
- **Ontological rules** handle domain coverage disambiguation that physical rules structurally cannot reach. The lending/credit-card case is the canonical example: the rule is a statement about what the *lending concept means*, not about which tables are fresh.

Defer logical and conceptual rules. Logical preferences are often better expressed as configuration than as factor-graph potentials. Conceptual rules overlap substantially with existing concept anchoring in the meaning graph; formalize only where ambiguity persists after Phases 1–2.

---

## 5. Process Architecture

### Control structure

The AAG (§2) describes the data model. This section defines the control structure that drives its transformation.

Each layer transition is a **processing node**: a pure function that takes an AAG at level n, applies layer-scoped rules, and produces one or more candidate AAGs at level n+1. The control structure is a **state machine** over AAG levels. Rules are guards on transitions.

```
States:     INTENT → CONCEPTUAL → ONTOLOGICAL → LOGICAL → PHYSICAL → RESOLVED
                                                                     ↘ BLOCKED
Transitions: guarded by layer-scoped RuleEvaluators
On BLOCKED:  emit gap report — which candidates existed, which rules fired φ=0
```

BLOCKED is not an error state. It is a first-class output: a structured account of why no binding satisfied the constraints at a given layer. This is the formal gap-discovery value the rule layer exists to provide.

If `fetch_candidates()` returns an empty list — no candidates at all, as opposed to candidates eliminated by rules — the transition also emits BLOCKED, but with an empty rule trace. This distinguishes "no candidates found" (a coverage gap in the meaning graph or ANN index) from "candidates existed but were eliminated" (a constraint conflict). Both are actionable gap reports; they point to different remedies.

### Factor graph placement

The factor graph is the scoring engine within each `LayerTransformer`. The internal structure of a transform step is:

```
LayerTransformer.transform(aag: AAGLevel) → [AAGLevel]:
    1. candidates = graph_provider.fetch_candidates(aag.payload)   # ANN + meaning graph
    2. for each candidate c:
         a. applicable_rules = filter_rules(c, aag.agent, aag.context, aag.level)
         b. for each rule r in applicable_rules:
              phi, w = rule_evaluator.evaluate(c, aag.context)
         c. score = factor_graph_solver.marginal(c, all_phi_w)     # sum-product
         d. state = factor_graph_solver.classify(c, all_phi_w)     # asserted/inferred/contested
    3. return sorted([AAGLevel(c, score, state, rule_trace) for c in candidates])
```

The `RuleEvaluator` protocol (§3.2) is called in step 2b. The `ConditionChecker` dispatches from within `RuleEvaluator.evaluate()` based on `condition.type`. The `GraphProvider` and `FactorGraphSolver` are separate registry entries (§3.3), each independently replaceable.

### Protocols

Three protocols define the component boundaries:

```python
class LayerTransformer(Protocol):
    """Transforms AAG from level n to a ranked list of level n+1 candidates."""
    def transform(self, aag: AAGLevel) -> list[AAGLevel]: ...

class RuleEvaluator(Protocol):
    """Evaluates a single rule against a candidate binding. Returns (φ, weight)."""
    def evaluate(self, binding: Binding, context: EvalContext) -> tuple[int, float]: ...

class ConditionChecker(Protocol):
    """Checks a machine-evaluable condition against an asset. Dispatched by condition.type."""
    def check(self, condition: dict, asset: Asset, context: EvalContext) -> bool: ...
```

`LayerTransformer` is the primary extension point. Each layer — `ConceptAnchor`, `OntologicalExpand`, `LogicalResolve`, `PhysicalBind` — is an independent implementation. The state machine calls `transform()` and receives a list. By default, the state machine holds all candidates until a final ranking step — premature commitment to one candidate is the principal source of missed alternatives. For latency-constrained deployments, a configurable beam width can prune candidates between layers (§14.1), trading completeness for predictable cost.

### Factor graph structure

The factor graph within each `LayerTransformer` is bipartite: **variable nodes** are candidate bindings returned by `fetch_candidates()`, and **factor nodes** are rules scoped to that layer. Each factor connects to every candidate binding in its `applies_to` scope, producing one potential per (binding, rule) pair. With 20 ANN candidates and 80 rules (the Phase 2 target), this yields up to 1,600 potentials per full resolution — though in practice most rules scope to a subset of candidates, so the active graph is sparser.

The asserted/inferred/contested classification (§7) is determined by the inference topology of this graph: a single dominating hard factor produces *asserted*, composition of soft factors produces *inferred*, and conflicting factors with similar weights produce *contested*. The contested-state detection via variance in `∂logP/∂wᵣ` requires computing gradients of the log-partition function — a non-trivial computation that the `FactorGraphSolver` must support.

### Alternatives without a solver

The "alternatives for free" property of relational logic languages is approximated directly:

```python
def physical_bind(aag: Level3) -> list[Level4]:
    candidates = fetch_candidates(aag)                      # via GraphProvider
    evaluated = [apply_rules(c, aag) for c in candidates]  # all candidates, not one
    return sorted(evaluated, key=composite_score, reverse=True)
```

Contested bindings (§7) are cases where this list has length > 1 with similar composite scores. They emerge as output structure, not as a separately detected condition.

### Implementation language and constraints

Python throughout for the initial build. The rationale: existing Postgres and Python work is not rewritten; ASP solvers (Clingo) are not available in the target environment. But the protocols (§3.2) guarantee that any component can be reimplemented in another language without affecting the rest of the system.

| Concern | Approach | Component boundary |
|---|---|---|
| State machine | `transitions` library or manual `Enum` + dispatch table | Replaceable via registry |
| Protocols | `typing.Protocol` — structural subtyping | Language-agnostic contract |
| Condition evaluation | One `ConditionChecker` per `condition.type` | Dispatched by type, independently testable |
| Meaning graph traversal | Postgres recursive CTEs | `GraphProvider` protocol |
| Candidate generation | pgvector ANN | `AnnProvider` protocol |
| Rule storage | Postgres `rules` table | Key-value/document store interface |
| Factor graph solver | To be selected | `FactorGraphSolver` protocol |

**What is not recovered:** A Datalog or ASP solver provides a *minimal unsatisfiable core* when no valid binding exists — a formal account of the minimal conflicting constraint set. In Python this is approximated by collecting all rules that fired with `φ=0` across all candidates and reporting their intersection. Sufficient for gap discovery; not a formal proof.

---

## 6. Graph-RAG: The LLM Interface

LLMs will not reliably call `resolve()`. The incentive is structural: trained to be maximally helpful from context, an LLM that sees `PAYMENT_HIST_CC_V3` and `status_code` in its prompt will pattern-match on those names, bypassing the semantic layer entirely. Adding a rule layer on top of a function the LLM ignores compounds the problem.

The fix is architectural. TMS resolves *before* the LLM sees anything. The LLM receives TMS-produced context, not raw schema.

**The interface:**

```
User intent → AAG resolution (no LLM) through all layers and rules
           → Level 4 AAG formatted as "knowledge context" block
           → injected into LLM prompt
           → LLM generates SQL from TMS-provided context
```

The LLM's pattern-matching instinct is now an asset — it matches on semantically validated, rule-filtered, confidence-ranked context rather than raw table names.

### Dialog evolution: rerun from the top

When the analyst refines their question, the AAG is not patched. A new resolution runs from Level 0. Statefulness belongs in the conversation (what the analyst said and what was returned), not in the AAG (which is always derived fresh).

```
Turn 1: "rank customers by credit-card default risk"
  → AAG resolved → context injected → LLM generates SQL

Turn 2: "also include bureau score when available"
  → New concept added → full AAG re-resolved from Level 0
  → Updated context injected → LLM generates revised SQL from new context
```

Incremental refinement is the *representation* (the conversation and the analyst's evolving question). Full resolution is the *computation*.

### AAG diff for dialog turns

Because each turn produces a fresh AAG, the diff between consecutive turns is a first-class output:

```
Turn 1 → AAG₁ (confidence 0.91, assets: [PAYMENT_HIST_CC_V3])
Turn 2 → AAG₂ (confidence 0.97, assets: [BUREAU_CC_SCORES, PAYMENT_HIST_CC_V3])

Diff: +BUREAU_CC_SCORES, PAYMENT_HIST_CC_V3 confidence 0.91→0.88,
      new rule r_bureau_pref now satisfied (φ=0→1)
```

The diff can be surfaced to the analyst as an explanation of how their refinement changed the answer. It costs nothing — both AAGs exist, and diffing two frozen objects is a structural comparison.

### Performance budget

Resolution must be fast enough that rerun-from-top feels interactive. The in-process evaluation budget is modest: with 80 rules (50 physical + 30 ontological, Phase 2 target) and 20 ANN candidates per transform step, the factor graph evaluates 1,600 potentials per full resolution — a Python loop over small data.

The real latency budget is dominated by I/O. Four sequential layer transitions, each potentially requiring an ANN query, a meaning-graph traversal, and a rule-fetch, produce 12+ database round trips. This is the bottleneck to measure, not the Python evaluation loop. Phase 0 should measure end-to-end resolution latency to establish a baseline.

If latency exceeds the interactive threshold (~2 seconds), the optimization path has a natural boundary: ANN/HNSW searches must hit the database regardless — they define the candidate neighborhood. Once that neighborhood is established, the remaining rule evaluation and graph traversal over the narrowed candidate set could be hydrated into an in-memory structure or a Datalog engine (§15). But this optimization is only viable *after* the fuzzy search has reduced the working set. Premature optimization here would be designing for a problem we haven't measured.

A separate concern: the INTENT → CONCEPTUAL step may involve LLM-assisted concept extraction (`tms-discovery.md`). If this LLM call re-runs on every dialog turn, it will dominate the latency budget. Decoupling "utterance → concept seed" from AAG resolution — so the AAG always runs on a deterministic Level 1 seed and the LLM is only invoked when the conversation actually changes the seed — is the first optimization to consider. The AAG resolution itself should be purely deterministic and fast.

---

## 7. Binding States

The factor graph emits three states from inference topology, stored in `interpretation_events.confidence`:

| State | Definition | Detection |
|-------|-----------|-----------|
| **asserted** | Direct rule satisfaction; high-weight hard factor fires with `φ=1` | Single `w → ∞` factor with `φ=1` dominates |
| **inferred** | No single hard rule asserts the binding, but `P(b\|R)` is high from composition of satisfied soft rules | Sum-product marginal exceeds `INFERRED_THRESHOLD` (default 0.7); no dominating hard factor |
| **contested** | Two or more rules with similar weights produce conflicting `φ` over the same binding | Variance in `∂logP/∂w_r` exceeds `CONTESTED_VARIANCE_THRESHOLD` (default 0.5); or max-product returns multiple near-equal modes |

Thresholds are configuration parameters, not constants. They should be tunable per deployment and per layer (physical thresholds may differ from ontological).

**Contested resolution:** auto-resolve using weight differential. If `w_A > 2× w_B` *within the same constraint class* (hard vs. hard, soft vs. soft — comparing a `w=1000` hard rule to a `w=0.6` soft rule is not a contest), accept A and log the override. Escalate only when weights are within 20% of each other. If no domain-owner response within the configured window, retain the auto-resolution and mark the binding `unreviewed_contest`. Never delete rules; adjust `valid_to` or `weight` only.

---

## 8. Neighbor Traversal with Rules

The existing factor graph computes ranked neighbors. Rules extend this with an additional potential layer:

```
composite_score(neighbor) = scenario_weight(neighbor) × rule_confidence(neighbor_binding)
```

`scenario_weight` is the existing factor-graph neighbor score computed over the meaning graph (see `tms-implementation.md` §7). No separate graph is needed. Rule potentials compose multiplicatively with existing scenario weights over the same meaning graph.

**Relationship to the factor-graph formulation.** The multiplicative composition above is equivalent to additive composition in log space: `log composite = log scenario_weight + log rule_confidence`. This is the same model as the factor-graph posterior `P(b|R) ∝ exp(Σ wᵢ · φᵢ(b))`, which is log-linear by construction — additive in log-probability, multiplicative in probability. The integer penalty scheme in §15 is a discretization of the same model, mapping continuous log-weights to an integer scale where the solver minimizes the sum of penalties. All three presentations — multiplicative scores, log-space sums, integer penalties — are equivalent. They differ only in numerical representation, not in the ranking they produce.

**Policy:** Show all neighbors, sorted by composite score. Hard-violation neighbors appear at the bottom with a visible block marker and rule attribution. This preserves P2 (full traceability) while directing attention to valid paths. Pruning hard-violation neighbors would lose the gap-discovery value that is one of the rule layer's explicit purposes.

---

## 9. Storage

The storage section describes *one* implementation of the abstract data model (§3.1). The abstract model is: rules are first-class graph nodes with layer scope; evaluations are immutable audit records tied to bindings. The concrete realization below uses Postgres because it is what is deployed. Swapping the storage engine requires implementing the same logical schema in the target system's data model.

### Postgres implementation

```sql
CREATE TABLE rules (
    rule_id         text primary key,
    layer           text not null,          -- conceptual|ontological|logical|physical
    scope_agent     text,
    scope_context   text,
    applies_to      jsonb not null,
    condition       jsonb not null,
    weight          float not null,
    provenance      jsonb not null,
    valid_from      date,
    valid_to        date,
    supersedes      text references rules(rule_id),
    text_embedding  vector(VECTOR_DIM)      -- pgvector: rule_text for lateral discovery
);

CREATE TABLE rule_evaluations (
    eval_id         uuid primary key default gen_random_uuid(),
    binding_id      uuid references interpretation_events(id),
    rule_id         text references rules(rule_id),
    phi             smallint not null,      -- 0 or 1
    weight          float not null,
    evaluated_at    timestamptz not null default now()
);
```

`VECTOR_DIM` is a build-time constant matching the embedding model. The default (1536, OpenAI ada-002) is a placeholder; production deployments should select a current embedding model and set the constant accordingly. Changing the model requires re-embedding all rules and updating the constant.

`text_embedding` enables `SELECT rule_id FROM rules ORDER BY text_embedding <=> concept_embedding LIMIT 5` — lateral rule discovery when navigating concepts.

`rule_evaluations` is the audit byproduct (P5). Compliance reports are aggregate queries, not manual documentation.

### Temporal query semantics

The `valid_from`/`valid_to` columns on `rules` define a temporal validity window. Query-time semantics: resolution uses the rule set active at the time of evaluation (`valid_from ≤ now() < COALESCE(valid_to, 'infinity')`). For audit re-evaluation (P5), resolution uses the rule set active at the original evaluation timestamp, recoverable from `rule_evaluations.evaluated_at`. This ensures reproducibility: re-running a saved query against historical rules produces the same AAG. The `rule_evaluations` table records what *was* evaluated; the `rules` temporal columns enable what *would be* evaluated at any point in time.

---

## 10. Implementation Phases

### Phase 0 — Baselines

Measure current performance before writing any extension code:

- Wrong bindings selected (analyst corrected the recommendation)
- Missed assets (a better table existed; TMS didn't surface it)
- Ambiguous concept resolution (multiple candidates returned without ranking)
- **Resolution latency** — time from intent to Level 4 AAG, for current pipeline

Numbers do not need to be precise. Rough estimates from analyst interviews are sufficient to calibrate success criteria for subsequent phases.

**Gate:** Phase 1 does not begin until baseline numbers exist.

### Phase 1 — Physical Rule Layer

Extract 50 physical-layer rules from existing data contracts and governance documents. Build factor graph evaluation. Integrate with `resolve()` pipeline. Index rule embeddings in `pgvector`.

**Success criterion:** Rule-layer recommendations diverge from baseline in >20% of cases; >80% of divergences are judged correct by domain analysts.

**Component note:** Implement `PhysicalBind` as a `LayerTransformer` and `SchemaConstraintChecker` as a `ConditionChecker`. Both must satisfy their protocols cleanly — no hardcoded Postgres assumptions outside the `GraphProvider`.

### Phase 2 — Ontological Rules

Extract 20–30 domain coverage and derivation rules. Compose with physical rules in the factor graph (multiplicative weights over existing meaning graph).

**Success criterion:** Ontological rules disambiguate ≥3 concept mappings that physical rules could not resolve. The lending-excludes-credit-cards case is the target example.

**Component note:** Add `OntologicalExpand` as a `LayerTransformer` and `DerivationConstraintChecker` as a `ConditionChecker`. Verify that composing with Phase 1 components requires no changes to Phase 1 code — only registry entries.

### Phase 3 — Abstract Answer Graph

Replace the current asset-selection approach (the ad-hoc candidate ranking in the existing `resolve()` pipeline) with full AAG-based resolution across all four layers. SQL compilation becomes a mechanical Level 5 projection of the resolved Level 4 graph.

**Success criterion:** SQL generation uses TMS-resolved Level 4 context in ≥90% of queries. Expert SQL comparison confirms no business-logic hallucination in LLM output.

### Phase 4 — Graph-RAG Integration

Inject AAG-resolved context into LLM prompts. Implement rerun-from-top on dialog turn. Remove any direct LLM access to raw schema names. Implement AAG diff for dialog explanations.

**Success criterion:** Prompt inspection confirms LLM never generates SQL from raw table/column names; accuracy vs. Phase 3 baseline does not decrease.

### Phase 5 — Rule-Aware Neighbor Traversal

Extend existing factor-graph neighbor ranking with rule potentials. Implement composite scoring (§8). Add block markers with attribution for hard-violation neighbors.

**Success criterion:** Analyst session analysis shows reduced time in dead-end traversal paths. Blocked paths carry rule attribution.

### Phase 6 — Shadow Mode and Feedback Loop

Run the full extended pipeline in parallel with the current system for 2–4 weeks. Collect explicit feedback (analyst flags) and implicit feedback (which assets were used in the final query). Correlate with rule weights. Surface suggested weight adjustments to domain owners for approval.

**Success criterion:** Feedback correlates with rule weights. Suggested adjustments are reviewed and acted on.

---

## 11. Identity Precondition

The rule layer assumes that agents, concepts, and assets are identifiable. If cross-domain identity is unresolved, ontological rules spanning domains will produce garbage — a rule about "customer" that fires against mismatched entity identities is worse than no rule at all.

This is not a TMS problem. It is a prerequisite that TMS depends on, parallel to the identity risk identified in `tms-implementation.md` §9.

**Rule extraction should not begin until identity-critical CQs have an approved anchor strategy.** Specifically:

- If rules reference concepts that cross system boundaries (e.g., "customer" spanning MDM and CRM), the entity resolution service that links those systems must be operational.
- Identity assertions should be represented as first-class records with agent, context, confidence, and provenance — parallel to interpretation bindings.
- Rules scoped to a single domain's local identifiers are safe to extract immediately. Cross-domain rules require identity anchors first.

**Operational criterion:** if a rule's `applies_to.concept` appears in more than one `scope.agent`, it references a cross-domain concept and requires identity resolution before the rule can be trusted. Rules whose `applies_to.concept` is scoped to a single agent are locally safe.

The `scope.agent` and `applies_to.concept` fields in the rule schema are only meaningful if the agent and concept URIs they reference resolve to stable identities. If they do not, rule evaluation is noise.

---

## 12. What Is Explicitly Deferred

| Item | Reason |
|------|--------|
| Logical and conceptual rule schemas | Partially handled by existing concept anchoring; add only when ambiguity persists after Phase 2 |
| Automatic weight tuning | Creates silent drift in governance contexts; usage signals + periodic human review is the right mechanism |
| Manual contested-binding review queues | Queues become graveyards; auto-resolution with escalation only |
| Separate Text2SQL engine | AAG Level 4 → SQL is a mechanical projection; no separate engine needed |
| TypeDB / Datahike / ASP migration | Python Protocols + state machine cover the essential properties. Revisit if recursive traversal becomes a Postgres bottleneck — at that point a targeted migration of the `GraphProvider` component only is preferable to full re-architecture (§3.4) |

---

## 13. TMS Invariant Alignment

The extension satisfies TMS's six invariants by construction:

| Invariant | How the extension satisfies it |
|-----------|-------------------------------|
| **P1 Multi-level independence** | Rules constrain AAG nodes at their own layer; schema changes at one layer require no rule rewrite at another. Component boundaries (§3) ensure storage changes at one layer do not affect transformers at another. |
| **P2 Bidirectional traceability** | `SQL ← Level 4 AAG ← rule_evaluations ← rules ← Level 1 AAG` is fully enumerable via the active storage backend's query language. |
| **P3 Perspective coexistence** | `scope.agent` + `scope.context` select disjoint rule subsets; same intent → different AAG per domain. |
| **P4 Monotonicity** | Monotonicity applies to the rule set: rules are never deleted, only superseded via `valid_to` and `supersedes`. Adding soft rules extends the factor set without invalidating existing bindings. Adding hard constraints (`w → ∞`, `φ=0`) can drive binding probabilities to zero — this is intentional non-monotonicity in the probability space, logged via `rule_evaluations`. |
| **P5 Audit as byproduct** | `rule_evaluations` emits `(binding_id, rule_id, φ, w, timestamp)` on every resolution; compliance reports are aggregate queries. |
| **P6 Federated evolution** | Domains publish rules locally; cross-boundary conflicts surface only when `scope` overlaps; no global recompilation required. |

---

## 14. Design Extensions

The following extensions are not yet part of the normative design. They are forward-looking refinements identified during design review, recorded here to inform future phases.

### 14.1 Beam search (top-K pruning)

The state machine can include a configurable beam width at each layer transition. The orchestrator prunes the global candidate pool to the top K composite scores before invoking the next layer's transformer, guaranteeing predictable latency. The default behavior (§5) retains all candidates; beam search is an opt-in optimization for production deployments where latency dominates completeness.

### 14.2 Lexicographical scoring

Hard constraints (`w → ∞`) should act as a strict filter — masking — *before* soft weights rank the survivors. This prevents tuning nightmares where a high soft weight inadvertently competes with a hard constraint. The lexicographical order is: (1) hard-constraint satisfaction, (2) soft-weight composite score. This is compatible with the unified scoring model described in §8.

### 14.3 Enriched rule traces

Extend the `RuleTrace` dataclass to include an optional `reason: str` or `failed_context: dict`. When `ConditionChecker.check()` returns `False`, it emits the specific delta (e.g., `{"found_months": 12, "required": 24}`). This makes the BLOCKED state report actionable for domain owners rather than requiring them to re-derive the failure from rule definitions.

### 14.4 Targeted MUC approximation

To approximate the Minimal Unsatisfiable Core when all candidates are blocked, track the "closest failed candidate" — the candidate with the highest score prior to hitting a hard block — and report *its* specific blocking rules. This provides a sharper gap report than intersecting all rules with `φ=0` across all candidates.

## 15. Architectural Alternatives

These alternatives are not required for the initial build. They become relevant if the Python/Postgres implementation hits scaling limits identified in §6's performance budget.

### 15.1 Hydrating solvers from Postgres

The Component Registry (§3) and `typing.Protocol` design allow Postgres to remain the durable system of record for rules and edges. A `LayerTransformer` can query the relevant Postgres subgraph, translate rows into declarative facts, and hydrate a dedicated solver (e.g., Clingo for non-monotonic Answer Set Programming, Soufflé for Datalog, or Mangle for embeddable rules with aggregation). This eliminates the need for massive, brittle Recursive CTEs in Postgres.

### 15.2 Scaling hydration

While engines like Mangle can hold tens of millions of facts in RAM, the bottleneck at enterprise scale shifts from reasoning capacity to the *I/O cost of hydration*. Querying, serializing, and parsing 50 million rows from Postgres into a solver on every user query will blow the latency budget. Two patterns address this:

* **Targeted hydration (localized graph).** Use the ANN index (Level 0 → Level 1) to identify a narrow neighborhood of concepts. Query Postgres only for the rules, bindings, and physical assets transitively connected to this subset, hydrating the solver with a few thousand facts instead of millions. This is viable only *after* ANN/HNSW has narrowed the candidate set — the fuzzy search must hit the database regardless.
* **Persistent reasoning service (global graph).** If queries require true enterprise-wide sweeps, promote the solver to a long-lived stateful service. It loads the full graph into memory at startup, incrementally updates via Postgres CDC (Change Data Capture), and executes global search queries via RPC in milliseconds.

### 15.3 Integer grain vs. continuous floats

Using continuous floats (0.0–1.0) and multiplicative composition causes friction with logic engines that operate on discrete math (Datalog/ASP). A compromise: map heuristic rule weights to an integer scale (e.g., 1–100) and treat them as **additive log-space penalties/costs**.

* A perfect score is `0` penalty; a terrible score is `100` penalty.
* Hard constraints (`:-` blocks) represent infinite penalty.
* The solver natively finds the valid AAG path that minimizes the sum of penalties.
* This provides sufficient grain for human-tuned governance rules, avoids floating-point precision issues, and is isomorphic to ASP/Datalog optimization (e.g., Clingo's `#minimize`).

As noted in §8, this is a discretized form of the same log-linear model — the ranking is equivalent.
