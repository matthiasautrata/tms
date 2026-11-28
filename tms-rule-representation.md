# TMS: Representing Rules About Data

Design sketch. Covers how analyst statements about which data to use — and how, when, and with what exceptions — are captured, persisted, resolved, and explained.

Status: sketch, not a specification. Open questions are listed at the end and are load-bearing.

---

## 1. Premise

TMS never touches data. It computes plans that answer questions. Everything below concerns the plan-forming layer.

Analysts state rules in English. An LLM interprets and can ask clarifying questions. The question this document answers is what gets **persisted** and how it is **later used**.

### Two evaluation tiers

| Tier | Operates over | Size | Engine | Output |
|---|---|---|---|---|
| Resolution | claims + ontology facts | 10³–10⁵ rows | Datalog fixpoint, in-process | a plan |
| Execution | the data estate | unbounded | warehouse SQL | rows |

The Datalog engine never sees business data. This is what makes the deductive layer tractable and lets it live in-process rather than becoming infrastructure. It is also why the host language is a deployment question rather than a design one (§8).

### Exceptions are epistemic, not deontic

Norm-style defeasibility (a rule defeats a rule by authority; output is a decision) is a different logic from what TMS needs. Here, exceptions are defeaters on a belief — this table is stale after date X, this column is nulled for region Y, this view is superseded — and the output is a ranking. Semiring annotation fits this side; it does not fit the deontic side.

Usage constraints (may this column be used for this purpose) are imported from the policy layer as a query, not authored here.

---

## 2. Three layers, never conflated

- **Source** — the analyst's English plus the clarifying dialogue. Immutable, append-only, never evaluated.
- **Claim** — the compiled typed fact or rule. Canonical. Evaluated.
- **Grounding** — the concrete set of realizations the claim resolves to at authoring time. Derived, but stored.

Grounding is the layer people skip and the one that earns its keep. The analyst cannot review Datalog and should not have to re-read English they just wrote. They review **consequences**: "this rule currently covers these 2.4M parties, excludes these four tables, and leaves 340 parties unmatched." When the estate shifts, re-grounding diverges from stored grounding, which is a staleness signal obtained for free.

The asymmetry to hold onto:

> The English is authoritative about **intent**. The claims are authoritative about **behaviour**. Grounding is the only place the two are forced to meet.

---

## 3. Claim model

One generic metadata spine, many typed payload relations. The payload is typed per predicate; the metadata about the assertion is generic, because it is identical for every claim.

```
claim(claim_id, kind, author, authority_tier,
      asserted_at, retracted_at, source_id, status)

-- payloads, one relation per predicate, all keyed by claim_id
balance_source(claim_id, party_class, gl_level, rollup)
concept_criterion(claim_id, term, scope, criterion)
realization_excludes(claim_id, realization, cohort, from, to)
prefers_realization(claim_id, concept, realization, scope)
...

defeats(claim_id, defeated_claim_id, ground)
depends_on(claim_id, on_claim_id)
grounding(claim_id, realization)              -- derived, stored
invalidation(claim_id, check_query, expect)
```

Cardinality: one claim to many payload rows; payload rows never exist without a claim; `claim_id` is a mandatory FK and part of the payload key.

### The spine is not "just provenance"

Provenance is an annotation you could strip and still evaluate. This one is on the hot path. It carries four things:

- **Identity** — the referent for `defeats`, `depends_on`, and the provenance column on every derived fact.
- **Lifecycle** — `asserted_at` / `retracted_at`, i.e. belief time.
- **Attribution** — `author`, `authority_tier`, snapshotted at write.
- **Dispatch** — `kind` selects the payload relation and the compilation path.

The evaluator therefore never reads a payload relation directly. It reads a view:

```
active_balance_source(party_class, gl_level, rollup, claim_id) :-
    balance_source(claim_id, party_class, gl_level, rollup),
    claim(claim_id, _, _, _, Asserted, Retracted, _, _),
    Asserted =< AsOf, (Retracted > AsOf ; Retracted = null),
    not defeated(claim_id, AsOf).
```

