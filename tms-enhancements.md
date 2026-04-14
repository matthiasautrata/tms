# TMS Rule Layer & Factor Graph Architecture — Dialog Transcript

> **Source material for `tms-design.md`.** This is a working transcript; architectural recommendations here are superseded by the normative design document unless explicitly retained. The implementation phases proposed in this transcript (§"Implementation Path (Revised)") are superseded by the seven-phase plan in `tms-design.md §10`.

**Date:** April 2026  
**Participants:** Matthias (User), Qwen3.6 (Assistant)  
**Context:** Extension of TMS (The Meaning Stack) with business rules, factor graphs, and Text2SQL integration. Reference document: `TMS.pdf` (v0.5, 2026-02-09).

---

## User: Initial Question

> (Uploaded [file](TMS.pdf)) TMS as attached has been implemented with Postgres and pgvector and factor-graphs. The next stage is to extend to business rules and guidelines. Some ideas are outlined below. How best to proceed to add the capabilities?
>
> [User provides detailed analysis of quasi-formal vs. probabilistic rule languages, extraction pipeline, and architecture options...]

---

## Assistant: Response 1 — Unified Factor-Graph Constraint Layer

### 1. Question Assumptions
- **Separate engines for strict vs. heuristic rules:** Unnecessary. Factor graphs natively unify both via weight scaling (`w → ∞` for hard constraints, `w ∈ ℝ` for soft guidelines). Maintaining Datalog + ProbLog + MLNs fractures traceability and violates TMS's unified binding model.
- **CNL/SBVR as intermediates:** Brittle for enterprise domains. Controlled natural languages fail on domain-specific jargon and implicit context. LLM extraction to structured predicates (JSON/JSONB) with schema validation is faster, more maintainable, and preserves semantic fidelity.
- **ProbLog over MLNs for fuzzy rules:** Misaligned with your stack. ProbLog requires probabilistic proof search over logic programs. MLNs compile directly to factor graphs, which you already have. Use what's deployed.

### 2. Unified Architecture
Extend TMS's `interprets(agent, asset, concept, context) → binding` with a constraint layer that validates bindings before publication or query resolution.

```
Rule R = (predicate, weight, context_scope, provenance)
Binding b ∈ B is valid iff:  P(b | R) ∝ exp(Σ w_i · φ_i(b))
where φ_i(b) ∈ {0,1} indicates whether b satisfies predicate i.
```

- **Strict rules:** `w_i → ∞`. Violation → `b` is rejected. Maps to SHACL/contract violations.
- **Heuristic rules:** `w_i ∈ ℝ`. Violation → reduces `confidence(b)`. Maps to soft guidelines, historical contradictions, or context-dependent heuristics.
- **Storage:** Postgres `JSONB` for rule predicates, `pgvector` for rule/concept text indexing, factor graph for inference over `(b, R)` pairs.
- **Traceability:** Rules are first-class nodes. Each binding stores `rule_provenance: [(R_i, φ_i(b), w_i)]`. Violations and confidence scores emit automatically.

### 3. Execution Model
| Layer | Responsibility | Implementation |
|-------|----------------|----------------|
| **Extraction** | Unstructured English → structured predicates | LLM → Pydantic/JSON schema validation → Postgres `rules` table. Reject malformed outputs. |
| **Indexing** | Similarity & retrieval for lateral discovery | `pgvector` indexes on rule text, concept anchors, and context tags. Enables `nearest(rule_embedding, concept)`. |
| **Inference** | Validate bindings, compute confidence, resolve conflicts | Factor graph solver (Max-Product for validity, Sum-Product for marginal confidence). Incremental updates on rule/binding changes. |
| **Enforcement** | Hard block vs. soft advisory | `w → ∞` blocks at query/pipeline gate. Finite `w` returns `confidence` + `contested` flag to UI/agent. |

### 4. Implementation Path
1. **Define Predicate Schema** (Week 1)  
   Formalize rule structure: `id, text_embedding, condition_json, weight, context_scope, domain_owner, valid_from/to, supersedes`. Validate with JSON Schema. Store in Postgres.
2. **Extract & Anchor** (Weeks 2–3)  
   Run historical rules through LLM → structured predicates. Link each to TMS concepts/assets via explicit `applies_to(concept, asset)` edges. Index embeddings in `pgvector`.
3. **Graph Compilation** (Weeks 4–5)  
   Build factor graph nodes = bindings + rules. Edges = `φ_i(b)` satisfaction. Initialize weights: `∞` for regulatory/compliance, `1.0` default for heuristics, `0.1` for contested/ambiguous.
4. **Inference Integration** (Weeks 6–7)  
   Wrap factor graph solver behind `validate_binding(b) → {status, confidence, violated_rules}`. Hook into query layer or data pipeline gate. Log all evaluations as audit evidence.
5. **Feedback & Weight Tuning** (Ongoing)  
   Usage patterns update weights: frequent overrides → `w` decreases; silent acceptance → `w` increases. Contested bindings trigger review workflows. Monotonicity preserved by never deleting rules; only adjusting `valid_to` or `weight`.

### 5. Invariant Checklist (TMS Alignment)
- **P1 Independence:** Rules constrain bindings, not physical schemas. Schema changes require no rule rewrite.
- **P2 Traceability:** `rules → bindings → assets` and `assets → bindings → rules` are fully enumerable via Postgres joins + graph traversal.
- **P3 Perspectives:** Rules are scoped to `context`. Risk and Marketing maintain disjoint `context_scope` sets. No forced canonical interpretation.
- **P4 Monotonicity:** Adding rules never invalidates existing bindings. Weight adjustments are additive. Supersession uses `valid_to` timestamps.
- **P5 Audit Byproduct:** Every validation run emits `(binding_id, rule_id, φ, w, timestamp)`. Compliance reports are aggregate queries, not manual documentation.
- **P6 Federated Evolution:** Domains publish rules locally. Cross-domain conflicts surface via factor graph inference when `context_scope` overlaps. No global coordination required.

### Recommendation
Discard the dual-engine pipeline. Unify strict and heuristic rules into a single factor-graph constraint layer over your existing TMS bindings. Extract to structured predicates, not CNL/SBVR. Let weights encode certainty. Let the graph handle conflicts. This preserves your stack, satisfies all TMS invariants, and turns historical ambiguity into auditable, machine-evaluated confidence scores. Start with 50 rules, measure extraction accuracy vs. inference consistency, and scale.

---

## User: Follow-up on Formalization

> Agree with a big question: The rules are delivered as plain English. They can be heuristically connected to concepts and other nodes (ontology, logical tables, etc). But how are they formalized and expressed as JSON structures as you seem to suggest? How are they evaluated?

---

## Assistant: Response 2 — Rule Predicate Schema & Evaluation

### 1. Question Assumptions
- **Assumption:** Rules require a rigid, pre-defined JSON schema before they can be used.  
  **Correction:** Over-specification breaks historical, ambiguous English. Formalize as *declarative constraint predicates* scoped to TMS binding parameters. Ambiguity is preserved via weights and semantic indexing, resolved only at evaluation time.
