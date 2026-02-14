# LLM.md

Context for LLMs working on TMS (The Meaning Stack).

---

## What This Paper Argues

The gap between a business question and the data that answers it is not just large — it's *structured*. It passes through irreducible levels of meaning, each with its own reasoning. No single tool spans all levels. The infrastructure that does is the meaning stack.

The argument has a spine:

1. **The problem is universal and concrete.** An analyst can't get from "product basket profitability" to the right tables. Not because she lacks tools — because no tool bridges the meaning gap. (§1)

2. **The gap has identifiable layers, but the real structure is richer.** Intent → concept → logical model → physical asset is a useful pedagogical model. The actual structure is a typed graph with partial ordering on abstraction — layers are the on-ramp, topology is the destination. The paper makes this move explicitly. (§2)

3. **Meaning has a formal structure.** Six independent intellectual traditions converge on a four-parameter interpretation function `interprets(agent, asset, concept, context)` — a partial function whose structure no tradition allows you to omit. Each tradition prescribes a concrete architectural requirement. (§3)

4. **Discovery is iterative, not lookup.** The analyst's question *evolves* through interaction with the semantic structure. Her final question may share only 30% of concepts with her initial question. Silent incompleteness — returning incomplete results the analyst doesn't know are incomplete — is worse than failure. (§4)

5. **The components exist; the integration doesn't.** Knowledge graphs, vocabulary standards, schema generators, vector similarity, LLMs — all proven individually. This is primarily a systems integration challenge, though some open questions (DL expressiveness, quality spaces, grounded information flow) are genuinely theoretical. Current catalogs do lookup well; none support exploratory search where traversal reshapes the query. (§5)

6. **Any solution must satisfy specific invariants.** Multi-level reasoning independence, bidirectional traceability, perspective coexistence, monotonicity under extension, audit as byproduct, federated evolution. Restated formally in §7 with a scoping note connecting the four-level thesis to the five formal domains. (§6–7)

7. **Three starting strategies, one steady state.** Top-down (concept-first), bottom-up (asset-first), middle-out (use-case-first). We argue for middle-out in the general case because its failure modes are more recoverable. All converge on the same operating model. (§8)

8. **Return to the analyst.** Same person, same question, different experience. Satisfying but not utopian. (§9–10)

---

## Key Intellectual Moves

**Two-level precision.** Accessible version first, precise version follows. The structural model starts as layers, reveals itself as topology. The title is the accessible name; semantic topology is the concept introduced within.

**Six traditions → one function.** Model-theoretic, semiotic, structural, pragmatic, conceptual-space, information-flow. Each tradition contributes a parameter no other provides. The convergence table in §3 makes this explicit.

**Grounded information flow.** Appendix A.7 composes Gärdenfors (geometric structure) with Barwise-Seligman (channel theory) to yield a criterion for when two interpretation bindings are "about the same thing": same quality space + constraint-preserving channel.

**Silent incompleteness.** Named concept. The system fails not by returning errors but by returning results the analyst doesn't know are incomplete. Strongest motivation for the stack.

**Protocol, not product.** The semantic layer is not owned by a team. It's a protocol teams contribute to. Like a city's street grid.

---

## Working Stance

- **Skeptical.** Every claim must be defensible. If it can't survive a hostile reader, cut it.
- **Concise.** Every word earns its place. No filler, no hedging, no academic throat-clearing.
- **Concrete.** Examples over abstractions. The banking scenario grounds everything.
- **Honest.** Name failure modes before claiming success. Sober optimism, not hype.
- **Minimal.** If two things say the same thing, unify. If something can be derived, don't declare it.

---

## Project Structure

```
tms-architecture.md — the paper (normative)
tms-discovery.md    — discovery as navigation in interpretation space (exploratory)
references.bib    — bibliography (BibTeX)
CLAUDE.md         — entry point, constraints table
LLM.md            — this file: argument spine, stance
Makefile           — build: figures → paper
figures/           — TikZ source for six figures
archive/           — prior explorations (c.md: tech comparison; tms-engine.md: delivery plan)
```

## Relationship to Other Projects

TMS is upstream of everything. It prescribes no technology. Downstream projects are possible implementations of principles established here.
