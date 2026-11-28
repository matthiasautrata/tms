# TMS-OVM — A Small Core and an Open Module System

*Companion to [`logical-architecture.md`](logical-architecture.md) §12,
which defines OVM as the reasoning substrate for schema entailment.
This document proposes widening that scope: OVM as **the IR** — one
small core, many frontends, many engines — and specifies the module
system that makes the widening safe rather than dilutive.*

**Status: PROPOSED.** Nothing here supersedes §12, DEC-098, or the
shipped OVM programs. Where this document and an artefact disagree,
the artefact wins and this document is wrong.

---

## 1. What changes, and what does not

Most of the position already exists. §12 holds that OVM is a
specification rather than a product, that the rule program *is* the
semantics, that Datalog is normative and other implementations trace
from it (DEC-098), that storage is passive, and that engines are
chosen by the expressiveness a query needs. None of that changes.

Three things change.

- **Scope.** §12 draws OVM around schema entailment — what LinkML and
  OWL constructs mean as executable Datalog. The same substrate is now
  wanted by the claim layer (analyst rules, see
  [`tms-rule-representation.md`](tms-rule-representation.md)), the
  policy layer, and resolution. The unit of reuse is not the ~18
  entailment rules; it is the IR underneath them.
- **Frontends.** Natural language joins LinkML and OWL as a source
  language. An analyst's English compiles to claims, and claims
  compile to the same IR.
- **Structure.** A widened core without a membership rule becomes the
  union of its dialects. §3.2 supplies the rule; §5 supplies the
  module system that lets the core stay small while the reach grows.

The thesis in one line:

> The invariant is the IR, not the language it is written in and not
> the engine that runs it.

---

## 2. Why the IR is the right invariant

**The host language stopped being a design question.** The admissible
set at work is wide enough — Python, Kotlin, Java, Scala, Go — that
the constraint is no longer external. Since the deductive tier is
10³–10⁵ rows (`tms-rule-representation.md` §1), the host's constant
factor is a deployment detail. What a weak host type system costs is
discipline, and discipline that lives in the IR costs the host
nothing: a typed predicate signature makes a mistyped predicate a
compile error rather than a silently empty relation, once, for every
host that ever compiles to it. The comparison and the recommendation
are in `tms-rule-representation.md` §8.

**Deferring the engine is principled here, not procrastination.**
That follows from normativity, not from optimism. Because the Datalog
program is normative and implementations trace from it, an engine is a
tracing implementation of a fixed artefact — so choosing it late costs
nothing that choosing it early would have bought, and a disagreement
between two engines is a defect in one of them rather than a tie. Drop
normativity and this argument collapses; the engine choice becomes a
semantic choice and must be made first.

**The frontends already exist and already diverge.** LinkML/OWL,
analyst English, ODRL/due2, and later RL2's Hohfeldian vocabulary are
not going to converge on one surface syntax, and should not be made
to. Mainz's multi-level Datalog IR (Klopp, Erdweg & Pacak, OOPSLA
2024) is the existence proof that this is a solved shape: one typed
IR with extensions, guaranteeing executability, progressively lowered
toward core Datalog, with several frontends and several backends over
it.

### Three questions that must not be merged

| | Question | Answer depends on |
|---|---|---|
| Input | what analysts, lawyers and modellers write | ergonomics of each domain; **not** a single language |
| IR | whether one normative representation is worth having | whether the frontends share a computational model |
| Kernel | what actually evaluates it | approval, maintenance, and who will still be maintaining it in three years |

They fail independently and are usually confused for each other.

**Input: syntactic family is not semantic family.** Prolog, Datalog
and ASP look alike and are not. Prolog's answer depends on clause
order and proof search and may not terminate; stratified Datalog has
a unique perfect model; ASP has a *set* of stable models with choice
and minimisation. The divergence sits almost entirely in what `not`
means and in what counts as a model — exactly the invariants §3.1
fixes. The consequence is sharp and easy to get wrong: **an engine
from a neighbouring family is a sound evaluator only inside the
fragment where the model theories coincide.** For ASP that is the
stratified fragment; its optimisation and choice constructs are
outside it. Reaching for them because they are convenient is a
semantic change disguised as a backend choice, and it breaks
normativity — two engines would then disagree *correctly*, and the
conformance suite (§7) would have nothing to say.