- **Assumption:** Evaluation requires a traditional rule engine (Rete/Datalog).  
  **Correction:** Rule engines are brittle for conflicting/fuzzy heuristics. Factor graphs natively unify strict and soft constraints via weight scaling (`w → ∞` vs `w ∈ ℝ`). This matches your existing TMS stack and avoids engine fragmentation.

### 2. Canonical Rule Predicate (JSON)
Minimal, derivable schema. Directly maps to TMS `(agent, asset, concept, context) → binding`.

```json
{
  "rule_id": "r_7f3a",
  "source_text": "Intra-week transaction queries are deprecated for risk reporting.",
  "scope": { "agent": "Risk", "context": "regulatory-reporting" },
  "applies_to": {
    "concept": "intra-week-query",
    "asset_pattern": "TXN_%"
  },
  "condition": {
    "type": "temporal_scope",
    "path": "binding.asset.refresh_cycle",
    "op": "in",
    "values": ["monday", "tuesday", "wednesday", "thursday", "friday"],
    "negate": true
  },
  "weight": 0.95,
  "provenance": { "domain": "risk", "extracted_by": "llm-v4", "reviewed": false },
  "valid_from": "2024-01-01",
  "valid_to": null
}
```

**Derivation rationale:**
- `scope` + `applies_to` define the *domain* of the potential function `φ_r(b)`.
- `condition` is a JSONPath-style predicate over binding metadata/asset schema. Evaluates to `{0,1}`.
- `weight` encodes certainty. `weight ≥ 10^3` ≈ hard constraint. `weight ∈ (0, 2)` ≈ heuristic guideline.
- `valid_from/to` enforces monotonicity without invalidating historical bindings.

### 3. Extraction → Indexing
1. **LLM Extraction:** Prompt enforces JSON Schema validation. Rejects malformed output. Returns batch of validated predicates.
2. **Semantic Anchoring:** 
   - `source_text` → `pgvector` embedding. Enables `SELECT rule_id FROM rules ORDER BY embedding <=> concept_embedding LIMIT 5` for lateral discovery.
   - Exact key indexes on `scope.agent`, `scope.context`, `applies_to.concept` for O(1) rule lookup during binding validation.
3. **Conflict Detection:** LLM flags contradictory `condition` + overlapping `scope`. Stores as `provenance.reviewed: false` until domain owner resolves.

### 4. Evaluation Mechanism
Rules compile directly to factor graph factors. Bindings are variable nodes.

**Mathematical formulation:**
Let `B` be the set of candidate bindings. For each rule `r`:
- `φ_r(b) ∈ {0,1}` = satisfaction of `condition` given binding `b`.
- `w_r` = weight from JSON.

Binding confidence:
`P(b) ∝ exp( Σ_{r∈R} w_r · φ_r(b) )`

**Evaluation loop:**
1. **Match:** For binding `b = (a,s,c,x,m)`, fetch rules where `scope.agent ≈ a`, `scope.context ≈ x`, `applies_to.concept` matches `c` (exact or graph-neighbor).
2. **Compute Potentials:** Evaluate `condition.path` against `b.metadata` + `s.schema`. Set `φ_r(b)`.
3. **Apply Weights:**
   - If `w_r → ∞` and `φ_r(b)=0` → `P(b)=0` (hard block).
   - Else → accumulate `w_r · φ_r(b)` into `log_confidence`.
4. **Solve & Emit:** Run Max-Product (valid/invalid) + Sum-Product (confidence distribution). Return `{binding_id, status, confidence, violated_rules: [(r_id, φ, w)]}`.

**Engineering implementation:**
- Precompile `condition` → lightweight Python/SQL expression tree.
- Batch evaluate over PostgreSQL `JSONB` + `pgvector` joins.
- Factor graph solver runs incrementally on binding/rule changes. No full recomputation.

### 5. Alternative Assessment
| Approach | Pros | Cons | Fit |
|----------|------|------|-----|
| **Drools/Rete** | Fast hard constraints, mature | Fails on fuzzy/conflicting rules, requires Java ecosystem, breaks TMS factor-graph unity | ❌ |
| **SQL/JSONPath + SHACL** | Native to Postgres, strict validation | No probabilistic weighting, brittle to historical ambiguity, requires separate engine for heuristics | ⚠️ |
| **Factor Graph (Recommended)** | Unified hard/soft handling, matches existing stack, mathematically sound, traceable via `φ_r(b)` | Requires careful weight calibration, initial compilation step | ✅ |

**Decision:** Factor graph. It preserves TMS invariants, handles historical fuzziness via weights, and avoids dual-engine maintenance.

### 6. Concrete Next Step
1. Define Pydantic model for the JSON schema above. Enforce via LLM output parser.
2. Extract 50 historical rules. Validate JSON. Index embeddings.
3. Implement `evaluate_binding(b, rules) → {status, confidence, trace}` using PostgreSQL JSON operators + simple factor accumulation.
4. Measure: extraction accuracy, false-positive rate on strict rules, confidence separation on fuzzy rules.
5. Iterate weights based on domain feedback. Never delete rules; adjust `valid_to` or `weight`.

This yields a single, derivable constraint layer over TMS bindings. Ambiguity becomes auditable confidence. Enforcement becomes a weight threshold. No new engines. No schema lock-in.

---

## User: Hypothetical — Credit-Card Default Risk Query

> so, consider a hypothetical: Question: Which tables and columns do I need to rank customers by credit-card payment default risk? How would this rule-layer help to decide the right physical tables/columns. Assume, TMS and the conceptual, ontological, logical, physical layers, meaning edges, perspective and interprets functions are already available

---

## Assistant: Response 3 — Evaluation Pipeline for NL Query

### 1. Division of Labor
TMS generates **candidate bindings** (`interprets(agent, asset, concept, context) → b`).  
The rule layer **constrains and scores** them.  
TMS answers: *"Which assets map to these concepts for Risk?"*  
Rules answer: *"Which of those mappings satisfy governance, quality, temporal, and heuristic constraints?"*

### 2. Evaluation Pipeline
Given query: *"Which tables and columns do I need to rank customers by credit-card payment default risk?"*

| Step | Action | TMS Role | Rule Layer Role |
|------|--------|----------|-----------------|
| **1. Concept Anchor** | Parse intent → concepts + context | Maps to `C = {customer, credit-card, payment-history, default-risk}`, `X = risk-modeling` | None |
| **2. Candidate Generation** | Fetch bindings | Returns `B = {b₁, b₂, …}` matching `(Risk, s, c, X)` | None |
| **3. Rule Retrieval** | Fetch applicable constraints | — | `R = {r ∣ scope(r) ≈ Risk ∧ context(r) ≈ risk-modeling ∧ applies_to(r) ∩ C ≠ ∅}` |
| **4. Constraint Evaluation** | Compute `φ_r(b)` per binding | — | Factor graph evaluates each rule against binding metadata + asset schema |
| **5. Resolution** | Max-Product + Sum-Product | — | Hard rules (`w→∞`) prune. Soft rules (`w∈ℝ`) adjust confidence. Returns ranked, traceable subset. |

