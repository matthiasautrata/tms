# Filling the Logical-Model Gap: Process Specification

**Scope.** Infer the logical layer of the meaning-edges graph (vocab ↔ taxonomy ↔ ontology ↔ **logical** ↔ physical) such that the graph is consistent, every physical column is accounted for, and the result compiles — via existing LinkML machinery — into the already-defined result schema. The process is a build system, not a migration: it re-runs on change and converges to a fixpoint.

**Prime invariants** (hold at every fixpoint):

- **I1 Commutativity.** Any pre-existing direct edge `physical → onto/vocab` agrees with the derived path `physical → logical → onto`.
- **I2 Total coverage.** Every physical column is mapped to exactly one logical slot **or** carries an explicit `excluded(reason)` decision.
- **I3 Pattern integrity.** Ontology design patterns expand all-or-nothing; no partial instantiations.
- **I4 Provenance.** Every accepted edge traces to generator(s) and/or a human decision with premise hash.
- **I5 Schema conformance.** The compiled LinkML validates against the result schema.

---

## Data structures (fact schema)

All phases read/write one relational store, solver-compatible from day one:

| Relation | Content |
|---|---|
| `candidate(edge, generator, confidence, evidence)` | proposed logical nodes/edges; generators only ever append here |
| `decision(id, question_ref, answer, premises_hash, scope)` | human answers; keyed on stable URIs/FQNs; scope = instance or pattern |
| `accepted(edge, provenance, assurance)` | reconciler output; the logical model *is* this set; assurance = verified \| unverified |
| `conflict(id, type, edges, question, rank)` | reconciler + validator output; the HITL queue |
| `pattern_template(id, match_cond, expansion, attachment_rules)` | ontology design patterns (Phase 0) |

Edges use stable identifiers only (concept URIs, ontology IRIs, physical FQNs) so decisions survive re-runs.

**Execution environment & access tiers.** The store and all internal computation run in Postgres and/or in-memory code (optionally mnesticdb if it proves useful). **Data access is a bonus, not the rule.** Every data-dependent function declares its minimum tier and its T0 degradation:

- **T0 — metadata only** (always assumed): descriptions, classifications, meaning-edges, declared constraints (PK/FK/unique/not-null), existing profiling artifacts, and **usage metadata** — query logs, existing views, dbt/BI semantic-model definitions.
- **T1 — sample access**: sampled rows per table.
- **T2 — warehouse queries**: live aggregation.

**Governing rule: the pipeline must reach fixpoint at T0.** T1/T2, when available, *verify* — they never gate. Consequence: `accepted` edges carry an **assurance** flag (`verified` | `unverified`); edges whose supporting checks need a higher tier than available are accepted `unverified` and enter the verification backlog (Phase 6).

---

## Phase 0 — Foundations (once, then maintained)

### 0.1 Input inventory
`inventory() → catalog`
Physical: columns, descriptions, classifications, join keys, profiling stats. Semantic: taxonomy (SKOS), ontology, vocabulary, existing meaning-edges. **Gate:** every column has ≥1 classification edge or is flagged.

### 0.2 Concept-role partition
`classify_concept_role(concept) → thing | dependent_thing | classifier | ambiguous`
Three roles, not two — the binary partition forces a large middle band into the wrong bucket:

- **thing** — standalone entity candidate → routed to G1/G2 as class candidate.
- **dependent_thing** — thing-like structure but existentially qualified by a host (measurement-of-subject, role-of-party, address-of-location). Has its own slots (so not a classifier) but no independent identity (so not a standalone class). → Routed to G2 with a **mandatory attachment**: instantiation without a resolved host is a conflict, never a free-floating class.
- **classifier** — metric, indicator, value, enumeration, … → types slots, never spawns entities.

