# TMS — Formal Model

*The semantic spine. Names what the schemas and OVM rules together
are. Not a proof document; not an academic appendix. Consult this
when you need to reason about an invariant, a semiring reading, or
which artefact carries which part of the model.*

This document is deliberately thin. The authoritative forms are:

- **[`../schemas/tms/`](../schemas/tms/)** — LinkML schemas. M2
  metamodel (`tms-meta.yaml`), M1 upper vocabulary (`tms.yaml`), M1
  physical layer (`physical-layer.yaml`). Per DEC-091 / DEC-094 these
  are the canonical authoring source; Pydantic / OWL / SHACL / SQL
  DDL are emit-only projections.
- **[`../ovm/`](../ovm/)** — OVM Datalog programs. Per DEC-098 these
  are the canonical operational semantics. `linkml-entailment.dl`
  carries schema entailment; `situations.dl` carries resolution
  (concept kind, binding antichain, AAG status, agent visibility).
  SQL implementations trace from here.

Anything claimed below is enforced in one of those two artefacts, or
in the architecture docs they project into
([`logical-architecture.md`](logical-architecture.md),
[`technical-architecture.md`](technical-architecture.md)). This file
is the semantic spine and index, not a substitute source. In the core
document ladder it follows the logical architecture: it restates the
model's load-bearing invariants and proof structure compactly before
the replaceable implementation posture in
[`technical-architecture.md`](technical-architecture.md).

---

## 1. The six invariants

Six load-bearing properties the model commits to. Each is enforced
mechanically; the right-hand column names where.

| # | Invariant | Enforced in |
|---|---|---|
| **P1** | Changes at one level (intent / concept / logical / physical) do not force changes at another. Layers are decoupled at the schema. | `schemas/tms/tms.yaml` layer separation; LinkML inheritance shape |
| **P2** | From any concept, the assets that interpret it are enumerable; from any asset, the concepts it interprets are enumerable. Bidirectional traversal is constant-time-bounded. | `tms2.meaning_edge` (source_id, target_id, edge_kind) indices |
| **P3** | No functional dependency from asset to binding — distinct agents may independently bind the same asset to different concepts under different σ. | Binding primary key includes (asset, concept, σ); `ovm/situations.dl` antichain rules |
| **P4** | Adding a binding never invalidates existing valid bindings. Facts are frozen; supersession is metadata, not deletion. | Append-only `tms2.meaning_edge` with `supersedes` pointer; no destructive UPDATE in loaders |
| **P5** | Every binding has non-null provenance. The graph never carries an authorless claim. | NOT NULL on `tms2.meaning_edge.provenance`; loader contract refuses anonymous rows |
| **P6** | Local additions require no global coordination. A new domain extends the graph without re-validating the rest. | Manifest-driven prefix allowlist (DEC-109); per-domain preflight gates; federation criterion §4 |

The architecture's correctness rests on these invariants. Tests in
`tests/bootstrap/` and the structural CQs
([`process/tms-graph-cqs.md`](process/tms-graph-cqs.md)) enforce them at build time.

---

## 2. The primitive function and its scope

The function the entire model is built around:

$$
\texttt{interprets} : S \times C \times \Sigma \rightharpoonup B
$$

where:

- $S$ — Assets (tables, columns, files, APIs) with a part-of partial
  order $(S, \sqsubseteq_S)$.
- $C$ — Concepts in a labeled graph $(C, R_C)$, $R_C \subseteq C
  \times C \times L$, $L = \{\texttt{broader}, \texttt{narrower},
  \texttt{partitive}, \texttt{associative}, \texttt{derivedFrom}\}$.
- $\Sigma$ — Scope records $\sigma = \langle \texttt{agent},
  \texttt{context}, \texttt{intent}, \texttt{validity}\rangle$
  carried as a single parameter with independently projectable
  fields.
- $B$ — Bindings with provenance, epistemic status, confidence,
  timestamp, and optional `supersedes`.

The function is **partial** ($\rightharpoonup$): gaps are meaningful.
A missing value is OPEN or BLOCKED depending on whether the candidate
set is asserted complete (§5). Totalizing the function would erase
the only signal the system has about silent incompleteness.

Full definition with all edge cases:
[`logical-architecture.md`](logical-architecture.md) §5. This file
does not duplicate the definitional prose.

---

## 3. The relevance function — ranking, not truth

Separate from `interprets`. Same domains, different output:

$$
\texttt{relevance} : C \times \Sigma \times \text{seed} \to \mathbb{Z}
$$

returns an integer penalty (lower = more relevant). Used for the
ranking surface (which concept best matches an unanchored intent?)
and for cheapest-proof selection in derivations (which staleness
path?).