### 3. Concrete Evaluation
**TMS Binding:**  
`b₁ = (Risk, PAYMENT_HIST_CC_V3, payment-history, risk-modeling)`  
Metadata: `valid_from: 2023-01-01`, `quality_score: 0.88`, `columns: [cust_id, pmt_date, amt, status_code, promo_flag]`

**Rule (JSON):**
```json
{
  "rule_id": "r_def_cc_04",
  "scope": {"agent": "Risk", "context": "risk-modeling"},
  "applies_to": {"concept": "payment-history", "asset_pattern": "CC_%"},
  "condition": {
    "type": "schema_constraint",
    "requires_columns": ["status_code", "pmt_date"],
    "excludes_values": {"promo_flag": "true"},
    "min_temporal_coverage_months": 24
  },
  "weight": 1000,
  "provenance": {"domain": "risk", "extracted_by": "llm-v4", "reviewed": true}
}
```

**Factor Evaluation:**  
`φ_r(b₁) = 1` if:
- `status_code` and `pmt_date` exist in `b₁.asset.schema`
- `promo_flag` is filterable
- `asset.refresh_cycle` ≥ 24 months from current date  
Else `φ_r(b₁) = 0`.

**Weight Application:**  
`w_r = 1000` → hard constraint. If `φ_r(b₁)=0`, `P(b₁) → 0`. Binding eliminated.  
If `φ_r(b₁)=1`, contributes `0` to `log_confidence` (neutral baseline for hard rules).

**Soft Rule Example:**  
`r_soft`: "Prefer `BUREAU_CC_SCORES` over internal proxies when available." `w=0.6`.  
If binding lacks bureau data, `φ=0` → `log_confidence -= 0.6`. Confidence drops but binding survives.

### 4. Output to Analyst
```json
{
  "query_intent": "rank customers by credit-card default risk",
  "recommended_assets": [
    {
      "asset": "PAYMENT_HIST_CC_V3",
      "columns": ["cust_id", "pmt_date", "amt", "status_code"],
      "confidence": 0.91,
      "rule_trace": [
        {"rule_id": "r_def_cc_04", "satisfied": true, "weight": 1000},
        {"rule_id": "r_bureau_pref", "satisfied": false, "weight": 0.6, "impact": "-0.06"}
      ]
    },
    {
      "asset": "BUREAU_CC_SCORES",
      "columns": ["cust_id", "pd_12m", "bureau_vintage"],
      "confidence": 0.97,
      "rule_trace": [{"rule_id": "r_bureau_pref", "satisfied": true, "weight": 0.6, "impact": "+0.06"}]
    }
  ],
  "rejected_assets": [
    {"asset": "TXN_CC_LEGACY", "reason": "violates r_def_cc_04 (temporal coverage < 24m)", "confidence": 0}
  ]
}
```

### 5. Why This Works (TMS Invariant Alignment)
- **P1 Independence:** Rules constrain bindings, not schemas. Schema changes require no rule rewrite.
- **P2 Traceability:** `binding → rule_trace → asset/columns` is fully enumerable. No black-box recommendations.
- **P3 Perspectives:** Rules are scoped to `Risk` + `risk-modeling`. Marketing's same query evaluates different rule sets.
- **P4 Monotonicity:** Adding a rule never invalidates existing bindings. Only pruning or confidence adjustment occurs.
- **P5 Audit:** Every binding evaluation emits `(b_id, r_id, φ, w, timestamp)`. Compliance reports are aggregate queries.
- **P6 Federated:** Domains publish rules locally. Cross-domain conflicts surface when `context_scope` overlaps and factor graph weights clash.

### 6. Alternative Assessment
| Approach | Pros | Cons | Fit |
|----------|------|------|-----|
| **Pure TMS + LLM ranking** | Fast, flexible | Non-deterministic, unenforceable, hallucinates compliance | ❌ |
| **Drools/SHACL** | Strict, auditable | Fails on soft heuristics, requires separate engine, breaks TMS unity | ⚠️ |
| **Factor Graph (Unified)** | Hard/soft handled natively, traceable, matches existing stack | Requires weight calibration, initial predicate extraction | ✅ |

**Decision:** Unified factor graph over TMS bindings. Rules act as constraint potentials. Confidence scores replace binary yes/no. LLM extracts to JSON predicates. Postgres `pgvector` indexes rule text for lateral discovery. Factor graph solves. Audit trail emits automatically.

---

## User: Text2SQL Integration

> How would this then still help a text2sql engine? We improved recommendations. But rules still need to be interpreted

---

## Assistant: Response 4 — QCS: Query Constraint Spec for Deterministic SQL Compilation

### 1. Question Assumptions
- **Assumption:** Rules must be interpreted by an LLM at query time to generate SQL.  
  **Correction:** Interpretation is split. LLM extracts rules *offline* into predicates. At query time, the factor graph *evaluates* `φ_r(b)` over candidate bindings. The output is a deterministic **Query Constraint Spec**, not natural language. SQL generation becomes compilation, not interpretation.
- **Assumption:** Text2SQL needs rules to be "understood" contextually.  
  **Correction:** Text2SQL needs rules to be *applied* structurally. The factor graph resolves which constraints are mandatory, which are preferential, and which conflict. The SQL generator consumes a resolved spec, not raw rules.

### 2. Decoupled Pipeline
```
NL Intent → TMS Concept/Context → Candidate Bindings
                                      ↓
                              Factor Graph Evaluation
                                      ↓
                         Query Constraint Spec (QCS)
                                      ↓
                         Deterministic SQL Compiler
                                      ↓
                                 Executable SQL
```
The rule layer sits between binding selection and SQL generation. It transforms ambiguous business intent into a machine-compilable query skeleton.

### 3. Query Constraint Spec (Minimal JSON)
Derivable directly from factor graph outputs. Contains only what SQL requires.

```json
{
  "tables": ["PAYMENT_HIST_CC_V3"],
  "joins": [
    {"table": "BUREAU_CC_SCORES", "on": "cust_id", "type": "LEFT", "mandatory": false}
  ],
  "filters": [
    {"col": "promo_flag", "op": "!=", "val": "true", "weight": 1000},
    {"col": "pmt_date", "op": ">=", "val": "CURRENT_DATE - INTERVAL '24 months'", "weight": 1000}
  ],
  "projections": [
    {"col": "cust_id"},
    {"expr": "COALESCE(bureau_pd, internal_pd)", "alias": "default_risk", "weight": 0.6}
  ],
  "ordering": [{"col": "default_risk", "dir": "DESC"}],
  "metadata": {
    "confidence": 0.91,
    "context": "risk-modeling",
    "rule_trace": [{"rule_id": "r_def_cc_04", "φ": 1, "w": 1000}]
  }
}
```

### 4. Rule → SQL Compilation Map
| Factor Graph Output | SQL Translation | Logic |
|---------------------|-----------------|-------|
| `w → ∞`, `φ=1` (filter) | `WHERE col op val` | Mandatory inclusion |
| `w → ∞`, `φ=0` (filter) | Query blocked / `RAISE EXCEPTION` | Hard violation |
| `w ∈ (0,1)`, `φ=0` (filter) | `WHERE col op val OR fallback_col IS NOT NULL` | Soft exclusion |
| `w ∈ (0,1)`, join | `LEFT JOIN ...` + `COALESCE()` | Preferential data source |
| Conflicting rules | `/* CONFLICT: r_a vs r_b */` + highest-`w` path | Audit comment, deterministic tie-break |