An as-of-January answer and an as-of-today answer differ only in `AsOf`. The payload rows are byte-identical.

**Rejected alternative:** denormalize belief time onto payload rows and drop the join. Faster reads, no spine on the hot path. Fails on multi-row claims (retraction must update N rows atomically or you get a partial reading) and has nowhere to hang `defeats` or `depends_on`, which are relations between assertions, not between rows. The join is cheap; keep it.

### The claim boundary is the atomicity boundary

One claim = one thing that can be attributed, retracted, defeated, or suspended as a unit. Test any proposed split by asking whether someone could later correct that piece alone.

Two payload rows under one claim is an assertion that they **stand or fall together**. That is the lever.

Where one sentence yields several claims, `source_id` groups them, so a partial retraction can raise "S-88 is now partially retracted; does the remaining reading still express the intent?" Without the grouping you cannot ask.

### Defeat is data, and it is not the semiring

`defeats` makes the superiority relation an editable, attributable relation rather than something buried in rule order.

**Resolve defeat before annotation flows, not with it.** The tempting shortcut is ⊕ = max over authority: the more trusted claim wins. That silently equates "more trusted" with "overrides", and they are different orderings. A junior steward's specific correction about one cohort should beat a senior architect's general preference. Specificity is not authority.

Therefore stratify:

1. **Stratum 1** computes the surviving set under `defeats`. Structural. Trust plays no part.
2. **Stratum 2** runs the annotated program over survivors only.

Trust then answers "how much do I believe this derivation", never "which rule wins".

Trust flow: ⊗ = min along a derivation, ⊕ = max across alternatives, tiers from `authority_tier`. Absorptive, so the fixpoint convergence guarantee holds. A binding is as trustworthy as its weakest supporting claim.

Absorptivity is a precondition no type system checks, in any host language. It is a property test wherever the evaluator lives.

`authority_tier` is a function of (person, domain, time), resolved at write and frozen on the row. When someone changes teams, past derivations must keep past trust values for the same reason they keep past rules.

### Defeat vs dependency

Distinct relations, distinct handling. Conflating them means a threshold change quietly alters thousands of results with nobody notified.

- **Defeat** — disagreement between claims. Resolved structurally in stratum 1.
- **Dependency** — one claim is unreadable without another (a rule referencing a parameter; a claim referencing a defined term). Editing or retracting a dependency **suspends its dependents** and reopens their grounding.

Dependency reaches across kinds. A definitional edit suspends the stored grounding of every claim referencing the term, not just its own.

### Two time axes

Conflating these is the classic failure.

- **Content time** — the world-state the claim describes ("before 2023"). Lives in the payload.
- **Belief time** — when the claim was held. Lives on the spine as `asserted_at` / `retracted_at`.

Evaluation is as-of on both: "what did we believe in April about data as of 2022." Retraction sets `retracted_at`; nothing is deleted. Without belief time you cannot explain a past recommendation, which is the thing auditors ask for.

### Derived-but-stored

`grounding` and `status` are both materialized derivatives, stored so they can be diffed rather than merely recomputed.

`status` is a function of `retracted_at`, latest invalidation results, and `defeats`. Store it so a failed check has durable effect and appears in queries; derive it so it can never disagree with the facts that produce it.

The compiled program is the third, and the one currently missing. Storing the emitted IR — not only the claims it came from — takes the compiler out of the audit chain. §9's replay reconstructs an April answer from April claims and *today's* compiler; if the compilation path changed in between, the replay diverges with nothing to diff and the SQL looks plausible either way. Stored IR is keyed by its inputs (claim set, compiler version, belief time), derived, immutable, never patched in place.

### Expiry is not optional

Most data rules describe a *state of the estate*, not an eternal truth. "EMEA positions is missing FX-hedged funds before 2023" stops being true the day someone backfills. Rules that outlive their reason are worse than no rules: confidently wrong, and nobody remembers why.