**IR: useful when the frontends share a computational model.** The
JVM is the encouraging analogy and also the warning. It carried
languages that shared its object model, GC and threading assumptions;
Erlang needed its own machine because its process semantics did not
fit. LLVM is more neutral only because it is lower, and pays for that
by losing source semantics. So the test is not "can everything be
encoded" — anything can — but *does the encoding preserve what the
frontend meant, without the frontend having to reimplement its own
semantics on top*.

By that test the current frontends look like one family: finite, set
semantics, stratified fixpoint, annotated derivations. The boundary
is already visible in §12's own engine list — the probabilistic
complement over `MeaningEdge` tuples is a different computational
model and belongs *beside* the IR, not inside it.

Be honest about the size of the prize. With three or four frontends
and two backends, the $N \times M$ argument saves very little; that is
not why this is worth doing. It is worth doing because the correctness
machinery — stratification checking, the algebra laws, provenance,
the conformance suite — is authored once instead of per language, and
because a normative artefact makes engine choice reversible. If those
two returns disappear, so does the case for the IR.

**Kernel: separate the normative artefact from the implementation.**
The spec is durable and portable; any particular evaluator is
disposable and will be replaced. This is what makes the kernel
question genuinely deferrable, and it is also what makes a home
project legitimate rather than a dodge — a mechanized semantics and a
conformance suite cross the work boundary as documents, requiring no
approval, while an engine written in an unapproved language never
crosses at all.

---

## 3. The core

### 3.1 A core fixes invariants, not constructs

Mainz's guarantee is *executability* at every IR level, and it holds
under arbitrary extensions precisely because it is weak. A core for
this system must fix more, because everything the model claims rests
on global properties that one module can break for another.

| Invariant | Why it is core | Source |
|---|---|---|
| Stratifiability | Negation and aggregation are sound only under stratification; a module that negates a relation another module defines recursively is individually valid and jointly unstratifiable | §12 |
| PTIME, decidable, closed-world | The committed fragment. DL semantics is a different, incompatible commitment and is excluded deliberately | §12 |
| Seven-part provenance algebra | $(T, \bar{0}, \bar{1}, \oplus, \otimes, \ominus, \doteq)$ with the commutative-semiring laws; under recursion, idempotent/absorptive enough to converge or a sound terminating $\doteq$; and a declared deletion behaviour | `formal-model.md` §4 |
| One proof structure, many readings | The aggregator is a parameter; the proof shape is not. A new soft-layer computation identifies *which semiring* it is rather than re-deriving a parallel mechanism | `formal-model.md` §4 |
| Stratum order | Structural resolution (defeat, dominance) completes before annotation flows. Trust answers *how much do I believe this*, never *which rule wins* | `tms-rule-representation.md` §3 |
| Partiality preserved | `interprets` is partial; totalizing it erases the only signal the system has about silent incompleteness | `formal-model.md` §2 |
| Closed schema / open facts | `complete(rel, σ)` is the single point where they meet, and it is an external pipeline claim — never derivable | `formal-model.md` §6 |
| P6 — local additions, no global coordination | The module system exists to preserve this invariant, not to violate it conveniently | `formal-model.md` §1 |

An extension may add constructs. It may not weaken a row of that
table. That is the whole contract.

### 3.2 The membership gate

Lifted one level from `tms-rule-representation.md` §7, where it decides
what earns ontology status:

> A construct earns **core** status if and only if (1) more than one
> frontend needs it, or (2) lowering correctness depends on it.

Everything else is an extension. The gate is empirically checkable by
the same method as its ontology counterpart: constructs that appear in
exactly one frontend's extension for a long time were never core, and
constructs that extensions keep reimplementing slightly differently
should have been.