Compiler is deterministic (SQLAlchemy/Jinja/AST). LLM is restricted to:
1. Parse NL → `(concepts, context)`
2. Convert validated QCS → SQL syntax (schema-aware, zero business logic)

### 5. Alternative Assessment
| Approach | Pros | Cons | Fit |
|----------|------|------|-----|
| **LLM interprets rules → SQL** | Fast to prototype | Non-deterministic, un-auditable, hallucinates compliance | ❌ |
| **Rule engine emits SQL** | Strict enforcement | Fragile to schema changes, no soft constraint handling, breaks TMS unity | ⚠️ |
| **QCS + Deterministic Compiler** | Separates semantics from syntax, fully auditable, handles hard/soft natively, compiles to any dialect | Requires QCS schema + compiler implementation | ✅ |

**Decision:** QCS compilation. It preserves TMS invariants, eliminates LLM business-logic hallucination, and turns rule interpretation into mathematical evaluation + deterministic code generation.

### 6. TMS Invariant Alignment
- **P1 Independence:** Rules constrain bindings → QCS. Schema changes require compiler update, not rule rewrite.
- **P2 Traceability:** `rule_trace` in QCS → SQL comments + execution metadata. Full bidirectional path: `SQL ← QCS ← bindings ← rules`.
- **P3 Perspectives:** `context` parameter selects rule subset. Same NL → different QCS for Risk vs Marketing.
- **P4 Monotonicity:** New rules extend possible QCS paths. Existing queries remain valid unless `w` crosses enforcement threshold.
- **P5 Audit Byproduct:** Every generated SQL carries `metadata.rule_trace` and `confidence`. Compliance reports query execution logs.
- **P6 Federated:** Domains publish rules locally. Factor graph resolves cross-domain conflicts at QCS generation. No global coordination.

### 7. Practical Next Step
1. Define QCS JSON Schema. Enforce via validator.
2. Build minimal compiler: QCS → Postgres SQL (AST-based, not string concatenation).
3. Run 50 historical NL queries through pipeline. Compare QCS output vs. expert-written SQL.
4. Measure: constraint satisfaction rate, hallucination elimination, trace completeness.
5. Iterate compiler dialect support + LLM prompt reduction (LLM only handles intent parsing + QCS→SQL syntax).

This moves rule interpretation out of the generative layer and into the constraint-evaluation layer. Text2SQL stops guessing business logic and starts compiling resolved specifications.

---

## User: Alignment Confirmation

> So this would fit with the previous discussion about using rules and factor graphs

---

## Assistant: Response 5 — Direct Mapping: TMS Formalism → Factor Graph

Yes. The factor-graph rule layer is the mathematical realization of TMS's formal contract. The paper defines the semantics; factor graphs enforce them.

### 1. Direct Mapping: TMS Formalism → Factor Graph
| TMS Construct | Factor Graph Equivalent | Function |
|---------------|-------------------------|----------|
| `binding b ∈ B` | Variable node `v_b` | Represents `(agent, asset, concept, context)` tuple |
| Governance/Heuristic rules | Factor nodes `φ_r(v)` | Evaluate constraint satisfaction over bindings |
| `confidence(b) ∈ {asserted, inferred, contested}` | Marginal probability `P(v_b | R)` | Continuous confidence from sum-product inference |
| `scope/context` activation | Factor masking `M_r(a,x)` | Rules only fire when binding matches `(agent, context)` |
| `valid_from/valid_to` | Temporal weight scaling `w_r(t)` | Soft-deactivates stale rules without deletion |

Joint distribution over bindings:
`P(B | R) ∝ exp( Σ_{r∈R} w_r · φ_r(b) )`
- `w_r → ∞` → hard governance constraint (blocks binding)
- `w_r ∈ ℝ` → heuristic guideline (adjusts confidence)

### 2. Invariant Satisfaction by Construction
| TMS Invariant | How Factor Graphs Satisfy It |
|---------------|------------------------------|
| **P1 Multi-level independence** | Factors constrain bindings, not schemas. Asset-level changes update `φ_r` inputs, not factor topology. |
| **P2 Bidirectional traceability** | Graph edges are explicit: `binding ↔ rule ↔ concept ↔ asset`. Queryable via standard traversal. |
| **P3 Perspective coexistence** | `M_r(a,x)` isolates rule evaluation per `(agent, context)`. Risk and Marketing evaluate disjoint factor subsets over the same assets. |
| **P4 Monotonicity** | Adding `r_new` extends the factor set. Existing bindings retain non-zero probability unless `w_new → ∞` and `φ_new=0`. Historical states remain queryable. |
| **P5 Audit as byproduct** | Max/sum-product evaluation natively emits `(b_id, r_id, φ, w, ∂logP/∂w)`. Compliance traces are inference logs, not manual documentation. |
| **P6 Federated evolution** | Domains publish local factors. Cross-boundary conflicts surface only when `(agent, context)` overlaps. No global recompilation required. |

### 3. Solves TMS's Core Failure Modes
- **Silent incompleteness:** Low marginal `P(b|R)` flags coverage gaps before query execution. Hard violations block; soft violations degrade confidence with traceable attribution.
- **Evolving intent:** As the analyst navigates concepts, the active `(agent, context)` window shifts. The factor graph re-evaluates bindings dynamically. No static YAML metric locks the interpretation.
- **Contract theater (§9):** Rules are machine-evaluated potentials. `φ_r(b)=0` with `w_r→∞` is a hard gate, not a documentation warning.

### 4. Engineering Convergence
TMS specifies *what* the semantic layer must guarantee. Factor graphs specify *how* to compute it efficiently:
1. Extract English → JSON predicates (`condition`, `weight`, `scope`)
2. Compile to factors over existing TMS bindings
3. Run max-product for valid binding selection → QCS for Text2SQL
4. Run sum-product for confidence scoring → UI/agent advisory layer
5. Emit inference traces → audit/governance store

No new engines. No schema coupling. The factor graph is the constraint layer that makes TMS bindings executable rather than merely cataloged.

---

## User: Clarification on SQL Generation Step

> earlier you showed this table:
> 2. Evaluation Pipeline
> [...]
> It seems to me that the SQL generation path, which is one step further, just adds to this approach by enriching the graph and adding a construction step. Is that right?

---

## Assistant: Response 6 — SQL Generation Is Compilation, Not Graph Enrichment

Not quite. SQL generation does **not** enrich the graph. It consumes the graph's evaluation output and compiles it. The distinction matters for architecture, latency, and TMS invariants.

### What Actually Flows Into SQL Generation
The factor graph emits a deterministic **Query Constraint Spec (QCS)**:
```
QCS = (valid_bindings, joins, filters, projections, confidence, rule_trace)
```
This is a machine-compilable contract, not a semantic query. The graph has already resolved meaning, applied constraints, and ranked candidates. SQL generation is pure compilation: `QCS → AST → dialect-specific SQL`.