Every claim carries a **testable invalidation condition** or, failing that, a review date. Testable is strongly preferred: it converts rule rot from a periodic human audit into a monitored assertion. It also gives the LLM a concrete question analysts can answer — *what would have to be true for this to stop applying?*

---

## 4. Authoring dialogue

Fields the LLM must **extract, not infer**. Analysts systematically underspecify these, so they belong in the dialogue as required:

| Field | Why | Failure if missed |
|---|---|---|
| **Scope** | "always" vs "for regulatory reporting" vs "for this desk" | Unscoped statements turn the rule base into sludge. Highest-value single question. |
| **Strength** | hard constraint vs preference | Different downstream logic: a constraint prunes, a preference ranks. |
| **Authority** | who said it, standing over this domain | Feeds the trust ordering. |
| **Defeat target** | most statements are corrections | "Use the reconciled view *instead*" names something it defeats. Uncaptured, you get two unrelated bindings competing by accident. |
| **Invalidation** | what would falsify it | Rule rot. |

### Guards

- **Answering never writes.** Authoring is a separate surface. Grounding review is a UI with an approval record, not a chat turn — it is the only verification that English-to-claim compilation was correct, so it cannot live in a transcript nobody can find later.
- **Recompilation diff.** Periodically recompile stored source with the current model and diff against stored claims. Divergence means model drift or original ambiguity. Both worth knowing; costs a batch job. With IR stored, the diff is structural — schema-validated document against schema-validated document — rather than a semantic comparison of payload rows.

---

## 5. Resolution

A question decomposes into a **Need** before any binding is consulted:

```
Need
  measure       Balance
  subject       Party where class = individual
  content-time  2026-01-01 .. 2026-01-31, closing
  aggregate     argmax over subject
  belief-time   now
```

Then descent, one binding decision at a time:

1. **Definitional expansion.** Terms in the Need that are defined by claims expand into sub-Needs, recursively. Metalevel; must complete before object-level grounding, since a definition's own terms need bindings. Definitions may be mutually recursive; bindings cannot.
2. **Measure → strategy.** Query the active view at the Need's discriminators and belief time.
3. **Dependencies.** Follow `depends_on` for parameters and defined terms.
4. **Logical shape** from the ontology. Still concept-level.
5. **Realization.** Fitness comparison over physical objects: coverage, grain, freshness. Applicability defeaters prune here.
6. **Filters and aggregate** compose over the chosen realization.

Steps 1–3 and 5 are judgement — annotated, defeasible. Step 6 is construction. Two forms, deliberately not unified: judgements are ranked, plans are checked.

### The plan

```
Plan
  need           <as above>
  bindings       C-1041 @ belief-time now
  realizations   FACT_GL_DETAIL v3, DIM_PARTY v7
  filters        last_trade_date >= '2025-10-08'   [C-2205 @ regulatory_reporting]
  trust          min(tier(C-1041), tier(FACT_GL_DETAIL), tier(DIM_PARTY))
  witnesses      individuals with no level-12 entry in January: 1,204
  sources        S-88
```

Claim ids ride the plan through to the result. The answer renders as a number, a trust level, and the analyst's own sentence with their name on it. If a claim is later retracted, every answer that depended on it is findable.

SQL is generated last and mechanically. By then the plan names concrete objects, columns, filters, and an aggregate; nothing remains to decide.

### Heterogeneous resolution is a finding, not a failure

Ask for the highest balance across *all parties* and step 2 returns two surviving bindings — individuals via one claim, corporates via another. Nothing defeats anything; the subject spans discriminators.

Is the result meaningful? A GL-12 individual balance and a consolidated, eliminated GL-11 corporate balance may not be the same measure. The system cannot decide that, but it can **detect** it and say so. Uniform resolution would silently produce a number.

The same partition detects uncovered subtypes: parties in a class with no surviving binding are **unresolvable**, not zero.

---

## 6. Ontology requirements

Vocabulary-with-meaning-links is enough to navigate. Claims make the ontology something you *resolve over*, and conditions must be stated about something visible. Three things currently called "properties" have distinct correct homes.