`relevance` is a **factor product** over the weighted MeaningEdge
graph in the tropical $(\min, +)$ semiring. The factor potentials
are edge weights; integer-penalty arithmetic avoids floating-point
underflow at scale. The probability-domain product on $[0,1]$ is the
exponential shadow of the same factor graph; see §4.

The `relevance / interprets` split is load-bearing: `interprets`
returns a binding (or none); `relevance` returns a number used to
*order* candidates before `interprets` is asked. Conflating them was
a TMS-1 mistake; see DEC-068 (separation), DEC-092 (semiring framing
of the separation).

Full treatment: [`logical-architecture.md`](logical-architecture.md)
§5.

---

## 4. One proof structure, multiple semiring readings

The architecture's clearest unification. The factor graph of weighted
MeaningEdge rows plus the Datalog derivations on top is a single
provenance-annotated proof structure (Green, Karvounarakis & Tannen
2007). Four readings of *that* structure already appear in the model;
the aggregator is a parameter, the proof shape is not.

| Reading | Semiring | What it computes | Where |
|---|---|---|---|
| MAP ranking | Tropical $(\min, +)$ on integer penalties | Cheapest derivation = most relevant concept under σ | logical-arch §5 |
| Probability-domain readings | Viterbi $(\max, \times)$ and additive probability variants on $[0,1]$ | Exponential shadow of MAP; exactness depends on the chosen alternative-combination algebra | logical-arch §5 |
| Staleness aggregation | Tropical $(\min, +)$ on staleness penalties | Freshness: sum within a derivation, min across derivations | logical-arch §10 |
| Contestation antichain | Why-provenance filtered by the strength preorder | Maximal non-dominated set of bindings | logical-arch §10, §11 |

The discipline this names: when a new soft-layer computation enters
the system, identify *which semiring* it is rather than re-deriving a
parallel mechanism. The proof structure is authored once (factor
potentials on edges; derivation identity `usesInput(B, D, I)` on rule
heads); the aggregator is a parameter.

This is a framing commitment, not an engine commitment. Module A's
hand-SQL implements the tropical MAP reading directly; the OVM rules
carry the proof structure that the other readings reuse. Future
readings (top-k proofs, dual-number aggregators if a learned weight
enters) slot in at the same seam.

The parametric contract is the seven-part provenance-algebra shape
$(T, \bar{0}, \bar{1}, \oplus, \otimes, \ominus, \doteq)$: carrier,
zero, one, alternative-combination, conjunction-combination,
stratified-negation operation, and fixpoint saturation check. Each
instance must satisfy the commutative-semiring laws for
$(T, \oplus, \otimes, \bar{0}, \bar{1})$; under recursion it must be
idempotent / absorptive enough to converge or provide a sound
terminating $\doteq$; and it must declare whether deletion is
incremental or requires recomputing the affected stratum. Scalar
readings such as tropical MAP, Viterbi, additive probability, and
decay are lossy; top-k proofs is the path-preserving reading for
audit / explanation surfaces.

Source: Green, Karvounarakis & Tannen (2007). Provenance semirings.
*PODS '07.* Fixed-point caveat: Dannert, Grädel, Naaf & Tannen
(2021), *Semiring Provenance for Fixed-Point Logic*. Comparative
interface reference only, not a dependency: Scallop's pluggable
provenance interface (PLDI 2023 / NeurIPS 2021).

---

## 5. The four AAG outcomes

`interprets` is partial. The Asset-Anchored Graph (AAG) is the query
surface that surfaces partiality honestly:

| Outcome | Definition |
|---|---|
| **RESOLVED** | A single admissible binding under σ. |
| **CONTESTED** | Two or more admissible bindings that survive the strength preorder — the maximal antichain. Returned with separating priorities as computed attribution. |
| **BLOCKED** | No admissible binding, and `complete(candidate(σ, c), σ)` is asserted — the candidate set is known to be complete. The dead end is genuine. |
| **OPEN** | No admissible binding, and completeness is **not** asserted. The first-class acknowledgment that the closed-world assumption does not hold. |

The BLOCKED / OPEN split is the single largest semantic gain over
catalog-style systems. It is what makes silent incompleteness
visible. Without OPEN, every gap is reported as BLOCKED and the
system lies confidently.

Full state machine: [`logical-architecture.md`](logical-architecture.md)
§11. Datalog form: [`../ovm/situations.dl`](../ovm/situations.dl).

---

## 6. The closed-schema / open-facts seam

One sentence, because it is the single seam most likely to confuse a
careful reader (or an auditor):

> The model is **closed over the schema** and **open over the facts**,
> and `complete(rel, σ)` is the single point at which they meet.