### Why "Enriching the Graph" Is the Wrong Framing
- **Graph enrichment happens offline:** rule extraction, binding creation, schema indexing, weight calibration.
- **Query-time enrichment breaks P1** (multi-level reasoning independence) and destroys interactive latency.
- **SQL generation requires zero semantic resolution.** It translates structural constraints into syntax. No probabilistic inference, no concept navigation, no LLM business-logic guessing.

### Extended Pipeline (6 Steps)
| Step | Input | Output | Responsibility |
|------|-------|--------|----------------|
| 1. Concept Anchor | NL intent | `(C, X)` | LLM intent parser |
| 2. Candidate Generation | `(C, X)` | `B = {b₁…bₙ}` | TMS `interprets` lookup |
| 3. Rule Retrieval | `B, (agent, X)` | `R` | Postgres `scope`/`context` filter |
| 4. Constraint Evaluation | `B, R` | `{φ_r(b), w_r}` | Factor graph potentials |
| 5. Resolution | Potentials | `QCS` | Max/Sum-product → deterministic spec |
| 6. **SQL Compilation** | `QCS` | Executable SQL + audit comments | Deterministic AST compiler |

### Invariant Alignment
- **P1 Independence:** Schema evolution requires compiler updates, not graph or rule changes.
- **P2 Traceability:** `SQL ← QCS ← bindings ← rules ← graph` is fully enumerable. `rule_trace` embeds in SQL comments or execution metadata.
- **P5 Audit Byproduct:** Compilation emits `(sql_id, qcs_hash, rule_trace, timestamp)`. Compliance queries the log, not the analyst's notes.

### Bottom Line
SQL generation is a **downstream compilation step**, not a graph extension. The semantic topology resolves *what* and *why*; the compiler handles *how*. Keeping them separated preserves determinism, auditability, and TMS's core contract: meaning resolution and code generation occupy distinct, non-leaky layers.

---

## User: Request for QCS Detail

> can you elaborate on the structure and content of qcs

---

## Assistant: Response 7 — Query Constraint Spec (QCS) Canonical Schema

### Query Constraint Spec (QCS)
**Definition:** A deterministic, schema-agnostic compilation contract emitted after factor graph resolution. Contains only the structural elements required to generate SQL, annotated with constraint weights, confidence, and rule provenance. Excludes all semantic reasoning; the graph has already resolved meaning.

### 1. Canonical Schema (Typed)
```json
{
  "query_id": "uuid",
  "context": { "agent": "string", "context": "string", "intent": "string" },
  "tables": [ { "asset": "string", "role": "string", "confidence": "float" } ],
  "joins": [ {
    "type": "enum(INNER|LEFT)",
    "left_asset": "string", "left_col": "string",
    "right_asset": "string", "right_col": "string",
    "weight": "float"
  } ],
  "filters": [ {
    "asset": "string", "col": "string",
    "op": "enum(=|!=|>|<|>=|<=|IN|LIKE|BETWEEN)",
    "value": "string|number|array",
    "weight": "float",
    "fallback_expr": "string?"
  } ],
  "projections": [ {
    "asset": "string", "col_or_expr": "string",
    "alias": "string", "weight": "float"
  } ],
  "aggregations": [ { "asset": "string", "func": "string", "col": "string", "weight": "float" } ],
  "grouping": [ "string" ],
  "ordering": [ { "col_or_alias": "string", "dir": "ASC|DESC", "weight": "float" } ],
  "metadata": {
    "confidence": "float",
    "rule_trace": [ { "rule_id": "string", "weight": "float", "φ": 0|1 } ],
    "contested": [ { "rule_id": "string", "conflict_with": "string", "resolution": "string" } ]
  }
}
```

### 2. Compilation Mapping
| QCS Field | SQL Construct | Weight Threshold Logic |
|-----------|---------------|------------------------|
| `tables` | `FROM` / `WITH` | `w ≥ 0.1` → included. `w=0` → pruned by graph. |
| `joins.type` | `INNER` vs `LEFT JOIN` | `w ≥ 0.8` → `INNER`. `w ∈ [0.3, 0.8)` → `LEFT`. `w < 0.3` → omitted. |
| `filters` | `WHERE` / `COALESCE` | `w ≥ 10^3` → hard `WHERE`. `w ∈ (0, 10^3)` → `WHERE (col op val OR fallback_expr)`. `w ≤ 0` → omitted. |
| `projections` | `SELECT` | `w ≥ 0.2` → emitted. Lower weights flagged as optional metadata. |
| `aggregations` | `SUM/AVG/COUNT` | Hard if `w ≥ 10^3`. Soft if `w < 10^3` → wrapped in `CASE WHEN` or excluded. |
| `ordering` | `ORDER BY` | Descending weight priority. Ties broken by graph confidence. |

### 3. Hard vs Soft Resolution
Factor graph outputs `P(b|R) ∝ exp(Σ w_r φ_r(b))`. QCS discretizes this continuous distribution:
- **Hard constraints (`w_r → ∞`, `φ_r=1`):** Mandatory clauses. Violation blocks compilation (`RAISE EXCEPTION` or returns empty set with `contested` trace).
- **Soft constraints (`w_r ∈ ℝ`):** Preferential clauses. Compiler generates fallback paths (`COALESCE`, `LEFT JOIN`, conditional `WHERE`). Confidence decays multiplicatively: `C_QCS = Π (1 - ε_w)` for each unmet soft constraint.
- **Conflicts (`w_a > 0, w_b > 0, φ_a=1, φ_b=0`):** Graph selects max-probability path. Lower-weight rule recorded in `metadata.contested` with resolution rationale.

### 4. TMS Invariant Alignment
| Invariant | QCS Enforcement |
|-----------|-----------------|
| **P1 Independence** | References use `asset.role`, not physical column names. Schema changes require compiler update, not QCS rewrite. |
| **P2 Traceability** | `rule_trace` maps every SQL clause to `(rule_id, w, φ)`. Bidirectional: `SQL ← QCS ← bindings ← rules`. |
| **P3 Perspectives** | `context.agent` + `context.context` select disjoint rule subsets. Same intent → different QCS per domain. |
| **P4 Monotonicity** | New rules extend possible QCS paths. Existing specs remain valid unless `w` crosses hard threshold. |
| **P5 Audit** | `rule_trace` + `confidence` emitted per execution. Compliance queries execution log, not analyst notes. |
| **P6 Federated** | Domains publish local rules. Graph resolves cross-boundary conflicts at QCS generation. No global coordination. |

### 5. Practical Constraints
- **Determinism:** QCS is purely deterministic. LLM is restricted to intent parsing (`NL → concepts/context`) and syntax formatting (`QCS → SQL`). Zero business logic in generative layer.
- **Validation:** JSON Schema + custom validator rejects malformed specs before compilation. Fails fast, traces to violating rule.
- **Temporal Validity:** `valid_from/valid_to` from bindings propagate to `metadata`. Compiler excludes stale rules automatically.
- **Dialect Agnostic:** QCS maps to AST. Dialect adapters (Postgres, Snowflake, BigQuery) handle syntax translation without touching semantics.