Every virtual machine that failed, failed by accumulating primitives
until the core was the union of its frontends. The gate is the only
defence, and it has to be applied when it is inconvenient or it is not
a defence.

### 3.3 Candidate core constructs, with their evidence

Sorted by how well they already pass the gate.

**1. Non-dominated set under a supplied strict partial order.** The
strongest candidate, because it is already implemented three times
under three names:

| Appears as | In | Order supplied |
|---|---|---|
| Binding antichain / CONTESTED | `ovm/situations.dl`, `formal-model.md` §5 | strength preorder |
| Surviving set under `defeats` | `tms-rule-representation.md` §3, stratum 1 | specificity, then authority |
| Realization fitness comparison | `tms-rule-representation.md` §5, step 5 | coverage, grain, freshness |
| Skyline / `BoundedMeet` with pluggable dominance | `cozoscript-extensions.md` §3.1 | caller-supplied | 

Four sites, one operation: *keep the maximal elements under a
caller-supplied strict partial order* (Börzsönyi 2001). Three
frontends need it, so it passes the gate on clause (1) alone. If this
holds under scrutiny, the small core stops being a preference and
becomes a result — and the same primitive that returns a winner
returns a *contested* set when nothing dominates, which is the honest
outcome the AAG already commits to.

Caveat from the Cozo note, which applies to the core form too: the
supplied relation must be a strict partial order. Cyclic "dominance"
diverges. Cycle detection is therefore part of the construct, not a
consumer's responsibility — and a cycle in `defeats` is a genuine
disagreement to show a human, never something to resolve
automatically.

**2. Annotated fixpoint over a declared algebra.** The seven-part
shape, with the algebra as a parameter. One evaluator serves tropical
MAP, Viterbi, staleness decay, trust tiers, evidence sets and top-k
proofs. Passes on both clauses: every frontend needs an annotated
fixpoint, and convergence (absorptivity, or a sound $\doteq$) is a
lowering-correctness property.

**3. Scoped completeness.** `complete(rel, σ)` recognized by the
stratifier under `not`, so the three-valued distinction — known-absent
versus unknown, BLOCKED versus OPEN — is available to any frontend
rather than re-conventionalized per consumer. Passes on clause (2):
negation is sound only over a relation asserted complete in scope.
Note the Cozo note's minimal cut: this can be a witness relation and a
documented pattern before it is a builtin.

**4. Bitemporal as-of read.** Belief time and content time as an axis
the core understands, not a join every frontend hand-writes. Passes on
clause (1). See `bitemporality.md` for the shipped form.

**Deliberately not core:** interval/Allen reasoning (a reasoning layer
on top, per `cozoscript-extensions.md` §3.4 — take `coalesce` and
`interval_overlaps` as primitives and stop); anything σ-visibility
shaped (§5.3); any construct whose only consumer is one frontend's
notion of correctness.

### 3.4 The fragment boundary — how near is near

The position is *stay close to Datalog*. That is not a taste; it is
the invariant table of §3.1 restated, and it has a definite boundary
worth writing down before an extension asks to cross it.

| | Needed for | Status |
|---|---|---|
| Pure Datalog (no function symbols, no value invention) | everything | **in** — termination and PTIME come from here |
| Stratified negation | defeat survivors, the antichain, BLOCKED vs OPEN | **in** |
| Stratified aggregation | `sum` over a recursively-derived relation (`tms-rule-representation.md` §9) | **in** |
| Built-in functions over values, no term construction in heads | formulas, haircuts, interval predicates | **in** — value-level only; constructing new terms reintroduces non-termination |
| Monotone/lattice aggregation | the annotated fixpoint of §3.3 | **in** — the annotation domain is a lattice by construction |
| Choice and optimisation (ASP) | nothing here | **out** — changes the model theory (§2) |
| Function symbols, existentials, value invention | nothing here | **out** — forfeits termination; already excluded by the typed-schema decision |
| Metric temporal operators | interval reasoning | **out** — a layer above, not a fragment extension |
| Soft/probabilistic inference | the probabilistic complement | **out** — a different computational model, beside the IR (§12) |