The schema (M2 metamodel + M1 upper vocabulary + L5 physical layer)
is a closed world: a property the schema does not declare does not
exist. Schema entailment ([`../ovm/linkml-entailment.dl`](../ovm/linkml-entailment.dl))
runs over this closed shape. The facts (bindings, derivations,
encoded values) are an open world: the absence of a binding means
unknown, not false — unless `complete(rel, σ)` is explicitly asserted
for the relation in scope, at which point absence collapses to
known-absence.

`complete(rel, σ)` is therefore an external pipeline claim, not a
derivable fact. It is the one belief in the system that is not
recomputable from the graph (see ISS-150 for the maintenance
implications when it is materialized).

---

## 7. What lives where

The model is realized as artefacts in three places. Per the bread-
and-butter discipline, the architecture docs and this file are the
*orienting* layer; the schemas and OVM are the *authoritative* layer.

| Artefact | Role | Authoritative for |
|---|---|---|
| `schemas/tms/tms-meta.yaml` | M2 metamodel (LinkML) | Class shapes, slot definitions, FK relationships across layers |
| `schemas/tms/tms.yaml` | M1 upper vocabulary (LinkML) | Edge kinds, concept-relation labels, scope record shape |
| `schemas/tms/physical-layer.yaml` | M1 L5 schema (LinkML) | Physical asset shapes (table, column, foreign-key, encoded-value) |
| `ovm/linkml-entailment.dl` | Schema entailment program | What follows from a schema being well-formed (subsumption, FK closure) |
| `ovm/linkml-entailment.md` | Companion prose | Why each rule exists; bridge to LinkML constructs |
| `ovm/situations.dl` | Resolution program | Concept kind, agent ⊑_A visibility, binding antichain, AAG status, satisfies |
| `ovm/situations.md` | Companion prose | The decisions the situations program enforces (DEC-097) |
| `logical-architecture.md` §5 | `interprets` + `relevance` | The function shapes and their parameters |
| `logical-architecture.md` §10 | Freshness derivation | Per-derivation staleness; the in-semiring min/+ |
| `logical-architecture.md` §11 | AAG state machine | The four outcomes; collapse policies |
| `decisions.md` | Decision log | DEC-068, 091, 092, 094, 096, 097, 098 — load-bearing for the model |

If a claim appears in this file, it can be traced to one of these
artefacts. If it cannot, this file is wrong; fix this file, not the
artefact.

---

## 8. Deferred content

Several appendices from the academic-style draft do **not** graduate
into this file because they belong in a future paper, not in the
operational reference set. Named here so future readers know what is
not present:

- **Appendix A** (formal model — extended definitions; partiality of
  the interpretation function; factor product and the constraint
  semiring) — covered in `logical-architecture.md` §5 at the level of
  detail the architecture needs; full mathematical treatment deferred
  to a paper.
- **Appendix B** (identity formalism — role-based identity, levels of
  identity, perspectival isomorphism for data spaces) — covered
  implicitly in `logical-architecture.md` §6 and DEC-097; full
  formalism deferred.
- **Appendix D** (formal semantics outline — abstract syntax, model
  theory, central theorems, complexity, fragment boundary, proof
  obligations, mechanization path) — deferred. Not currently
  load-bearing for any implementation decision.
- **Appendix E** (bibliography) — see references below.

Source drafts are preserved at
[`archive/drafts/tms-formal-semantics-source.md`](archive/drafts/tms-formal-semantics-source.md)
when a future paper-authoring cycle resumes them.

---

## 9. References

The traditions whose conclusions the architecture relies on are
named in `FRAMING.md` (in `llm-policy-reasoning`), under *Shared Commitments*. The specific
provenance-semiring result that frames §4 above:

- **Green, T.J., Karvounarakis, G. & Tannen, V. (2007).** Provenance
  semirings. *PODS '07.*

Tradition-grounding references — Tarski, Montague, Ogden & Richards,
Saussure, Frege, Wittgenstein, Gärdenfors, Barwise & Seligman — are
discussed in `FRAMING.md` (in `llm-policy-reasoning`). Recent ontological-foundations work
(Guarino, Guizzardi, Mylopoulos) reaches the same architectural
conclusion from a different direction; see the same section.

---

## Changelog

| Date | Change |
|------|--------|
| 2026-06-29 | First proper authoring as a thin spine. Promoted from `drafts/tms-formal-semantics-source.md` per the doc-architecture sweep. Academic appendices (formal model A, identity B, formal-semantics outline D, bibliography E) explicitly deferred; source draft archived to `archive/drafts/` for a future paper cycle. |