### Discriminators are subtype partitions, not attributes

Individual, corporation, trust, partnership have different identity conditions, lifecycles, and applicable norms. That is a kind partition. Modeling it as an attribute is what makes an uncovered subtype look like a data gap.

As a partition, claim coverage is checkable **structurally**, and a new subtype announces itself as uncovered.

### Measures are qualities; the quality space is the payoff

A measure with no ontological identity means claims discriminate on a term the ontology cannot see. Put the quality in: it inheres in a bearer and is valued in a quality space carrying currency dimension, scale, and as-of semantics.

Three consequences:

- Binding gets a proper subject: one quality, many realizations.
- The comparability check becomes principled — same space, different regions, union is defensible; different spaces, refuse. A semantic judgement, belonging here rather than in the planner.
- Dimensional checking. Currency, scale, and as-of mismatches are the classic silently-wrong answer, detectable before SQL exists.

### Definitional predicates are situation types

"Active" is not a boolean property of Client. It is a situation type obtaining when certain perdurants exist in a window.

This makes scoped disagreement natural rather than pathological:

```
concept_criterion(claim, term, scope, criterion)
 C-2205  active  regulatory_reporting  traded_within(90d)
 C-2206  active  marketing             logged_in_within(30d)
```

Neither defeats the other. They partition on scope exactly as bindings partition on subtype. A Need with no scope returns two surviving criteria — same heterogeneity detection, equally worth surfacing rather than picking one.

**The term is ontology; the criterion is a claim.** The term must be declared so means-end descent can see it and a Need can mention it. The criterion is authored, defeasible, replaceable, scoped.

Note the retroactivity difference: changing a binding changes which table you read; changing a definition changes what every answer *means*, everywhere the term appears. Same representation, different approval path and notification set.

### The trap

Do **not** promote summaries into the ontology. `last_trade_date` is a summary of perdurants, and the summary is a realization choice. Keep the trade event, participation, and temporal location; then "traded within 90 days" can bind to a transaction fact table *or* to a denormalized column, and fitness comparison picks.

> Anything that is an aggregate, derivation, or summary of something else stays as the something else.

This is the line that keeps the ontology from becoming a copy of the logical model — the real failure mode of "add properties."

### The gate

A property earns ontology status if and only if:

1. a claim discriminates on it, or
2. a Need can mention it, or
3. comparability or dimensional correctness depends on it.

Everything else — nullability, encoding, stored precision, surrogate keys — stays logical.

The gate is empirically checkable: terms referenced by unresolvable claims and opaque escapes are precisely the ones that should have passed it.

### Migration order

1. **Subtypes** — cheap, fixes a live defect.
2. **Qualities** — only for measures that claims actually bind.
3. **Situations** — last; depends on perdurants being modeled well, and that is where vocabulary gaps will surface.

Expect some existing meaning-links to look wrong afterwards: links currently joining concepts will turn out to relate a quality to its bearer, or a situation to its participants. Same reclassification, not extra work.

---

## 7. Coverage

### Well covered

- Discriminated bindings — "for individuals use GL 12"
- Applicability defeaters — "wrong before 2023", "nulled for EMEA"
- Preferences — "prefer the reconciled view"
- Join-path rules — "via ISIN after the migration"
- Grain and as-of conventions
- Freshness preconditions — "after T+2 reconciliation"
- Purpose scoping
- Scoped definitions

### Belongs elsewhere

- **Term introduction.** A new defined term is an ontology change proposal, not a claim. Only the criterion is a claim.
- **Quality caveats** — "counterparty is ~80% populated" is a measurement, not an assertion. The useful residue is an invalidation query.

### The real gap: computation

"Net exposure is gross minus collateral, haircut by rating tier" is a formula. Payload-relation-per-shape does not scale to formulas.

Needed: one **expression slot** — a small typed AST over ontology terms, arithmetic, conditionals, aggregation. Roughly Catala's or FEEL's expression layer in size. Compiles to Datalog arithmetic plus aggregates and keeps grounding and defeat intact.