Two things this boundary makes visible.

First, the strongest candidate core construct is already inside it.
The non-dominated set is plain stratified negation —
`dominated(X) :- cand(X), cand(Y), better(Y, X).` followed by
`survivor(X) :- cand(X), not dominated(X).` — provided `better` is
derived in a lower stratum and is acyclic. The lattice-aggregate form
is an optimisation of that, not a new capability. A core primitive
that is definable in the fragment it claims to extend is the best
possible evidence that the fragment is the right one.

Second, every construct in the *out* column is already assigned
somewhere else in the architecture by an existing decision. Nothing
in the current design is pushing against this boundary. If something
later does, the question to ask is not "can the core stretch" but
"which of these three homes does it belong in."

---

## 4. Levels

The IR is not one document. It lowers, and it stays executable at
every level — which is the property that makes the intermediate levels
worth keeping rather than discarding after compilation.

```
frontend surface     LinkML / OWL · analyst English · ODRL / due2
        ↓
extended IR          frontend constructs, ontology terms, claim ids
        ↓
core IR              the constructs of §3.3, stratified, annotated
        ↓
engine program       recursive CTE · Datalog engine · other backend
```

Two consequences worth stating, because both are easy to lose:

- **Diff at the legible level.** At core level the ontology terms have
  been normalized and the provenance columns ride unrecognizable
  clauses; a diff there is unreadable. One level up, the analyst's
  claim is still visible. The recompilation diff
  (`tms-rule-representation.md` §4) and the audit render (§9 there)
  both need the legible level, so that is the level to persist.
- **Lowering is where correctness claims are discharged.** Each step
  down has an obligation: stratification checked, algebra laws
  satisfied, dominance orders acyclic. A level that cannot state its
  obligation is not a level, it is a formatting pass.

---

## 5. Modules

### 5.1 Interface

Separate compilation with required/provided relations is the shape
(Klopp, Pacak & Erdweg, GPCE 2024). Required/provided alone is not
enough here, because the invariants in §3.1 are *global* and an open
module system is precisely a mechanism for one module to break a
property another module established.

A module declaration therefore carries more than its signature:

```
module <name> @ <version>
  requires   <relation : type> ...
  provides   <relation : type> ...
  introduces negation over   <required relations>
  introduces recursion over  <provided relations>
  algebra    <the annotation domain it assumes, if any>
```

The last three fields exist so that **stratifiability is checkable at
link time**. A module that negates a relation another module defines
recursively is individually well-formed and jointly unstratifiable;
without the declaration this is discovered at evaluation, in
production, as a wrong answer rather than an error. This is the part
that cannot be retrofitted, and the reason to design the module system
before the engine.

This problem has been solved once already, in a harder setting. Flix
treats Datalog programs as first-class values that can be composed at
run time, which raises exactly this question — is the composition
stratified? — and answers it with static stratification checking
(Starup, Madsen & Lothák, 2023), alongside a modularity mechanism of
local predicates. Read that before designing the declaration form;
the composition case here is strictly easier, since linkage is known
before evaluation rather than constructed during it.

### 5.2 Normativity under open modules

If anyone may link a module, then "the rule program is the semantics"
degrades into "the semantics is whatever got linked." The fix is the
one already used for generated programs
(`tms-rule-representation.md` §8): identity by content address over
inputs, here **(core version, module set, module versions)**.
Normativity is then exact per linkage without requiring a closed core,
and a conformance claim names the linkage it holds for.

### 5.3 What modules may not do

Generalizing the σ-view trap from `cozoscript-extensions.md` §3.3:
**policy never enters the core, and never enters another module's
semantics.** Auto-filtering relations by a visibility preorder bakes
one consumer's access model into the evaluator. The core passes a
structured scope record and projects its fields; `visible[...]` is an
ordinary predicate authored by the consumer.

