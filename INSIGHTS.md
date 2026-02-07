# Key Insights — Preserve These

Formulations and ideas from working discussions that should survive into the final paper.

---

## On Epistemology

> **Meaning is not a property of data. It's a relationship between data and a context of use.**

> **Metadata without ontology is just more data.**

> Properties at each level are irreducible to the level below. "Profitability" is not a column in any table. It *emerges* from combination.

> You cannot understand the solar system by examining rocks and trees and lakes on planet Earth.

## On What Semantics IS (Formal Grounding)

Four traditions, one convergence:

> **Model-theoretic:** Semantics is a mapping M = (D, I) — domain + interpretation function. Same symbols, different I = different semantics. This IS the multi-perspective problem, formalized.

> **Semiotic (Ogden & Richards):** Symbol ↔ concept ↔ referent. The connection between symbol and thing is INDIRECT — mediated by a concept held by an interpreter. The concept layer is epistemically necessary, not a convenience.

> **Structural (Saussure, Frege):** Meaning arises from difference and relationship. A taxonomy is a meaning-generating structure, not a filing cabinet. Frege's sense/reference distinction (1892) = our multi-perspective requirement. Same reference (the table), different senses (risk vs. finance interpretation). The multi-perspective problem has been a known property of meaning for 130 years.

> **Pragmatic (Wittgenstein):** "Meaning is use." Usage patterns are evidence for meaning. Justifies the learning loop.

Composite definition (working, v1):
> *Semantics is the structured relationship between symbols (data artifacts), the concepts they represent (domain understanding), and the real-world entities they refer to — as interpreted by specific agents for specific purposes.*

Alternative formulation (tighter, v2):
> *Semantics is the context-parameterized interpretation relation between representations and what they denote, sufficient to support valid inference.*

v2 is stronger because: (a) it avoids implying semantics is a layer or a thing — it's a *relation spanning layers*; (b) context/perspective is an explicit parameter, not a qualifier bolted on; (c) "sufficient to support valid inference" sets the bar — if your semantics doesn't let you reason correctly, it's not semantics, it's labeling. The four traditions (model-theoretic, semiotic, structural, pragmatic) remain the intellectual lineage for both.

**Presentation strategy:** Use both. v1 is the accessible version — read it, have a good informal understanding of what we mean. v2 is the precise version for readers who want formal grounding or want to look it up in the literature (cf. Lewis 1970 for context-parameterized interpretation). The paper practices its own principle: same concept, two levels of abstraction, both valid, neither reducible to the other.

This grounds every architectural claim: concept layer (semiotic triangle), multi-perspective (Frege), taxonomy as generative (Saussure), context-dependent interpretation (model theory), learning from use (Wittgenstein).

---

## On the Topology of Meaning (Is It a Stack?)

> The "layer" metaphor implies total ordering. But a physical table participates in multiple concepts, a concept connects to multiple physical and logical artifacts in different directions, and ontological facets are cross-cutting, not stackable. What we have is a **typed graph with a partial order on abstraction** — not a stack.

> Layers are the pedagogical model. The typed graph is the architectural truth. The paper should make this move explicitly: "We begin with layers because they're intuitive. The full picture is richer." This mirrors the two-definition strategy (v1 accessible, v2 precise) — the paper practices its own principle at every level.

> "The Meaning Stack" as title: deliberate simplification, not false claim. The stack is the on-ramp. The topology is the destination.

> **"Semantic Topology" earns its literal meaning here.** If the structure is a typed graph with partial ordering and cross-cutting facets — not a linear stack — then studying which properties of meaning are preserved under transformation across this structure *is* topology. The term stops being metaphorical. It's the mathematically correct name for what we're doing.

---

## On the Nature of the Gap

> The gap between intent and data is not just large — it's *structured*. It passes through identifiable levels, each with its own reasoning.

> The analyst's final question may share only 30% of its concepts with her initial question.

> **Refinement** is narrowing within scope. **Evolution** is growing new dimensions the analyst didn't anticipate. The system must support both.

> Silent incompleteness: the system doesn't fail by returning errors — it fails by returning incomplete results the analyst doesn't know are incomplete. This is worse than failure.

---

## On Discovery

> The system's job is not to answer the question. It's to accelerate the convergence from fuzzy intent to precise specification.

> Closer to how a reference librarian works than how a search engine works. The librarian helps you figure out what you're looking for, not just find what you asked for.