Beside it, an explicit escape hatch: `kind: opaque`, holding SQL, flagged unanalyzed, excluded from defeat resolution. Not because it is good — because measuring how often you fall through it is how you learn what the expression language is missing.

**Assessment:** the pattern covers selection comprehensively and computation only once the expression form exists. Selection is probably the larger share of real traffic, but that is testable — classify the existing 60-question set into selection vs computation before building the expression layer.

### Coverage ceiling

Since discriminators must be ontology terms, the ceiling is **ontology coverage**, not representational expressiveness. Unresolvable claims and opaque escapes are a pressure gauge naming which terms the ontology lacks. Instrument from day one.

---

## 8. Tool surface

The LLM never sees the Datalog program.

```
resolve(need)               -> plan | unresolvable(partition, reason)
execute(plan)               -> rows, trust, witnesses, claim_ids
explain(claim_ids)          -> english, author, asserted_at, source_id
propose(english, dialogue)  -> draft claims + grounding      [authoring only]
```

**The LLM works at the ends; the middle is deterministic.** English → Need is LLM. Result → prose is LLM. Need → plan is pure resolution and must be closed to it.

If the model can read or patch the program, it will eventually "fix" a binding it disagrees with, and defeat, attribution, and belief-time replay are all bypassed without trace. The plan is **inspectable but not editable** — the model may reject it and re-form the Need. Rejection is the only affordance.

The closure is on evaluation-time access, not on the representation. A surface designed to be *written* by a model is an asset at the other end: an LLM emitting into a typed IR with mandatory signatures and a published schema fails loudly on a mistyped predicate, which is the check §10.4 says compilation currently lacks. One document format, two permission regimes, separated by `resolve` having no write path.

**Log the Need, not just the plan.** The same question twice must produce the same Need. Diffing Needs isolates model instability from rule instability, which are otherwise indistinguishable in a bug report.

Because `resolve` never touches data, it is cheap enough to run speculatively — you can show an analyst what the system *would* do, unresolvable partitions included, before anyone touches the warehouse.

**Two more surfaces, both cheap given the above.** If programs are keyed by claim set, then a hypothetical is just a resolution against a modified claim set — `assume(claim ± Δ) → plan`, answering *what would we do if this claim were retracted, or if that one existed*. And its inverse is more valuable still: `abduce(Need) → minimal claim sets that would resolve it`. That is the rule-supply question (§10) turned into a computation rather than an estimate — run it over the failing questions and the answer is a ranked list of the claims worth authoring, with the count attached. Both are standard in logic-programming systems (Locy exposes `ASSUME`, `ABDUCE` and `EXPLAIN` over a graph Datalog); neither requires anything the design does not already have.

Abduction proposes; it never authors. Output is a candidate list for a human to assert through the normal path, with grounding review intact.

### Engine and host language

Admissible languages at work: Python, Kotlin, Java, Scala, Go, possibly Swift. The size bound in §1 settles the part that looks hardest — at 10³–10⁵ rows in the resolution tier the host's constant factor is a deployment detail, and the tier that needed speed was always the warehouse. So the choice is not about throughput. It is about whether the host has sealed variants with compiler-checked exhaustiveness, because of where the failure lands (below), and about who can maintain it.

Sorted:

| | For the kernel | Against |
|---|---|---|
| **Kotlin** | Sealed interfaces and exhaustive `when`; data classes; JVM interop, so a Flix prototype or a Soufflé process sits next to it. Light enough to enjoy | Generics without higher-kinded types — algebra instances get passed explicitly rather than resolved, which is arguably clearer anyway |
| **Java 21+** | Sealed interfaces, records, pattern matching for switch — the ADT case is genuinely covered now. If the surrounding shop is Java, the hand-over problem disappears | Verbose; the IR code will be twice the size |
| **Go** | Best for the service shell and deployment | No sum types, no exhaustiveness. A type switch with a `default` is precisely the silent-skip failure below. Weakest of the typed options *for the kernel*, fine around it |
| **Scala** | Technically the strongest fit | Ruled out by preference, which is a legitimate input at a bus factor of one. Kotlin and Java 21 recover most of what that costs |
| **Python** | The LLM, ingestion and notebook boundary | Weakest kernel of the set; see below |
| **Swift** | Strong enums and value semantics | Thin server-side and JDBC story, and only "maybe" admissible |