**Bottom line:** QCS is the minimal, unified interface between probabilistic constraint resolution and deterministic code generation. It eliminates LLM business-logic hallucination, preserves full auditability, and compiles cleanly to any SQL dialect.

---

## User: Use Case Mapping & Gap Analysis

> How each use case maps to TMS + Rule Layer, with critical gaps identified after reviewing TMS.pdf

---

### Use Case Assessment

#### 1. Data Understanding

**TMS alone:** Maps ambiguous business terms → data assets via `interprets(agent, asset, concept, context) → binding`

**With rule layer:** Adds constraint validation and confidence scoring
- ✅ Better: Validated bindings instead of raw mappings
- ✅ Better: Explicit confidence scores surface ambiguity
- ✅ Better: Rule violations highlight data quality/gaps

**Example:** "customer revenue" maps to 3 assets. Rules eliminate 2 (hard constraints on freshness) and score the third at 0.87 confidence.

#### 2. Explaining

**TMS alone:** `interprets` provides bidirectional traceability (P2)

**With rule layer:** Adds *why* to the *what*
- ✅ Major enhancement: `rule_trace` shows exactly which constraints were satisfied/violated
- ✅ Major enhancement: Confidence scores are explainable (e.g., "low confidence due to missing temporal coverage")
- ✅ Preserved: Full traceability from SQL → QCS → bindings → rules

**Critical capability missing from baseline TMS:** TMS tells you *which* asset maps to a concept. The rule layer tells you *why* it's valid/invalid and *how much to trust it*.

#### 3. Research / Analysis

**TMS alone:** Supports semantic exploration via `neighbors()` and graph traversal

**With rule layer:** Adds discovery through constraints
- ✅ New capability: Find assets by constraint satisfaction (e.g., "show me all assets compliant with GDPR")
- ✅ New capability: Lateral discovery via pgvector similarity on rule text
- ✅ New capability: Identify gaps (low-confidence bindings signal missing data)

**Research workflow:** Analyst explores concepts → TMS finds candidate assets → rules validate/exclude → analyst sees why certain assets are unavailable → discovers new requirements or data sources.

#### 4. SQL Generation (as Side Effect)

**TMS alone:** Provides asset selection → separate Text2SQL needed

**With rule layer:** SQL becomes compilation output from resolved semantics
- ✅ Deterministic: QCS → SQL compiler (no LLM hallucination)
- ✅ Auditable: Every WHERE clause traces back to `(rule_id, φ, w)`
- ✅ Context-aware: Same NL query → different SQL for Risk vs Marketing

**This is the right framing:** SQL is a byproduct of semantic understanding + constraint resolution, not the primary goal.

---

### Critical Gaps Identified

After reviewing TMS.pdf, three major gaps exist in the factor-graph proposal as documented above:

#### Gap 1: Ignores TMS's Multi-Layer Architecture

TMS has four layers:
1. **Conceptual** — business glossary
2. **Ontological** — relationships between concepts
3. **Logical** — data models (relational, dimensional, etc.)
4. **Physical** — actual tables/views

The rule layer proposal above only addresses the **Physical** layer (asset selection). It doesn't explain how rules constrain:
- **Ontological relationships** (e.g., "customer revenue must derive from customer + transaction concepts")
- **Logical model choices** (e.g., "star schema preferred over snowflake for reporting")

#### Gap 2: Under-Specified `neighbors()` Function

TMS relies heavily on `neighbors(concept, level)` for semantic exploration. The proposal doesn't explain:
- How rules affect concept neighborhood traversal
- Whether low-confidence bindings are pruned from navigation
- How constraint violations impact graph exploration

**Important:** We already use factor graphs to determine scenario-based, ranked neighbors. So part of the foundation exists. The question is how to extend it to incorporate rule-aware traversal and multi-layer constraints.

#### Gap 3: Missing the "Inferred" Binding Mechanism

TMS has three confidence levels: `asserted`, `inferred`, `contested`. The proposal focuses on asserted rules but doesn't explain:
- How the factor graph produces *inferred* bindings (reasoning over multiple rules)
- How *contested* bindings are detected and resolved (the proposal mentions conflict detection but not the workflow)

---

### What Works vs. What Needs Extension

| Use Case | TMS Baseline | Rule Layer (As Proposed) | What's Missing |
|----------|-------------|-------------------------|----------------|
| Data Understanding | ✅ Semantic mappings | ✅ Constraint validation | Rules for logical/ontological layers |
| Explaining | ✅ Traceability | ✅✅ rule_trace + confidence | Connection to `neighbors()` traversal |
| Research | ✅ Concept exploration | ⚠️ Gap discovery | Rules for ontological constraints |
| SQL Generation | ❌ Not addressed | ✅ QCS compilation | Integration with `resolve()` output |

---

### Recommendations

#### 1. Extend Rule Scope to All TMS Layers

The rule schema should include a `layer` scope:

```json
{
  "scope": {
    "layer": "conceptual|ontological|logical|physical",
    "applies_to": { ... }
  }
}
```

**Example — Ontological rule:**
```json
{
  "rule_id": "r_ont_01",
  "scope": {"layer": "ontological", "domain": "risk"},
  "condition": {
    "type": "derivation_constraint",
    "requires": ["customer", "transaction"],
    "operator": "must_aggregate_to",
    "target": "customer_revenue"
  },
  "weight": 1000
}
```

**Example — Logical rule:**
```json
{
  "rule_id": "r_log_03",
  "scope": {"layer": "logical", "domain": "analytics"},
  "condition": {
    "type": "model_preference",
    "prefers": "star_schema",
    "over": ["snowflake", "3NF"],
    "when_context": "reporting"
  },
  "weight": 0.7
}
```

#### 2. Define Rule-Aware `neighbors()` Function

Since factor graphs already exist for ranked neighbors, extend rather than replace:

```
neighbors_with_rules(concept, level, agent, context) → [(neighbor_concept, confidence, rule_trace)]
```

- Filters out concepts with no valid bindings under current rules
- Returns confidence scores alongside neighbor relationships
- Low-confidence neighbors are *demoted* (not pruned — preserves P2 traceability)
- Hard-violation neighbors carry explicit `blocked: true` flag with rule attribution

**Implementation leverages existing foundation:**
The current factor-graph neighbor ranking already computes scenario-based scores. Rule evaluation adds an additional potential layer:

```
P(neighbor | rules, context) ∝ exp( Σ w_r · φ_r(neighbor_binding) )
```

Existing scenario weights and rule weights compose multiplicatively. No separate graph needed.

#### 3. Make Inferred Bindings Explicit

The factor graph should output three binding states derived from the inference topology:

| State | Definition | Detection |
|-------|-----------|-----------|
| **asserted** | Direct rule satisfaction: `φ_r(b)=1` for at least one explicit rule with `w_r → ∞` or direct LLM-extracted assertion | Single high-weight factor fires |
| **inferred** | No single rule asserts `b`, but `P(b | R)` is high due to composition of multiple satisfied soft rules | Sum-product marginal exceeds threshold, no dominating hard factor |
| **contested** | Two or more rules with similar weights produce conflicting `φ` values over the same binding | Variance in `∂logP/∂w_r` across rules exceeds threshold; or max-product has multiple near-equal modes |