The inclusion test from that note transfers unchanged, and is the
sharpest one available: *would a second, unrelated consumer want
this?* If a construct only makes sense under one consumer's
perspective semantics, it is not core and not a shared module.

---

## 6. Persistence — two lifecycles, one representation

OVM programs today are hand-authored files: `ovm/linkml-entailment.dl`,
`ovm/situations.dl`, versioned and reviewed. Claim-layer programs are
not like that at all: they are generated per claim set and per belief
time, and there are as many of them as there are resolutions.

| | Authored modules | Generated programs |
|---|---|---|
| Origin | written by engineers | compiled from claims |
| Home | repo, versioned | database, content-addressed |
| Keyed by | module name + version | claim set + compiler version + belief time |
| Edited | yes, under review | **never** |
| Reviewed via | code review | grounding review (`tms-rule-representation.md` §3) |

One representation, opposite handling. The failure mode is obvious and
common: someone repairs a generated program by hand because it is the
same format sitting in the same store, and the claim it came from now
says something the program does not.

**Why the generated side belongs in the database.** Storing it takes
the compiler out of the audit chain — a belief-time replay currently
reconstructs an April answer from April claims and *today's* compiler,
and if the compilation path changed there is nothing to diff. Beyond
that, three things stop being bookkeeping and become queries: which
clauses reference a term; which clauses a retraction would suspend;
which terms the unresolvable claims are reaching for. And the engine
boundary becomes a schema rather than an API — anything that can read
the document can evaluate it.

---

## 7. Engines

§12's position stands unchanged: storage passive, engines decoupled
and chosen by the expressiveness a query needs — SQL over tuples as
the default (DEC-091), Logica → SQL where compilation buys clarity,
an external Datalog runtime kept available by DEC-090's pluggability,
a probabilistic complement alongside. The Python-era option set and
its approval costs are in `tms-rule-representation.md` §8 and are not
repeated here.

What this document adds is the thing that makes deferral *safe*:

**A conformance suite, pinned now.** Programs plus expected results
that any tracing implementation must pass. It costs little, it is
writable before any engine exists, and it converts three separate
wishes into one artefact — it is the definition of "traces from the
normative Datalog," the differential-test harness, and the acceptance
criterion for an engine swap. Without it, "we will choose the engine
later" is a hope; with it, it is a procedure.

Two engines running the same program and disagreeing is then a defect
in one of them, locatable, with a failing case attached.

### The home lane

The spec/implementation split in §2 says which work can be done
anywhere. Sorted by return per unit of effort, and by whether the
output can cross the work boundary:

| | What it is | Crosses? |
|---|---|---|
| **Mechanized core semantics** (Lean 4) | Define the IR and the immediate-consequence operator; prove unique-perfect-model for the stratified fragment, the semiring laws and absorptivity for each declared algebra, and that defeat-then-annotate is the intended order. Emit the conformance suite *from* it | Yes — a document and a test corpus, no dependency |
| **Verified evaluator** (Why3) | Prove an actual semi-naive loop against that spec, discharged by SMT | The proof crosses; the verified code probably does not |
| **Property tests** (Hypothesis) | The algebra laws as generative tests instead of proofs | Yes, and it is the fallback if the above stalls |
| **A fast engine** (Rust) | What the field is currently doing — Cozo, Nemo, Scallop, Strata/K are all Rust | No. Unapproved at work, and a kernel written in a language you do not enjoy is a kernel you will not maintain |
| **Core-shape experiment** (Flix) | Lattices, monotone functions and stratified negation on day one — enough to test whether the non-dominated set and the annotated fixpoint are one construct or two, without building an evaluator | Yes, as a result. Not as code: adopting the engine means adopting the language. Watch the default join-upward discipline, which pulls against the CONTESTED antichain |

The first row is the unusual one and the one worth doing. It is the
same role DEC-098 already assigns to the Datalog programs — normative
artefact that implementations trace from — with the normativity made
mechanical rather than editorial. It also happens to be the form in
which this work is publishable. Check the literature for existing
mechanized Datalog semantics before starting; some of this fragment
has certainly been formalized already, and the useful contribution
is the annotated/defeasible part rather than the fixpoint theorem.