Expect the dependent band to be large: a 700-column customer table typically carries 50–100 measurement/score/status/flag columns whose concepts sit here.
Heuristics (statistical homogeneity, join-key participation) are priors only — both are sample- and naming-sensitive; a single incidental JOIN must not promote a measurement to a thing. Ontology signals outrank data heuristics here. LLM assists on names/descriptions.
**HITL-0a:** ambiguous cases ("is `riskScore` a thing, a dependent measurement, or a classifier?"). Answered per concept; boundary volume is moderate, front-loaded.

### 0.3 Pattern template library
`author_templates(ontology) → pattern_template[]`
One template per ontology design pattern in use — role (party/party-role), measurement, qualified relation, enumeration/value-set, locator/address, temporal validity, …
Each template: **match condition** (what a concept must look like), **expansion** (logical classes/slots it produces), **attachment rules** (where dependent concepts hang — e.g. does `customerAddress` attach to Party or to PartyRole?).
**Gate:** no template is approved until it has been instantiated against ≥1 real concept from the catalog and the expansion reviewed — templates validated only in the abstract fail on first contact.
**HITL-0b:** templates are human-authored and approved. This is the highest-leverage manual work in the whole process; there are few templates and they are reused everywhere.

### 0.4 Classifier compilation
`compile_classifiers(classifier_concepts, vocab) → slot_annotations, enums`
Enumeration concepts → LinkML enums with permissible values bound to vocab terms. Metric/indicator → slot-level annotations (or measurement-pattern instantiation if the ontology models observations). Fully automatic; conflicts route to the queue.

**Exit criterion:** concept roles partitioned, templates approved, classifiers compiled.

---

## Phase 1 — Candidate generation

Four generators run **independently** — no generator sees another's output; agreement is measured later, so independence is what makes agreement meaningful. Each emits candidates with confidence and evidence.

### G1 Taxonomy projection
`project_taxonomy(thing_concepts, meaning_edges) → candidates`
Each thing-concept with attached columns → candidate logical class (name, grouping). `skos:broader` → *unresolved* specialization candidate (is_a XOR role — flagged, not decided). `skos:related` → attachment candidate.
Contributes: groupings, names, hierarchy hints. **Never structure** — the taxonomy speaks vernacular.
**Input set is `{thing}` only.** Dependent_things are structural by nature and covered by G2 (attachment) and G3 (evidence); G1's silence on them is intentional, not a missing signal — agreement measurement for dependent_things is G2×G3 only.

### G2 Ontology pattern instantiation
`match_patterns(thing_concepts, ontology, templates) → matches`
`expand_pattern(match) → candidates`
LLM matches concepts to templates (e.g. `customer` → role pattern → `Party + PartyRole[customer]`); expansion is deterministic from the template. Attachment of dependent concepts follows the template's attachment rules.
**Evidence required:** every match must cite its grounds from column metadata (e.g. "`customer_type`, `customer_status`, `customer_tier` are classifier-typed → role pattern") **and a negative control**: which template(s) were considered and rejected, with reason. The negative control forces the LLM to weigh alternatives instead of pattern-matching to the first plausible template — the guard against systematic template bias. A match missing either part is auto-demoted to conflict. This is the highest-risk LLM call in the pipeline — the match choice determines entire entity structure — so the reviewer must be able to see *why* without re-deriving it.
**Default host resolution (no template match).** Requires T1: a dependent_thing matching no template attaches to the unique thing-concept whose columns are non-null in every sampled row where the dependent_thing is populated. Exactly one candidate → provisional attachment (demotable by later evidence); zero or >1 → conflict. At T0, co-use affinity may substitute if a unique host emerges from usage metadata (attachment marked `unverified`); otherwise → conflict queue directly.
Contributes: **structure**. The ontology is load-bearing; where G2 and G1 disagree on structure, G2 outranks (see R1).
Low-confidence matches → conflict queue, not silent defaults.

### G3 Evidence profiler — tiered, runs at the highest available tier
The independent auditor. Its defining property is not *data* but *decorrelation from the taxonomy* — so it must have a mode at every tier, and its T0 mode is what makes "runs unconditionally" survivable when data access is absent.