**Workflow for contested bindings:**
1. Flag with `contested: true` + list conflicting `(rule_id, w, φ)`
2. Present to domain owner for review
3. Resolution: adjust `weight`, set `valid_to`, or add superseding rule
4. Never delete — monotonicity preserved (P4)

#### 4. Connect to Existing TMS API

The proposal must explicitly map to TMS functions:

```
resolve(agent, concepts, context)
  → candidate_bindings              // TMS interprets()
  → factor_graph_validation          // rule potentials φ_r(b)
  → ranked_filtered_bindings         // P(b|R) with rule_trace
  → QCS                              // Query Constraint Spec
  → SQL                              // deterministic compilation
```

And for exploration:

```
neighbors(concept, level, agent, context)
  → candidate_neighbor_bindings      // TMS graph traversal
  → rule_aware_scoring               // compose scenario weights + rule potentials
  → ranked_neighbors_with_confidence // (concept, confidence, rule_trace)
```

---

### Revised Architecture Summary

```
┌─────────────────────────────────────────────────────────┐
│                    NL User Intent                        │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  LLM Intent Parser → (concepts, context, agent)        │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  TMS interprets() → Candidate Bindings (all 4 layers)   │
│    Conceptual: concept anchors                            │
│    Ontological: relationship constraints                  │
│    Logical: model/structure constraints                   │
│    Physical: asset/table constraints                      │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  Factor Graph Evaluation                                 │
│    φ_r(b) per layer: conceptual, ontological, logical,   │
│    physical                                               │
│    Compose: scenario_weights × rule_weights               │
│    Output: P(b|R), binding_state, rule_trace              │
└────────────────────┬────────────────────────────────────┘
                     │
            ┌────────┴────────┐
            ▼                 ▼
┌──────────────────┐  ┌──────────────────────────────────┐
│  resolve() path  │  │  neighbors() path                 │
│  → QCS           │  │  → ranked neighbors with          │
│  → SQL compile   │  │    confidence + rule_trace        │
└──────────────────┘  └──────────────────────────────────┘
```

### Final Verdict

**Will it work?** Yes, but the original proposal is physical-layer centric and needs extension to fully support TMS's multi-layer architecture.

| Use Case | Readiness |
|----------|-----------|
| Data Understanding | ✅ Works well immediately |
| Explaining | ✅ Major enhancement via rule_trace |
| Research | ⚠️ Works for physical assets; needs extension for ontological discovery |
| SQL Generation | ✅ Strong approach as byproduct |

**Critical next step:** Extend the rule schema to support constraints on relationships between concepts (ontological layer), not just asset selection (physical layer). Define rule-aware `neighbors()` that composes existing scenario-based factor graphs with rule potentials. Make `asserted/inferred/contested` binding states explicit in the inference output.

---

## Critical Review & Revised Design

> Follow-up analysis incorporating user feedback and critical reassessment of the original proposal. The original TMS design is already mostly implemented and works remarkably well. This section identifies where the earlier proposal is fragile, where it's over-engineered, and what needs to change.

---

### What Holds Up

| Element | Assessment |
|---------|-----------|
| Multi-layer descent (conceptual → ontological → logical → physical) | **Proven in practice.** This is the core asset. Pure vector search can't replicate it. |
| Factor graphs for ranked neighbors | **Working infrastructure.** The natural extension point for rule potentials. |
| QCS → SQL compiler | **Architecturally sound.** Deterministic AST compilation separates semantics from syntax correctly. LLM can propose or double-check, but SQL generation is a corollary, not a core function. |
| Unified hard/soft constraint layer | **Mathematically correct.** Weight scaling (`w → ∞` vs `w ∈ ℝ`) eliminates dual-engine fragmentation. |

### What Was Fragile or Wrong in the Original Proposal

#### 1. The LLM Bypass Problem — This Is the Real Risk

**Observation:** LLMs prefer to interpret data, names, and patterns directly rather than calling `interprets()` or `resolve()`.

This isn't a prompting failure. It's a **fundamental incentive mismatch**. LLMs are trained to be maximally helpful from context. If they can see a table called `PAYMENT_HIST_CC_V3` and a column called `status_code`, they'll pattern-match. Calling an external function adds latency, complexity, and requires the LLM to admit uncertainty it doesn't feel.

**Consequence:** Adding a rule layer *on top of a function the LLM already ignores* compounds the problem. You don't get rule-validated bindings if the LLM never calls `resolve()` in the first place.

**Revised approach — Graph-RAG context injection:**

Don't expect the LLM to call TMS functions. Instead, use TMS to **pre-compute context** that gets injected into the LLM's prompt. The LLM doesn't "call" TMS — TMS *shapes what the LLM sees*. This works *with* the LLM's pattern-matching instinct, not against it.

```
User query → TMS resolves (no LLM) → ranked assets + rule_trace →
  formatted as "knowledge context" in prompt →
  LLM generates SQL using that context (not guessing from table names)
```

The LLM thinks it's just being helpful with context. The context is TMS-resolved. Same output, completely different reliability.

**Multi-step graph-RAG:** For complex queries, the LLM can iteratively refine its concept anchors. Each step triggers a TMS resolution, which feeds back into the next prompt. This is not function calling — it's retrieval-augmented reasoning over a structured semantic layer.

```
Step 1: "rank customers by credit-card default risk"
  → TMS resolves: concepts = {customer, credit-card, payment-history, default-risk}
  → returns validated assets + rule_trace
  → LLM sees: "Use PAYMENT_HIST_CC_V3 (confidence 0.91, columns: ...)"

Step 2 (if needed): LLM realizes it needs bureau data
  → TMS resolves: concept = bureau-score, context = risk-modeling
  → returns BUREAU_CC_SCORES with join conditions
  → LLM sees: "BUREAU_CC_SCORES available, join on cust_id (LEFT JOIN, weight 0.6)"

Step 3: LLM generates SQL from compiled QCS
```

#### 2. Multi-Layer Rules: Not Premature, but Differentiated by Value

**Original proposal's mistake:** Framed multi-layer rules as a binary question (build all four or just physical). This was wrong.

**Corrected view:** Rules add different amounts of value at different layers. The layer determines the *type* of constraint, not its importance.

| Layer | Rule Type | Example | Value |
|-------|-----------|---------|-------|
| **Physical** | Schema, freshness, access, temporal coverage | "This batch table is updated only weekly" | **High** — immediate operational impact, easy to extract |
| **Ontological** | Domain coverage, derivation constraints, relationship validity | "Lending covers auto, mortgage, personal — but not credit cards" | **High** — disambiguates concept mappings that physical rules can't touch |
| **Logical** | Model preferences, structural constraints | "Star schema preferred over snowflake for reporting" | **Medium** — architectural guidance, but belongs in configuration more than factor graph |
| **Conceptual** | Glossary governance, term equivalence | "'Revenue' means gross, not net, in Finance context" | **Medium** — important but overlaps with existing concept anchors |