Rust's dominance here is real and is about tight index loops without
GC pauses — a constraint this system does not have at 10³–10⁵ rows.
The field's language choice is answering a different question than
yours.

---

## 8. What this does not unify

A shared IR is not a shared semantics, and reading it as one would
reopen decisions that were made correctly.

- **Deontic is not epistemic.** Norm-style defeasibility — a rule
  defeats a rule by authority, output is a decision — is a different
  logic from defeaters on a belief, where the output is a ranking
  (`tms-rule-representation.md` §1). Policy constructs are an
  extension that lowers to something executable; they do not become
  epistemic on the way down. TMS continues to import usage
  constraints from the policy layer as a query, not to author them.
- **`interprets` and `relevance` stay split.** One returns a binding
  or none; the other returns a number used to order candidates before
  `interprets` is asked. Conflating them was a TMS-1 mistake
  (DEC-068); a shared IR does not un-make it.
- **No DL closure.** Sharing an IR with an OWL frontend is not
  adopting OWL semantics. The fragment stays closed-world,
  stratified, PTIME, with OWL RL as a ceiling rather than a target.
- **Summaries stay out of the ontology.** Anything that is an
  aggregate, derivation, or summary of something else stays as the
  something else, whatever level of the IR it appears at.

---

## 9. Open questions

1. **Does the non-dominated-set unification survive?** Four sites,
   four orders (§3.3). If the orders have materially different shapes
   — one a preorder, one with ties needing separate treatment, one
   needing the separating clause returned — the unification is
   cosmetic. Test by expressing all four against one signature before
   committing it to the core.
2. **Is there a second frontend for scoped completeness?** It passes
   the gate on lowering correctness, but if only TMS ever asserts
   `complete(rel, σ)` it may belong in a module rather than the core.
3. **Link-time stratification checking: how precise?** Declaring
   negation and recursion per relation may reject safe linkages
   (spurious cycles through relations that are in fact stratified
   apart). Too coarse and it blocks legitimate composition; too fine
   and the declaration becomes the program. Check the Flix line
   (§5.1) before inventing a scheme.
4. **Does the extended level survive round-tripping?** Persisting the
   legible level assumes lowering is deterministic from it. If two
   extended-level programs lower to the same core program, which one
   does the audit render?
5. **Module granularity.** Per-domain, per-frontend, or per-data-
   product? P6 says local additions must not require global
   coordination; that constrains granularity but does not fix it.
6. **Deletion behaviour per algebra.** The seven-part contract
   requires each instance to declare whether deletion is incremental
   or requires recomputing the affected stratum. Which of the current
   readings has actually declared it? DBSP's Z-sets (§11) are the
   strongest available answer and may make the question moot for the
   readings that fit a group structure — min/max does not.
7. **Is the mechanized spec the normative artefact, or a shadow of
   it?** If a Lean development and `ovm/*.dl` both exist, one of them
   is authoritative. Making the proof normative is the stronger
   position and the larger commitment; making it a shadow risks the
   two drifting, which is worse than not having it.

---

## 10. Sequencing

Cheapest and most informative first. Each step's output is the next
step's test.

1. **Write the invariant list and the module declaration form**
   (§3.1, §5.1). Engine-independent, small, and it is what step 2 is
   tested against.
2. **Express one small program from each existing frontend in the
   candidate core** — a TMS claim program, an ODRL/due2 policy, a
   slice of `linkml-entailment.dl`. Constructs that do not fit *name*
   the extensions. This is the gate applied empirically instead of
   argued, and it settles open question 1 and most of 2.
3. **Pin the conformance suite** (§7). Programs plus expected
   results. This is what makes engine deferral a procedure.
4. **Persist the extended level** for generated programs (§6), with
   content addressing and the no-edit rule enforced by the store, not
   by convention.
5. **Only then** evaluate engines against the suite.

### The alternative, kept visible