**T0 mode — constraints + usage metadata** (always runs).
`profile_usage(catalog, query_logs, semantic_models) → co_use_affinity, declared_keys, declared_fks`
Declared constraints give keys and FKs directly. Query logs, existing view definitions, and dbt/BI models reveal how columns are *actually* joined, grouped, and selected together — co-use is an affinity signal decorrelated from the taxonomy, hence still an audit. Cross-group co-use that contradicts classification edges → grouping conflicts, same as data affinity would.
Limits stated honestly: co-use reflects consumption habits, not dependency structure; FDs and cardinalities are unobtainable at T0 — those claims are emitted from declared constraints/ontology only and marked `unverified`.

**T1 mode — sample profiling** (when a sample exists). Two passes; circularity note applies — the auditor must not be scoped by the classification edges it audits:

- **Pass A — global, classification-free.** `global_affinity(sample) → affinity_matrix, deferred_columns`. Pairwise null-co-occurrence over *all* columns: rows × 700 boolean null-indicator matrix, affinity = BᵀB — one BLAS multiply in memory or the equivalent Postgres aggregation. A ~100K-row sample reproduces column-level affinity structure. Sparsely populated columns fall below a non-null threshold → flagged `deferred`, handled in Pass B with targeted oversampling rather than noise-clustered.
- **Pass B — per-group refinement.** `profile_group(columns, affinity_prior) → fds, null_clusters, keys`; `estimate_cardinality(join_keys) → cardinalities`. FD discovery (HyFD) scoped per candidate group, seeded by Pass A.

**T2 mode — warehouse queries** (exceptional): targeted verification queries only, driven by the verification backlog — never exploratory scans.

Contributes: split/merge evidence, key candidates, cardinalities (T1+), co-use affinity and declared structure (T0). Each fact carries its tier; higher-tier evidence supersedes and verifies lower-tier assertions.

### G4 LLM slot assignment
`assign_slots(columns, candidate_classes) → candidates`
Column → (class, slot) using descriptions + classifier-concepts, with confidence. Sub-threshold assignments → queue.

**Exit criterion:** every generator has run; every column appears in ≥1 candidate or in the unassigned list.

---

## Phase 2 — Reconciliation

### R1 Deterministic reconciler (default)
`reconcile(candidates, decisions) → accepted, conflicts`
Selects a consistent subset under hard constraints (I1–I3, one class per thing-concept, one slot per column) with explicit priority:

```
decision > pattern (G2) > taxonomy (G1) > data (G3) > LLM (G4)
```

**Same-generator ties** (e.g. two G2 template matches for one concept) need a secondary order or the reconciler is not a function:

1. confidence descending, **iff** margin > δ_g — a 0.71-vs-0.69 match is a coin flip, not a decision. Margins are only ever compared *within* one generator, so cross-generator calibration never arises; δ is nonetheless per-generator (δ_g), since score distributions differ. Evidence-source count is deliberately *not* primary: counts are small integers and tie constantly;
2. margin ≤ δ_g, or no confidence available: evidence-source count descending;
3. still tied → conflict queue. Never an arbitrary pick on structural choices; determinism comes from explicit rules only.

Remaining sub-threshold confidence and hard-constraint violations that priority cannot resolve → `conflict` rows with a generated question.

### R2 Solver escalation (automatic trigger)
**Trigger:** cycle detection, checked mechanically every pass (see Phase 6) — the symptom of non-local interaction (pattern expansions rippling into attachments and triangles). Resolution-order sensitivity found in testing triggers it too.
**Action:** swap R1 for an ASP solver (clingo): hard constraints = I1–I3, weak constraints = the priority order + agreement maximization. The fact schema is already solver-shaped; only the reconciler component changes. **HITL-R2** approves the swap; detection is automatic.

### Conflict taxonomy (drives question generation)