**The failure that decides it.** A missing variant is a compile error in a sealed-variant language; in Python or behind a Go `default` it is a claim that silently never evaluates, indistinguishable from a claim nobody wrote. Whatever the host, `kind` is a closed enum and dispatch is a total mapping resolved at construction, never an `if/elif` chain or a switch with a fallthrough.

If the host is Python, three mitigations, by value:

- `kind` is a closed enum and dispatch is a total mapping resolved at import, not an `if/elif` chain. Under a strict checker with `assert_never` on the fallthrough, exhaustiveness is recovered where it matters.
- Claim and IR records are frozen dataclasses, transformed by `match`. The program stays inspectable and diffable, which §4's recompilation diff needs regardless.
- Semiring and dominance operations are `Protocol`s over a type parameter, so one evaluator serves several annotation domains — trust tiers, evidence sets, validity intervals — instead of one hardcoded scalar.

The general form of all three: discipline that lives in the program language costs nothing in the host. A Datalog surface with mandatory predicate signatures makes a mistyped predicate a compile error rather than a silently empty relation — the same failure as a missing `kind`, caught one level lower and once for every host.

The Python-specific hazard is the absence of compiler pressure against reimplementation: a semi-naive loop is easy enough to write that it gets written. **Recursive evaluation belongs to the engine.** Application code composes programs and reads results; it does not iterate to a fixpoint. A review rule, not a preference.

#### Engine options, sorted

Criterion: correctness machinery already present, less integration and approval cost.

| Option | Gives | Costs |
|---|---|---|
| **Postgres recursive CTE** | Already the system of record. No new runtime, no new approval. Stratified rules and transitive closure compile directly | Annotations hand-carried; top-k proofs awkward; stratification unchecked |
| **Clingo (ASP)** | In-process Python API, mature, no new deployment artifact. A sound evaluator for the stratified fragment, where the stable model is unique and coincides with the perfect model | Not Datalog. Its choice and optimization constructs leave that fragment and change the model theory — usable as an engine, never as a source of §5's ranking. Grounding blowup is the failure mode, bounded here by the tier size |
| **Soufflé** | Strongest provenance tooling; a genuinely independent second evaluator | C++ binary across a subprocess boundary; separate approval path |
| **mnesticDB (Cozo fork)** | Semirings and bitemporality already shipped — closest of any engine to this document | Rust, single maintainer, unsupported at work |
| **Strata/K** | Typed signatures; JSON IR as source of truth with a published schema; naive-vs-semi-naive and Soufflé differentials in CI; Python bridge | Rust, single maintainer, pre-release. Semirings are Bool and Trop (min-plus) — not the min/max bottleneck this design chose, and adding one is a Rust change |
| **Python fixpoint** | No dependency | What the review rule above exists to prevent. Defensible only at the stated tier size, and only semi-naive over relations |

Postgres plus Clingo is the combination requiring no new infrastructure approval. mnesticDB stays the experimentation substrate, and that is an argument for the boundary rather than against the engine: **annotation and defeat semantics live in a library above the engine, never in it.** An engine that already has them is a shortcut, not a dependency.

#### The program is an artifact

Emit the compiled program as data rather than as a structure handed straight to one evaluator. Two returns, both cheap: a second engine can run the same program, and the surviving set under `defeats` can be diffed across the two. This is the no-self-review rule applied to implementation — with no compiler to lean on, a second evaluator is the cheapest check available, and the one Python most needs.

Strata/K is the existence proof and the convention worth copying: a JSON IR with a published schema as the source of truth, surface syntax as a canonical projection of it, converters both ways, and naive-vs-semi-naive plus cross-engine differentials wired into CI rather than proposed.