> Discovery requires three movements: vertical navigation (zoom), lateral discovery (stumble into the adjacent), and backtracking (this path is unproductive).

---

## On Adaptability

> The semantic layer must be monotonic under normal operation. Adding new concepts, products, or dimensions should never invalidate existing structure.

> The HELOC test: no Home Equity Line products today, introduced next year. Existing queries about auto loan profitability should work identically before and after.

---

## On Feasibility

> This is a systems integration challenge, not a fundamental research challenge.

> The components are proven. The integration is not.

> Current "context graph" approaches are logs-on-steroids. Context in our sense is prospective (what things ARE and COULD BE used for), not retrospective (what people DID).

---

## On Economics

> The semantic layer is not an investment in new capability. It's the elimination of a hidden tax that every data interaction currently pays.

---

## On Adoption

> The semantic layer is not a team's product. It's a protocol that teams contribute to.

> The difference between a living system and a documentation project is whether usage feeds back into the model.

> If using the semantic layer is harder than not using it, it will die regardless of how elegant it is.

---

## On Execution Strategy

> Routes A, B, C are starting strategies. Route D is the steady-state operating model they all converge toward.

> The choice is: which starting strategy gets you to steady state fastest given your constraints?

> Route C (Use-Case-First) is the underappreciated winner because it naturally produces the progressive refinement journey as a byproduct.

---

## On Naming and Framing

> "The Meaning Stack" is the accessible title. Semantic topology is the concept introduced within the paper — the study of which properties of meaning are preserved as data moves between representations, contexts, and levels of abstraction.

> The accessible name goes on the cover. The precise name is in the reader's head when they leave.

> TMS: The Meaning Stack. Topology Meets Semantics. Same acronym, two valid readings, each accurate from a different perspective. Which is, of course, exactly the point the paper makes.

---

## On Multiple Perspectives (Partially Resolved)

> Same data, different legitimate meanings for different users. Not ambiguity to resolve — reality to model.

> RDF models assertions ("X is true"), not interpretations ("X means Y to agent Z in context C"). The multi-perspective requirement asks for the latter. This is not a bug in RDF — it's a consequence of its design purpose.

> BUT: many practical semantic layer operations (taxonomy, structural mapping, lineage) are well-served by RDF. The limitation is specific to perspective-qualified interpretation.

> Possible concept: the interpretation function I could itself be a named, versioned artifact — a **"semantic lens"** — rather than a global implicit assumption. Different lenses over the same data yield different meaning. The lens is the unit of perspective.

[See ISSUES.md, ISSUE-01 for full analysis]

---

## Ideas for Downstream Architecture Papers (NOT for TMS)

These emerged from TMS discussions but belong in implementation-level documents.

> **The Semantic Lens.** The interpretation function I (from model theory) could be a named, versioned, first-class artifact. A lens defines how a specific agent or role maps symbols to meaning. "Risk lens" and "Finance lens" over the same physical tables yield different semantic interpretations. The lens is the unit of perspective. This could resolve ISSUE-01 in a backend-agnostic way — the lens is an abstraction that compiles to named graphs (RDF), attributed relationships (TypeDB), or view definitions (SQL) depending on infrastructure.
>
> **Editorial note:** This may be the most generative idea from the formal grounding session. It resolves the multi-perspective problem (ISSUE-01) without prescribing a backend. But it belongs in the architecture paper, not TMS. TMS establishes *why* multiple perspectives are fundamental; the lens concept is *how* to implement that requirement.

> **Composite definition as architectural driver.** The TMS composite definition of semantics directly prescribes architectural components:
> - Semiotic triangle → concept layer is mandatory, not optional
> - Model-theoretic I → interpretation functions must be explicit, named, plural
> - Saussure → taxonomy is a generative structure (not just labels)
> - Wittgenstein → usage telemetry feeds back into the model
> - Frege → the system must natively support multiple senses per reference
>
> Any architecture that omits any of these is semantically incomplete by the paper's own definition.

> **Semantic Topology as formal framework.** If we formalize: a semantic topology is a collection of meaning-preserving mappings between layers. A mapping is "meaning-preserving" if the topological invariants (bidirectional traceability, perspective independence, monotonicity) hold across the transformation. This gives us a test: does a proposed architecture preserve the topology? If adding a new layer or lens breaks an invariant, the architecture is unsound.