**Revised priority:**
1. Start with **physical** and **ontological** rules in parallel. Physical rules give immediate operational wins. Ontological rules handle the disambiguation that physical rules can't touch. These two layers are complementary, not sequential.
2. Add **logical** rules later — they're useful but lower urgency, and the factor graph isn't the right home for architectural preferences.
3. **Conceptual** rules are already partially handled by TMS's existing concept anchoring. Formalize only where ambiguity persists.

**The lending example matters:** "Lending covers auto, mortgage, personal but not credit cards" is a domain coverage rule. If this lives only in the physical layer (attached to specific tables), it misses the point — it's a statement about *what the lending concept means*, which affects every downstream mapping. This rule belongs in the ontological or conceptual layer, scoped to the lending domain.

#### 3. Weight Calibration Is an Operational Challenge, Not a Feature

The proposal described automatic weight tuning: "frequent overrides → w decreases; silent acceptance → w increases." This sounds elegant. In practice:

- Who defines "frequent"? What's the baseline?
- Silent acceptance doesn't mean the rule is right — it means nobody noticed.
- Weight decay without governance creates silent drift. A compliance rule (`w=1000`) could erode to a suggestion (`w=0.3`) over 6 months.

**Revised approach:**
- Weights are set **manually by domain owners** at extraction time.
- Usage patterns generate **signals** (not automatic adjustments). A periodic review correlates signals with weights and *suggests* changes.
- Domain owners approve or reject. Weights are configuration, not learning rates.

#### 4. Contested Binding Workflow Needs Auto-Resolution

The proposal: flag contested bindings, present to domain owner, resolve by adjusting weight or validity.

**What will actually happen:** Domain owners are busy. Contested bindings pile up. The review queue becomes a graveyard.

**Revised approach:**
- **Auto-resolve using weight differential.** If `w_A > 2× w_B`, pick A and log the override.
- **Escalate only when weights are genuinely close** (within 20%).
- **Make escalation actionable** — not a queue, but a notification with a one-click accept/reject.
- If nobody responds within a configurable window, the system retains its auto-resolution and flags it as `unreviewed_contest` (not `contested`).

#### 5. `neighbors()` Policy: Show All, Sort by Composite Score

When a user navigates from "customer" to its neighbors, should they see all neighbors (with confidence scores) or only rule-compliant neighbors?

- Show all → noise, analysts ignore scores
- Show only compliant → loses discovery value, hides gaps

**Policy:** Show all neighbors, but sort by composite score:

```
composite_score(neighbor) = scenario_weight(neighbor) × rule_confidence(neighbor_binding)
```

Hard-violation neighbors appear at the bottom with a visible blocked marker (`⛔` + rule attribution). This preserves traceability (P2) while guiding attention.

Since factor graphs already compute scenario-based neighbor rankings, adding rule potentials is a multiplicative composition — no separate graph needed.

---

### What's Still Missing: Metrics

The entire proposal — original and revised — lacks a definition of what "better" means. Without baselines and targets, this is architectural speculation.

**Required before significant investment:**

1. **Current error rates** from the existing TMS:
   - Wrong bindings selected (analyst had to correct)
   - Missed assets (analyst knew a better table existed but TMS didn't surface it)
   - SQL generation errors (if applicable)

2. **Rule-layer targets:**
   - "Reduce wrong bindings by X%"
   - "Reduce time-to-correct-asset by Y minutes per query"
   - "Surface Z% of data quality gaps that are currently silent"

3. **Shadow mode evaluation:**
   Run the rule layer in parallel for 2–4 weeks. Compare its recommendations to what the current system produces. Measure:
   - Divergence rate (how often does the rule layer change the recommendation?)
   - Correctness of changes (were the rule-layer changes right?)
   - False positive rate (did rules block valid bindings?)

4. **Feedback loop design:**
   - Explicit: analyst flags ("this was wrong/right") at the UI level
   - Implicit: which assets the analyst actually used in their final query
   - Periodic review: correlate feedback with rule weights, suggest adjustments to domain owners

---

### Revised Assessment Summary

| Dimension | Original Proposal | Revised Assessment |
|-----------|------------------|-------------------|
| Core TMS architecture | ✅ Proven | ✅ Proven. Multi-layer descent works. Keep building. |
| Factor graph for neighbors | ✅ Working | ✅ Working. Extend with rule potentials (multiplicative composition). |
| Rule layer on physical bindings | ✅ High value | ✅ High value. Start immediately. |
| Rule layer on ontological bindings | ⚠️ Premature | ✅ **High value in parallel.** Domain coverage rules belong here. Don't defer. |
| Rule layer on logical/conceptual | ✅ Include | ⚠️ Defer. Partially handled by existing TMS. Add only when ambiguity demands it. |
| QCS → SQL compiler | ✅ Sound | ✅ Sound. SQL generation is a corollary. LLM proposes/double-checks, AST compiles. |
| LLM function calling | Implicit assumption | ❌ **Abandon.** Use graph-RAG context injection instead. |
| Automatic weight tuning | Proposed | ❌ **Abandon.** Manual weights + usage signals + periodic review. |
| Contested binding workflow | Manual review | ⚠️ Auto-resolve with weight differential. Escalate only close contests. |
| neighbors() policy | Under-specified | ✅ Show all, sort by composite score. Hard violations at bottom with marker. |
| Metrics & measurement | ❌ Missing | ❌ **Still missing.** Define baselines, targets, and shadow mode before building. |

---

### Implementation Path (Revised)

| Phase | Scope | Success Criterion |
|-------|-------|-------------------|
| **Phase 0: Baselines** | Measure current TMS error rates (wrong bindings, missed assets, SQL errors) | Numbers exist, even if rough |
| **Phase 1: Physical Rules** | Extract 50 physical-layer rules. Build factor graph evaluation. Integrate with `resolve()` pipeline. | Rule-layer recommendations diverge from baseline in >20% of cases; >80% of divergences are correct |
| **Phase 2: Ontological Rules** | Extract 20–30 domain coverage / derivation rules. Compose with physical rules in factor graph. | Ontological rules disambiguate ≥3 concept mappings that physical rules couldn't resolve |
| **Phase 3: Graph-RAG Integration** | Replace LLM function calling with TMS context injection. Multi-step retrieval for complex queries. | LLM generates SQL using TMS-provided context ≥90% of the time (measured by prompt analysis) |
| **Phase 4: Rule-Aware Neighbors** | Extend existing factor-graph neighbor ranking with rule potentials. Composite scoring. | Analysts spend less time exploring dead-end neighbors; hard violations are visibly attributed |
| **Phase 5: Shadow Mode & Feedback** | Run full pipeline in parallel. Collect explicit + implicit feedback. | Feedback correlates with rule weights; weight adjustment suggestions are actionable |

**What not to build yet:**
- Logical/conceptual rule schemas
- Automatic weight tuning
- Manual contested-binding review queues
- Separate Text2SQL engine (QCS compiler is sufficient)

---

## User: Final Confirmation Request

> can I have a complete copy of this entire dialog as a markdown file?

---

*This document is the complete transcript, formatted for archival or sharing purposes. All mathematical notation, code blocks, tables, and TMS references are preserved as originally presented.*