Then keep it in the database rather than in a file. The program becomes a relation beside the claims that produced it, and three things stop being bookkeeping and become queries: which clauses reference a term, which clauses a retraction of `C-1043` would suspend (§3's dependency reach, computed rather than maintained), and which terms the unresolvable claims are reaching for (§7's gate instrumentation, read off the same table). The engine boundary is then a schema, not an API: anything that can read the document can evaluate it, which is what makes the second evaluator above nearly free.

The guardrail is the one from §3 — derived, immutable, content-addressed by its inputs. A program relation anyone can patch in place reopens exactly the bypass this section closes against the model, through a wider door.

One refinement, from the multi-level Datalog IR work at Mainz: the document need not be a single level. Their IR lowers progressively toward core Datalog and stays executable at every level, which is the property that makes storing it worth doing here. Store the level at which the analyst's claim is still visible — predicates named as ontology terms, the claim id on the clause — and lower on the way to the engine. A diff at core level is unreadable, everything legible having been normalized away; a diff one level up is reviewable, and reviewable is what §4's recompilation check and §9's audit both actually need.

None of this is a new seam. OVM already holds that the rule program *is* the semantics, that Datalog is normative and other implementations trace from it, and that engines are chosen by the expressiveness a query needs. What this section adds is a second frontend and a second lifecycle: analyst English compiles to the same IR, and that program is *generated* per claim set and belief time rather than hand-authored and versioned. One representation, two lifecycles — and the generated one is never edited in place, which is the guardrail above. The scoping rule is §7's gate one level up: an IR construct earns core status iff more than one frontend needs it, or lowering correctness depends on it. Without that, a shared IR silently becomes the union of its dialects.

---

## 9. Worked example

Analyst, S-88:

> "For calculating account balance, for individuals use GL level 12, and for corporations of any kind use the hierarchy of subsidiaries, if any, then sum over GL level 11."

### Dialogue

Four questions that earn their place:

- **"Of any kind" — trusts and partnerships?** The party taxonomy has more than two classes.
- **Subsidiary depth and threshold?** Transitive or one level; what ownership percentage consolidates.
- **Intercompany elimination?** Summing across a tree double-counts otherwise.
- **Why 12 for individuals and 11 for corporates?** Not curiosity — the answer becomes the invalidation check.

Answers: trusts follow the corporate method; transitive at ≥50%; eliminate intercompany; individuals only ever hold accounts at level 12, so 11 would be empty.

### Claims

Three, because they are independently correctable. The threshold separates because it is estate-wide policy referenced by every consolidating rule ever written.

```
claim
 C-1041  binding_rule  m.reyes  steward  2026-03-04  S-88  active
 C-1042  binding_rule  m.reyes  steward  2026-03-04  S-88  active
 C-1043  param         m.reyes  steward  2026-03-04  S-88  active

balance_source(claim, party_class, gl_level, rollup)
 C-1041  individual   12  none
 C-1042  corporation  11  subsidiary_tree

consolidation_policy(claim, min_pct, depth, intercompany)
 C-1043  50  transitive  eliminate

depends_on
 C-1042  C-1043
```

`S-88` holds the English, the four answers, the author, the timestamp, and the model id — verbatim, forever.

### Compiled program

```
consolidated(P, P)  :- party(P, corporation).
consolidated(P, S)  :- consolidated(P, M), owns(M, S, Pct), Pct >= 50.    % C-1043

balance(P, Amt) :-                                                        % C-1041
    party(P, individual),
    Amt = sum{ A : account_of(Acct, P), gl_entry(Acct, 12, A) }.

balance(P, Amt) :-                                                        % C-1042
    party(P, corporation),
    Amt = sum{ A : consolidated(P, S), account_of(Acct, S),
                   gl_entry(Acct, 11, A), not intercompany(Acct) }.
```

Claim ids are a provenance column on each clause, not a comment.

### Grounding — the review surface

