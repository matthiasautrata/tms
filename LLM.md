# LLM.md

Context for LLMs working on TMS (The Meaning Stack).

---

## What This Paper Argues

The gap between a business question and the data that answers it is not just large — it's *structured*. It passes through irreducible levels of meaning, each with its own reasoning. No single tool spans all levels. The infrastructure that does is the meaning stack.

The argument has a spine:

1. **The problem is universal and concrete.** An analyst can't get from "product basket profitability" to the right tables. Not because she lacks tools — because no tool bridges the meaning gap. (§1)

2. **Meaning has a formal structure.** Four independent intellectual traditions (model-theoretic, semiotic, structural, pragmatic) converge: the concept layer is epistemically necessary, multiple perspectives are fundamental, taxonomy generates meaning, and usage is evidence. This isn't philosophy for decoration — each tradition prescribes an architectural requirement. (§2)

3. **The gap has identifiable layers, but the real structure is richer.** Intent → concept → logical model → physical asset is a useful pedagogical model. The actual structure is a typed graph with partial ordering on abstraction — layers are the on-ramp, topology is the destination. The paper makes this move explicitly. (§3)

4. **Discovery is iterative, not lookup.** The analyst's question *evolves* through interaction with the semantic structure. Her final question may share only 30% of concepts with her initial question. The system must support this evolution, not just the initial formulation. Silent incompleteness — returning incomplete results the analyst doesn't know are incomplete — is worse than failure. (§4)

5. **The components exist; the integration doesn't.** Knowledge graphs, vocabulary standards, schema generators, vector similarity, LLMs — all proven individually. This is a systems integration challenge, not a research challenge. Current catalogs do lookup well; none support exploratory search where traversal reshapes the query. (§5)

6. **Any solution must satisfy specific invariants.** Multi-level reasoning independence, bidirectional traceability, multiple valid perspectives, monotonicity under extension (the HELOC test), audit as byproduct, federated evolution. (§6)

7. **Three starting strategies, one steady state.** Top-down (concept-first), bottom-up (asset-first), middle-out (use-case-first). We argue for middle-out in the general case because its failure modes are more recoverable. All converge on the same operating model. (§7)

8. **The economics are a hidden tax, not a new investment.** Data professionals spend 50–75% of time on discovery and preparation. The semantic layer eliminates this tax. The layer is a protocol teams contribute to, not a product a team owns. (§8)

9. **Return to the analyst.** Same person, same question, different experience. Satisfying but not utopian. (§9)

---

## Key Intellectual Moves

**Two-level precision.** The paper practices its own principle throughout: accessible version first (v1), precise version follows (v2). The composite definition of semantics has two formulations. The structural model starts as layers, reveals itself as topology. The title is the accessible name; semantic topology is the concept introduced within.

**Four traditions, one convergence.** Model-theoretic (Tarski/Montague): interpretation function I, different I = different semantics. Semiotic (Ogden & Richards): concept layer is epistemically necessary. Structural (Saussure/Frege): taxonomy generates meaning; sense/reference = multi-perspective. Pragmatic (Wittgenstein): meaning is use, justifies learning loop. Each tradition prescribes a concrete architectural requirement.

**Layers → topology reveal.** "The Meaning Stack" as title is a deliberate simplification. The paper introduces layers as intuitive model, then reveals the typed graph with partial order. "Semantic Topology" earns its literal mathematical meaning — studying which properties of meaning are preserved under transformation across this structure *is* topology.

**Silent incompleteness.** Named concept. The system fails not by returning errors but by returning results the analyst doesn't know are incomplete. This is the strongest motivation for the stack.

**Protocol, not product.** The semantic layer is not owned by a team. It's a protocol teams contribute to. Like a city's street grid — nobody builds all of it, everyone follows the codes.

---

## Working Stance

- **Skeptical.** Every claim must be defensible. If it can't survive a hostile reader, cut it.
- **Concise.** Every word earns its place. No filler, no hedging, no academic throat-clearing.
- **Concrete.** Examples over abstractions. The banking scenario grounds everything.
- **Honest.** Name failure modes before claiming success. Sober optimism, not hype.
- **Minimal.** If two things say the same thing, unify. If something can be derived, don't declare it.
- **Alternative-seeking.** If there's one framing, there's probably a better one. Consider at least two.

---

## Audience

Data leaders, CDOs, enterprise architects, senior analysts. Mildly technical. Must follow without ontology background. The reader should think "that's my problem" by the end of §1.

**Voice:** Story-driven. Concrete. Honest about difficulty. Sober optimism.

---

## How to Work on This Paper

**Before drafting a section:** Read its entry in OUTLINE.md (key messages), check ISSUES.md for relevant resolved and open issues, scan INSIGHTS.md for usable formulations.

**While drafting:** Follow OUTLINE.md key messages. Source every factual claim to REFERENCES.md. Use capability language (not technology names) outside §5. Maintain the narrative arc — each section should motivate the next.

**After drafting:** Check against resolved issues. Verify no technology leaks outside §5. Ask: would a CDO keep reading? Would a skeptical architect find a hole?

**When stuck on an open issue:** Don't resolve it silently in the draft. Flag it. Human decides.

**Personas** (adopt as needed, not formal roles):
- *Writer* — voice, narrative, audience calibration. Key test: would a CDO keep reading?
- *Architect* — conceptual soundness, formal grounding. Key test: does this claim follow from what precedes it?
- *Reviewer* — claim hygiene, source verification. Key test: can every claim survive a skeptical reader?
- *Researcher* — literature, evidence, competitive landscape. Key test: is there published evidence for or against this?

---

## Relationship to Other Projects

TMS is upstream of everything. It prescribes no technology. Downstream projects (Adalbert, Themis, RL2, Semantipolis) are possible implementations of principles established here. They inform examples and feasibility arguments but do not constrain the paper's claims.