**No shared core at all**: per-domain languages, sharing only the
store. Cheaper today, and it is the *right* answer if the frontends
turn out to be disjoint in constructs — a core that three frontends
each use one-third of is a worse artefact than three honest
languages. Step 2 is precisely the experiment that decides between
the two, which is the strongest reason to run it before writing any
IR.

A third position, weaker but worth naming: **shared core, no module
system** — one core plus a fixed set of built-in extensions, closed.
Simpler to keep correct, and it forfeits P6. Reasonable if the
frontend set is genuinely fixed. It is not.

---

## 11. Prior art

Named where the design leans on a result, not as a bibliography.

- **Typed multi-level Datalog IR; separate compilation and partial
  linking; first-class containers.** Klopp, Erdweg & Pacak (OOPSLA
  2024); Klopp, Pacak & Erdweg (GPCE 2024); Xu, Klopp & Erdweg
  (ECOOP 2025). JGU Mainz. The IR-with-extensions shape, the
  executability guarantee, and the module interface.
- **Provenance semirings.** Green, Karvounarakis & Tannen (PODS
  2007); fixed-point caveat in Dannert, Grädel, Naaf & Tannen (2021).
  The seven-part contract in §3.1 is this result made into an
  interface.
- **Skyline / non-dominated sets.** Börzsönyi et al. (2001). The
  operation behind §3.3's first candidate.
- **Lattice semantics and first-class programs.** Flix — Madsen, Yee
  & Lothák (PLDI 2016) for Datalog over user-defined lattices with
  monotone transfer and filter functions; Madsen & Lothák (2020) for
  Datalog programs as values; Starup, Madsen & Lothák (2023) for
  stratification checking of composed programs. The closest existing
  language to §3.4's *in* column, and JVM-hosted rather than Rust.
- **Incremental view maintenance as algebra.** DBSP — Budiu, Chajed,
  McSherry, Ryzhyk & Tannen (VLDB 2023, best paper; VLDBJ 2025).
  Z-sets give insertions and deletions uniform treatment, and
  recursive queries compile to circuits using semi-naive evaluation
  internally. Same Tannen as the provenance line; the algebraic
  substrate is shared. Relevant to open question 6 and to making
  grounding drift continuous rather than batch.
- **Comparative interface references, not dependencies.** Scallop's
  pluggable provenance interface; Strata/K (semiring-parameterized
  Datalog, JSON IR as source of truth with a published schema,
  naive-vs-semi-naive and Soufflé differentials in CI) as an
  existence proof for §6 and §7 rather than a candidate engine.
- **Interactive debugging of Datalog programs.** Pacak & Erdweg
  (OOPSLA 2023). Relevant to the explanation surface, which currently
  explains in terms of claims and has no way to walk a derivation.
- **Reasoning surfaces worth copying, not the systems.** Locy
  (rustic-ai/uni-db) layers Datalog-style recursive rules over a
  property graph and exposes `ASSUME`, `ABDUCE`, `EXPLAIN RULE` and
  `DERIVE`. Its defeat mechanism is a numeric `PRIORITY` per clause
  and its modules are namespaces — both weaker than what §3.1 and
  §5.1 require — but the surface inventory is instructive, and
  abduction in particular answers a question this design currently
  only estimates.
- **Convergent evidence from three Rust systems.** Strata/K, Locy,
  and mnesticDB share no code and arrive at the same shape: a
  semi-naive fixpoint over annotated tuples, with the annotation an
  algebra rather than a boolean. That shape, not any of the three
  implementations, is what §3.3's second candidate names.

---

## Changelog

| Date | Change |
|------|--------|
| 2026-09-13 | First draft. Consolidates `logical-architecture.md` §12 (OVM as substrate), `formal-model.md` §§1–6 (invariants, provenance algebra, AAG, the closed/open seam), `cozoscript-extensions.md` (skyline, scoped completeness, the generic-vs-policy test) and `tms-rule-representation.md` §8 (program as artefact, host language, engines) into a single proposal: small core, open modules, IR as the invariant. |