```
C-1041  2,411,908 parties · 2,398,441 accounts at GL 12
C-1042     14,207 corporations · 3,116 with subsidiaries · max depth 4
           61 ownership links between 20% and 50% excluded by C-1043
UNMATCHED     340 parties: trust (291), partnership (49)
```

The last line is the point. The analyst *said* trusts follow the corporate method, but `party_class` has a distinct `trust` value and the rule as compiled produces nothing for 340 parties. English review would not have caught it; reading the Datalog would not either. And S-88 is what establishes this as a compilation defect rather than a faithful rendering of a narrower instruction — "of any kind" exists only there.

This is also the case for subtypes-as-partitions: as a partition, the gap is a *typed* error rather than an empty result.

### Invalidation

```
C-1041  select count(*) from account a join party p ...
        where p.class='individual' and a.gl_level <> 12       expect 0
C-1042  select count(*) from chart_of_accounts
        where level=11 and semantics_hash <> 'a3f9...'        expect 0
```

Open an individual account at level 13, or restructure the chart of accounts, and the check fires, status goes to `suspended`, and the dialogue reopens showing the original sentence, its author, and the diff.

### Defeat, four months later

A different steward: "for wealth-management clients holding through personal trusts, use the corporate method."

```
claim   C-1180  binding_rule  j.okafor  analyst  2026-07-19  S-203  active
defeats C-1180  C-1041  more_specific
```

`j.okafor` is a tier below `m.reyes`. Irrelevant: stratum 1 resolves `defeats` structurally and specificity wins. Under ⊕ = max over authority, the correct rule would have lost to the general one. That is the concrete reason the two mechanisms stay apart.

Trust does its own job separately: a balance derived through `owns` links from a tier-3 feed is `min(tier(C-1042), tier(C-1043), tier(ownership_feed))`, ranks below one from directly held accounts, and the answer says so.

### Audit

September: why did an April report show that figure for a WM trust client?

As-of on belief time — `asserted_at ≤ April < retracted_at`. C-1180 did not exist. C-1041 applied: individual method, GL 12. The explanation renders S-88, Reyes's own sentence, with her name on it.

Without the belief-time axis you would replay today's rules, produce a number the April report does not contain, and spend a week explaining the discrepancy. The same applies to definitions: if "active" meant 60 days in January and 90 now, belief-time replay expands the January criterion. Harder to spot, because the SQL looks plausible either way.

---

## 10. Open questions

1. **Is Balance instantiated or virtual?** Whether a measure is a stored quality or a computed one is undecided and affects how quality spaces are modeled.
2. **Expression language scope.** How large before it becomes a programming language. Bound it by classifying the existing question set first.
3. **Cycles in `defeats`.** Inevitable once enough stewards are correcting each other. Detect at write time and present the cycle to a human as a genuine disagreement; do not resolve automatically.
4. **Unverified compilation.** English → typed payload has no formal check. Grounding review is the only real one — mandatory for rule claims, skippable for ground claims. Recompilation diff is a partial second check.
5. **Definitional depth.** How often definitional expansion fails to resolve its own sub-terms. That number says whether the ontology is deep enough to support definitions at all, separately from whether it is broad enough to support bindings.
6. **Scope vocabulary.** Scopes (`regulatory_reporting`, `marketing`) are doing real partitioning work and are currently free strings. They probably need to be ontology terms under the same gate as everything else.
7. **Engine choice.** Decidable by measurement rather than argument: compile one program for two backends and compare surviving sets and resolution latency over the existing question set. The §8 boundary is what keeps the question cheap to leave open.

## 11. Instrumentation, from day one

- Unresolvable partitions per question — ontology breadth.
- Failed definitional expansions — ontology depth.
- `kind: opaque` frequency and content — expression-language gaps.
- Grounding drift on recompute — estate change rate.
- Need-diff on repeated questions — model stability, isolated from rule stability.
- Survivor-set diff across engines — implementation error, isolated from rule error.
- Invalidation firings — rule rot, caught rather than audited.