| Type | Generated question | Answer scope |
|---|---|---|
| `broader` ambiguity | is_a or role? | **per pattern** (answer once, apply everywhere) |
| pattern-match ambiguity | which template, or none? | per concept |
| attachment ambiguity | dependent concept → which expansion node? | per pattern |
| cardinality contradiction | data says M:N, ontology property says 1:N — which is wrong? (raisable only at T1+; at T0 cardinalities come from declared constraints/ontology and stay `unverified`) | per property |
| non-commuting triangle (I1) | which edge is stale? | per edge |
| grouping conflict | tags group, data splits: one entity with optional aspects, or two? | per group |
| unmapped column (I2) | classify, or exclude with reason? | per column |
| unrealized concept | out of scope? | per concept |
| overloaded/polymorphic column | always manual — split rule? | per column |

---

## Phase 3 — Validation

Validators run on `accepted`; violations **demote** edges back to `conflict`. Each validator declares its minimum tier; below it, the checked claims stay `unverified` and join the verification backlog — a fixpoint is reachable on the T0 rows alone.

| Validator | Tier | Check | Invariant |
|---|---|---|---|
| `validate_triangles` | T0 | derived path ≡ pre-existing direct edges (SQL assertion over edge store) | I1 |
| `validate_coverage` | T0 | columns totally mapped or excluded; in-scope concepts realized or waived | I2 |
| `validate_patterns` | T0 | no partial expansions | I3 |
| `validate_schema` | T0 | compiled LinkML validates against result schema (existing machinery) | I5 |
| `validate_lossless_structural` | T0 | dry-compiled views partition the columns, keys propagate well-formed, and the join expression syntactically reconstructs the table schema — algebraic losslessness, provable from metadata | I2 |
| `validate_data` | T1 | keys unique on sample; implied FDs hold; asserted cardinalities match join stats | — |
| `validate_lossless_empirical` | T1 | join of dry-compiled views over propagated keys ≡ original table modulo excluded columns, executed on the sample — verifies the *population predicates* that the structural check must take on faith | I2 |

`compile_views` is a pure function of `accepted`, so dry-compiling in Phase 3 costs nothing and preserves validate-before-fixpoint; Phase 5 re-runs the tier-available checks as the final gate.

---

## Phase 4 — Human resolution (the HITL core)

`rank_questions(conflicts) → queue` — ranked by **impact** (count of columns/edges blocked downstream), **batched by pattern**: one answer to "role-style broader concepts → slots" resolves every instance; per-instance questions only where patterns genuinely differ.

`record_decision(question, answer, premises) → decision`
Every answer stores its premises (the facts it depended on) as a hash. Decisions outrank all generators and persist across runs.

### Consolidated HITL points

| ID | Phase | Intervention | Frequency |
|---|---|---|---|
| HITL-0a | 0.2 | thing / dependent_thing / classifier boundary cases | several dozen on first run (the dependent band is large); shrinks rapidly as patterns stabilize |
| HITL-0b | 0.3 | author/approve pattern templates | once per pattern; highest leverage |
| HITL-Q | 4 | conflict queue (table above) | per iteration, shrinking |
| HITL-D | 5.3 | review fixpoint diff | per iteration |
| HITL-R2 | 2 | approve solver escalation | at most once |

Expected shape: a 700-column OBT yields ~15–30 logical entities; the queue reduces 700 column-level decisions to a few dozen judgment calls, front-loaded in early iterations.

---

## Phase 5 — Compilation

All artifacts are **derived**; nothing downstream is hand-edited (single source of truth = edge store).

1. `compile_linkml(accepted) → model` — classes/slots with `class_uri`/`slot_uri` from onto edges, enums from Phase 0.4; validated per I5 by existing machinery.
2. `compile_views(accepted) → SQL views` — the physical→logical mapping as intensional views on Databricks/Snowflake; zero data movement. Three semantics are part of the contract, not implementation detail:
   - **Key propagation.** Each logical entity's key derives from the physical key plus a **population predicate**: an entity instance exists for a row iff its key columns and its non-null block criteria are met. Optional-aspect entities (sparse sub-blocks) filter by population; they do not emit all-NULL ghost instances.
   - **Losslessness.** The join of all views over propagated keys must reproduce the original table modulo explicitly excluded columns. This is a *testable requirement*, checked by `validate_lossless` (Phase 3), not an aspiration.
   - **Read-only.** Views that split one physical row across N logical entities are not updatable on either platform. The write path stays physical; declaring this explicitly prevents downstream consumers from designing against update-through-view.
3. `diff(fixpoint_n, fixpoint_n−1) → change set` — the change-review artifact (**HITL-D**).

---

## Phase 6 — Iteration & lifecycle

### The loop

```
        ┌──────────────────────────────────────────────┐
        ▼                                              │
  [1] generate  →  [2] reconcile  →  [3] validate      │
                        │                  │           │
                        └── conflicts ─────┘           │
                                 │                     │
                        [4] human queue ── decisions ──┤
                                                       │
  fixpoint? ──no──────────────────────────────────────-┘
     │yes
  [5] compile → LinkML + views + diff
```

**Fixpoint:** no new conflicts **and** accepted set stable across a full pass.

**Convergence guard.** Stability alone doesn't rule out cycles (invalidate → regenerate → same conflict → resolve → same invalidation → …). Hash the full state each pass — `(accepted, conflicts, decisions-with-premise-hashes)`, where invalidated decisions remain as **tombstones**. Including premise hashes in the state means a legitimate re-opening (premise changed → decision invalidated → conflict reappears) can never collide with the earlier state — the tombstone differs. A hash collision therefore *implies* unchanged premises: true oscillation → auto-trigger R2. Deliberately *not* a monotonicity requirement: the accepted set legitimately shrinks when invalidation retracts edges — retraction is a feature, oscillation is the bug.

### Re-run triggers
Metadata change (new/re-tagged columns, new tables), ontology or template revision, taxonomy edit, **decision invalidation** (on every run, `invalidate_decisions(changed_premises)` re-opens any decision whose premise hash no longer matches), and **access upgrade**: when T1/T2 access materializes for a table, the **verification backlog** — all `unverified` accepted edges touching it — is checked at the new tier. Passes flip assurance to `verified`; failures demote to conflicts through the normal loop. Verification status is a premise like any other, so this rides the existing invalidation machinery; no separate mechanism.

### Governance
The decision log is the audit trail; the per-run diff is the review unit; every entity boundary in the logical model is justified by ≥2 agreeing generators or an explicit recorded decision. Where the tier makes a second signal unavailable, single-source edges are accepted `unverified` — and the highest-impact ones are surfaced to the question queue proactively rather than waiting for data that may never come. Additionally at T0: a **spot-check sample** of N random accepted edges per iteration goes to human review, replacing the audit coverage that data validation would have provided.

---

## Failure modes & mitigations

| Risk | Mitigation |
|---|---|
| Taxonomy errors propagate silently (wrong tag → clean-looking wrong model) | G3 runs unconditionally *at some tier*: data affinity (T1+) or co-use/constraint audit (T0); grouping conflicts surface to queue |
| T0-only operation: semantic signals share error modes; correlated mistakes are undetectable | assurance flags + verification backlog; proactive queueing of high-impact single-source edges; per-iteration human spot-check sample |
| Template gaps (concept matches no pattern) | explicit `no-match` conflict, never a silent default class |
| G2 mismatch — wrong pattern chosen, whole structure wrong | mandatory evidence strings + template smoke-test gate (0.3) + thin-margin ties → queue |
| LLM confabulated assignments | confidence thresholds + G3 cross-check + I1 triangles |
| Decision rot as things change | premise hashes + auto-invalidation (Phase 6) |
| Reconciler order-dependence | R2 escalation to ASP; fact schema solver-ready from day one |
| Queue overwhelm in iteration 1 | impact ranking + pattern-scoped batching |
