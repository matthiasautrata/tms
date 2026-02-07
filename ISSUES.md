# Open Issues and Questions

Questions that need resolution before or during drafting. Not all need answers before writing begins — some will resolve through the writing process itself.

**Status taxonomy:**
- **Open** — unresolved design question
- **Partially resolved** — direction established, details remain
- **RESOLVED** — decision made, wording/approach agreed
- **RESOLVED — propagated** — decision made AND reflected in OUTLINE.md

*An issue marked RESOLVED but not yet propagated creates integration drift. Check before drafting.*

---

## Foundational / Architectural

### ISSUE-01: The RDF Multi-Perspective Problem
**Status:** Open — critical
**Source:** Discussion of section 2c (meaning is perspectival)

Standard RDF triples encode `(subject, predicate, object)`. "This table means X" is a triple. "This table means X *to the risk department*" requires a statement about a statement, qualified by perspective.

Available options in RDF:
- **Reification:** Create a node for the statement, attach perspective to it. Verbose, quadruples graph size.
- **Named graphs:** Partition into perspective-specific graphs. Workable but underspecified semantics. Every query becomes a graph-selection problem.
- **RDF-star:** Embed triples as subjects. Syntactically cleaner, still a patch. Uneven tool support.

None naturally express: "a physical asset participates in multiple semantic contexts simultaneously, each assigning different meaning."

**Formal grounding for why this matters:**
This is not a niche requirement. It's the central phenomenon of semantics itself:
- Model theory: semantics IS the interpretation function I. Multiple valid I over the same symbols = multiple perspectives. RDF has no native concept of interpretation function — it assumes one global assertion space.
- Frege (1892): same reference, different senses. This has been a known property of meaning for 130+ years.
- Ogden & Richards: meaning is mediated by concepts held by interpreters. Different interpreters, different concepts, different meaning. RDF triples have no interpreter parameter.

The RDF limitation is not a bug in RDF — it's a consequence of RDF modeling assertions ("X is true") rather than interpretations ("X means Y to agent Z in context C"). The multi-perspective requirement asks for the latter.

**Implications:**
- This may mean RDF is insufficient as the primary representation for the semantic layer
- Or it may mean the multi-perspective requirement needs a different modeling pattern (e.g., contexts as first-class entities, not qualifiers on triples)
- The W3C standards-based vision paper must address this honestly
- This is the strongest argument against "just use RDF" and deserves serious treatment
- BUT: we should not overstate this. Many practical semantic layer operations (taxonomy, structural mapping, lineage) are well-served by RDF. The limitation is specific to perspective-qualified interpretation.

**Possible resolutions:**
- Accept named graphs as "good enough" for most cases (pragmatic compromise)
- Use a hybrid approach: RDF for structural facts, a separate mechanism for perspective-qualified semantics
- Investigate property graphs (Neo4j-style) which handle this more naturally via typed, attributed edges
- Investigate TypeDB-style context modeling where relationships are first-class entities with attributes
- Design a custom abstraction that compiles to multiple backends
- Research: how does FIBO handle this? How does schema.org?
- Consider: the interpretation function I could itself be a named, versioned artifact — a "semantic lens" — rather than a global implicit assumption

**Sharpened framing (from discussion):**
98% of enterprise data stays relational. The semantic layer is a thin interpretive overlay, not a migration target. So the architecture question is not "what replaces RDF?" but "what sits alongside relational?" This reduces to:

1. **Relational** — where data lives. Immovable, non-negotiable.
2. **Something** — where interpretation lives. Must support parameterized I, must map bidirectionally to (1).
3. **RDF's role** — three possibilities:
   - (a) RDF *is* the "something" — runtime substrate for interpretation. Problem: perspectival semantics.
   - (b) RDF is a *spec language* that compiles to a more powerful target. Preserves standards ecosystem (SKOS, SHACL, OWL) at design time; runtime against relational could be views, policies, typed mappings.
   - (c) RDF handles the subset it's good at (taxonomy, structural facts) while a different mechanism handles perspective-qualified interpretation.

Options (b) and (c) are not mutually exclusive. The lens abstraction works with either: a lens is an interpretation function that compiles to whatever the runtime substrate requires.

**TMS scope:** Establish the requirement (parameterized I is non-negotiable), name the abstraction (the lens), acknowledge honestly that no single existing formalism satisfies it cleanly, and defer the compilation/runtime question to the architecture paper. The paper's credibility depends on not pretending RDF solves this while also not dismissing RDF's real strengths.

**Implementation-agnostic warning (from external review):**
The paper must state the *requirement* (multiple valid interpretations of the same asset) without implying a magical solution exists. Named graphs, RDF-star, TypeDB, and property graphs are all candidate implementations — each with tradeoffs. If the paper leans too hard on "Semantic Lenses" as a concept without a standard backing it, it risks sounding like vaporware. The right move: TMS establishes *why* multi-perspective is fundamental; candidate mechanisms belong in §5 (feasibility) and the downstream architecture paper. The concept of a "semantic lens" is preserved as an architectural idea (see INSIGHTS.md) but must not be presented as a solved problem.

---

### ISSUE-14: Formal Definition of Semantics
**Status:** RESOLVED — propagated (§2b contains composite definition and four-tradition grounding)
**Source:** Discussion about whether "semantics" has an established academic definition

Four traditions converge:
1. Model-theoretic (Tarski, Montague): semantics = interpretation function mapping symbols to domain
2. Semiotic (Ogden & Richards 1923): meaning = triadic relationship (symbol ↔ concept ↔ referent), mediated by interpreter
3. Structural (Saussure, Frege 1892): meaning from difference/relationship; same reference, different senses
4. Pragmatic (Wittgenstein): meaning is use

Composite definition for TMS:
> *Semantics is the structured relationship between symbols (data artifacts), the concepts they represent (domain understanding), and the real-world entities they refer to — as interpreted by specific agents for specific purposes.*

This definition directly grounds:
- Concept layer necessity (semiotic triangle)
- Multi-perspective requirement (Frege + model theory)
- Taxonomy as meaning-generating (Saussure)
- Learning from use (Wittgenstein)
- The RDF limitation (ISSUE-01) — RDF models assertions, not interpretations

Key references:
- Frege, "On Sense and Reference" (1892)
- Ogden & Richards, "The Meaning of Meaning" (1923)
- Saussure, "Course in General Linguistics" (1916)
- Gruber, "Toward Principles for the Design of Ontologies Used for Knowledge Sharing" (1993)
- Guarino et al., "What Is an Ontology?" in Handbook on Ontologies
- Guizzardi, "Semantics, Ontology and Explanation" (2023) — "Semantics is a function mapping elements in a domain of symbols to a semantic domain"

---

### ISSUE-02: Is "Layers" Even the Right Metaphor?
**Status:** Open — reframed, deeper than originally stated
**Source:** Discussion of section 3a (structured gap), further analysis of the topology

**Original question:** How many layers? Fixed or emergent?

**Reframed question:** Does meaning have a stack topology at all, or are we forcing a multi-dimensional structure into one dimension?

The "stack" metaphor implies a total ordering: physical < logical < concept < intent. But:
- A physical table participates in multiple concepts simultaneously (ISSUE-01)
- A concept like "customer" connects to physical tables, logical models, business questions, AND other concepts — in different directions
- Intent and business question don't always decompose cleanly
- Logical models can serve multiple concept domains at once
- Ontological facets (from Semantipolis work) refused to be a fourth layer — they turned out to be cross-cutting concerns

What we actually have: a **typed graph with a partial order on abstraction**. Some nodes are more concrete than others (physical < logical < conceptual is a defensible *tendency*), but not everything is comparable, and the interesting relationships are often lateral or diagonal.

**Alternative framings:**
1. **Typed graph** — nodes have types (physical, logical, conceptual, intentional), edges have types (implements, abstracts, relates-to, similar-to). No forced ordering.
2. **Partial order / lattice** — some things are strictly more abstract; many pairs are incomparable. Richer than a stack, still navigable.
3. **Multi-dimensional** — abstraction level is *one* axis. Perspective is another. Domain is a third. Time is a fourth. The stack collapses all of these into one.
4. **Fiber bundle** — base space is the data estate, fibers are interpretation structures at each point, parameterized by context.

**Implications for the paper:**
- "The Meaning Stack" is the title. If the structure isn't a stack, is the title misleading — or is it a deliberate simplification for accessibility?
- The *pedagogical* value of layers is real: it's how you explain the idea to someone for the first time. People understand stacks.
- The *architectural* truth may be: layers are the introductory model, the typed graph is the actual structure, and the paper should explicitly make this move. "We begin with layers because they're intuitive. The full picture is richer."
- This mirrors the two-definition strategy for semantics (v1 accessible, v2 precise). The paper could do the same for its structural model.

**Decision needed:** Does section 3 present layers as the model, or present layers as the accessible simplification and then reveal the actual topology? The latter is more honest and more interesting, but harder to write.

---

### ISSUE-03: Vocabulary Bootstrapping
**Status:** Open
**Source:** Practicality discussion

Before any execution strategy works, you need a seed taxonomy. Where does it come from?

Options:
- Industry-standard taxonomies (FIBO for finance, SNOMED for healthcare)
- Extracted from existing enterprise documentation
- LLM-generated from schema metadata (propose.py approach)
- Manual expert construction
- Some combination

Each has different cost, coverage, and quality profiles. This choice shapes everything downstream.

---

### ISSUE-04: Monotonicity — How Strong a Guarantee?
**Status:** Open
**Source:** Section 6d (HELOC test)

We assert that adding new concepts/products/dimensions should never invalidate existing structure. But:
- What about corrections? If a concept was WRONG, fixing it may break dependents.
- What about deprecation? Concepts that become obsolete.
- What about mergers/splits? Two concepts discovered to be the same, or one discovered to be two.

Pure monotonicity may be too strong. Maybe: "monotonic under EXTENSION, controlled migration under CORRECTION."

Need to distinguish:
- Additive changes (always safe)
- Corrective changes (require migration)
- Destructive changes (require governance process)

---

## Audience and Framing

### ISSUE-05: How Deep on Epistemology?
**Status:** Partially resolved
**Decision so far:** Deep enough for a mildly technical person. Examples and stories over academic precision.

Remaining question: Do we use the word "epistemology" at all? It's precise but alienating. Alternatives: "how meaning forms," "how we know what data means," "the knowledge problem."

---

### ISSUE-06: Banking-Specific vs. General
**Status:** Open
**Source:** Section 1 (opening scene)

The retail banking product profitability example is strong and specific. But:
- Does it limit the audience?
- Should we include a second, non-banking example (healthcare? supply chain?) to show generality?
- Or keep one example deep and note generality in a sidebar?

Recommendation: One deep example (banking), with 2-3 sentences noting the pattern applies to any complex organization. Depth beats breadth for persuasion.

---

### ISSUE-07: Relationship to "Context Graphs"
**Status:** Open
**Source:** Naming discussion

Industry is buzzing about "context graphs." Our position: these are logs-on-steroids — they record what happened, not what things mean.

Questions:
- Do we explicitly critique context graphs in the paper?
- Or do we position our approach without naming the competition?
- Risk of critique: alienates readers who've invested in context graphs
- Risk of silence: readers think we're unaware of the landscape

Recommendation: Brief, respectful differentiation. "Context as currently practiced captures usage patterns. Valuable, but insufficient. We address a different problem: the structure of meaning itself."

---

## Economics and Adoption

### ISSUE-08: The "60% Tax" Claim
**Status:** RESOLVED — propagated (via ISSUE-15; §8a uses sourced wording)
**Source:** Section 8a

Sourced and resolved. Use the defensible wording from ISSUE-15. Do NOT use the "80%" figure (debunked — see Dodds 2020). The Gartner 2023 "47% of digital workers" figure is actually stronger because it covers everyone, not just data specialists.

---

### ISSUE-09: Minimum Viable Semantic Layer
**Status:** Open
**Source:** Economics discussion

What's the smallest investment that starts paying for itself?

Candidates:
- SKOS vocabulary + physical table annotations + basic search (weeks of work, immediate discovery value)
- Single domain fully mapped concept → physical (months, proves architecture)
- Three use cases middle-out (months, proves business value)

The answer determines whether this is positioned as a transformation program or an incremental improvement. Both are valid but attract different sponsors.

---

### ISSUE-10: Operating Model — The Social Contract
**Status:** Open
**Source:** Section 8d

"The semantic layer is a protocol, not a product." Strong claim. But:
- Who enforces the protocol?
- What are the incentives for compliance?
- What happens when a domain team doesn't want to map?
- How does this interact with existing data governance structures?

The city metaphor helps (building codes, property deeds) but needs operationalization for the audience to believe it's workable.

---

## Positioning and Differentiation

### ISSUE-20: Explicit "What This Is Not" Distinctions
**Status:** Open
**Source:** External review #2

Two independent reviews suggest the paper needs explicit differentiation from the three most likely misreadings:

1. **vs. Data catalogs:** Search/find vs. meaning navigation that *reshapes the question*. Catalogs answer the query you bring; the meaning stack helps you discover you're asking the wrong query. (Marchionini's lookup vs. exploratory search.)

2. **vs. Context graphs:** Retrospective usage ("what happened") vs. prospective meaning ("what things ARE and COULD BE used for"). Complementary, not competing — but fundamentally different in kind.

3. **vs. Master Data Management:** Canonical instances ("the one true customer record") vs. multi-perspective interpretation ("customer means different things to risk and marketing, and both are correct"). MDM resolves ambiguity; the meaning stack models it.

**Placement:** Could live in §5 (feasibility/landscape), §2 (after defining what semantics IS), or as a sidebar. The differentiations are short — 2–3 sentences each — but preempt the most common objections.

**Note:** §5d already contains the context graph distinction informally. This issue asks whether to make all three explicit and prominent.

---

### ISSUE-21: AI Positioning — Mechanism, Not Just Claim
**Status:** Open — sharpens ISSUE-12
**Source:** External review #2

Current §5d says the semantic layer is "the substrate that makes AI trustworthy on enterprise data." Two reviewers flag this as vague without a mechanism.

Stronger formulation: *Semantic grounding enables LLMs to navigate meaning topology rather than hallucinate joins.* The distinction: without a semantic layer, an LLM choosing between tables relies on column name similarity and training priors. With one, it navigates typed relationships with provenance — the same structure a human expert uses, made machine-traversable.

This is still §5 territory (feasibility), not a central claim. But if we invoke AI at all, the mechanism must be specific enough to survive scrutiny. Either develop the pattern concretely or position AI as a *beneficiary* of semantic infrastructure, not a driver.

**Relates to:** ISSUE-12 (unchanged — still open)

---

## Technical Gaps

### ISSUE-11: Progressive Refinement UX
**Status:** Partially resolved — differentiation confirmed, academic grounding established
**Source:** Section 4 and feasibility discussion

Vendor survey (see ISSUE-16) confirms: current catalogs support search, NL query, and usage-based recommendations. None support structured semantic navigation where traversal reshapes the question.

Academic grounding: Bates's berrypicking (1989) and Marchionini's exploratory search (2006) describe exactly this interaction pattern. These are well-established in information science but have not been applied to enterprise data catalogs.

**Remaining open question:** What would the UX concretely look like? This is architecture/implementation territory, not TMS scope. TMS establishes *why* the pattern matters and *what* properties it must have (vertical navigation, lateral discovery, backtracking). The *how* belongs downstream.

---

### ISSUE-12: What "Semantic Grounding for AI" Actually Means
**Status:** Open
**Source:** Section 5d

We claim the semantic layer is the substrate for trustworthy AI on enterprise data. But:
- What does this look like concretely? RAG over the knowledge graph? Tool-use with semantic navigation? Constrained generation?
- Is this proven or speculative?
- How does it compare to other approaches (fine-tuning, RAG over documentation, etc.)?

This claim will attract scrutiny. Needs to be defensible.

---

## Claim Hygiene (from external review)

### ISSUE-15: Unsourced Core Claims
**Status:** RESOLVED — propagated (§8a updated with sourced wording)
**Source:** External review finding #1

The "80% of time cleaning data" claim is essentially folk wisdom. Dodds (2020) traced the citation chain: it's circular (IBM → HBR → IBM → Crowdflower) and the underlying surveys don't actually say 80%.

**Defensible sourced claims we CAN use:**
- Gartner 2023: "47% of digital workers struggle to find the information needed to effectively perform their jobs" — this is a Gartner press release from a named survey
- Crowdflower 2016: "60% of data scientist time on cleaning and organizing data" — actual survey data
- Crowdflower 2017: "51% of time on collecting, labeling, cleaning and organizing data" — note: dropped year over year
- IBM (via Redman/HBR): poor data quality costs the US economy ~$3.1 trillion/year
- Figure Eight 2019: "73.5% of technical respondents spend 25% or more of their time managing/cleaning/labeling data"

**Paper should use:**
> "Industry surveys consistently find that data professionals spend between half and three-quarters of their time on data discovery, preparation, and reconciliation rather than analysis [Crowdflower 2016, Gartner 2023]. Nearly half of all digital workers — not just data specialists — report difficulty finding the information they need [Gartner 2023]."

This is honest, sourced, and actually stronger than the unsourced "60%" because it covers both specialists AND general workers.

**Do NOT use:** The "80%" figure. It's not defensible and using it signals sloppy sourcing to anyone who checks.

---

### ISSUE-16: Absolute Novelty Claims
**Status:** RESOLVED — propagated (§5b rewritten with Marchionini/Bates framing)
**Source:** External review finding #2

"No vendor supports X" and "no existing tool supports iterative refinement" were too absolute. Surveyed Collibra, Alation, Atlan, DataHub, and newer entrants (Promethium, OvalEdge) as of early 2026.

**What current tools offer:**
- **Search + NL query:** All major vendors now support semantic/natural language search over catalog assets (Alation pioneered this; all have followed)
- **Recommendations:** Collibra's asset recommender (usage-based), Alation's Behavioral Analysis Engine (usage patterns)
- **AI enrichment:** Automated classification, description generation, metadata enrichment (Atlan, Collibra, Alation)
- **Agentic capabilities:** Alation's Agentic Platform (beta 2025) — AI agents for governance and documentation tasks
- **Conversational interfaces:** Promethium's "Mantra Data Answer Agent," Glean-style enterprise search
- **"Semantic layer":** Collibra now explicitly claims one — glossary terms linked to technical assets with lineage

**What no surveyed tool supports:**
The specific interaction pattern TMS describes: structured navigation through a concept hierarchy where *traversal itself reshapes the query*. Current tools answer the question you ask. They don't help you discover that you're asking the wrong question.

The distinction maps cleanly to Marchionini (2006): current catalogs support **lookup search** (finding known or approximately-known items) and increasingly **natural language Q&A**. They do not support **exploratory search** where the analyst's understanding evolves through interaction with semantic structure.

**Defensible wording for the paper:**
> "Current data catalogs have made significant progress in search, natural language access, and AI-powered metadata enrichment. They excel at helping analysts find data assets that match a known query. The progressive refinement pattern — where navigating semantic structure reveals adjacent concepts, surfaces unexpected dimensions, and causes the analyst's question itself to evolve — represents a different interaction model. This is closer to Marchionini's exploratory search (2006) or Bates's berrypicking (1989) than to traditional information retrieval, and to our knowledge remains unsupported by current catalog products."

This is honest, credits the competition, and identifies the specific gap without overclaiming.

Related to ISSUE-11 (Progressive Refinement UX).

---

### ISSUE-17: Scope Discipline — Neutral vs. Illustrative Standards
**Status:** RESOLVED — propagated (Option C: standards only in §5)
**Source:** External review finding #4

**Decision:** Standards appear ONLY in section 5 (feasibility) as existence proofs. Everywhere else, describe capabilities without naming specific standards.

**Implementation rule:** Sections 1–4, 6–9 use capability language ("a vocabulary standard," "a provenance mechanism," "a policy expression language"). Section 5 names SKOS, DCAT, PROV-O, ODRL, SHACL, LinkML etc. as evidence that each required capability has a mature, production-tested standard behind it.

**Rationale:** This avoids the contradiction of claiming technology neutrality while implicitly prescribing a W3C stack, and it concentrates the "this is buildable" evidence where readers skeptical of feasibility will look for it.

---

### ISSUE-18: Route C Bias
**Status:** RESOLVED — propagated (§7 now includes contraindications and defense)
**Source:** External review finding #7

Route C (Use-Case-First) is presented with favoritism. This is now an explicit, argued position with criteria and failure modes.

**Route C is indicated when:**
- Organization has no existing taxonomy or semantic infrastructure
- Political environment requires demonstrating business value before requesting investment
- Multiple competing priorities and limited governance budget
- Analyst teams are willing early adopters who can co-develop
- The goal is to prove the pattern, not to achieve comprehensive coverage quickly

**Route C is contraindicated when:**
- Regulatory deadline requires comprehensive coverage on a fixed timeline (Route A: top-down may be necessary)
- A mature industry ontology already exists for the domain (FIBO for finance, SNOMED for healthcare) — Route B (standards-first) leverages existing investment
- Organization has strong central data governance with mandate and budget — Route A can work here and may be faster
- Use cases are too narrow or too similar to generate the breadth needed for a general semantic layer

**Route C failure scenarios:**
- *Island effect:* Each use case builds its own local taxonomy; without deliberate reconciliation, the result is N incompatible micro-ontologies, not a semantic layer
- *Champion dependency:* If the sponsoring analyst or team moves on, the use-case-specific investment dies with them
- *Premature generalization:* Team extracts patterns from 2–3 use cases and declares them universal; later use cases reveal the abstraction was wrong
- *Scope creep:* Success with early use cases attracts demand faster than the semantic infrastructure can absorb; quality degrades

**Why we still favor Route C:**
Routes A and B have a known, well-documented failure mode: they produce comprehensive artifacts that nobody uses. Route C's failure modes (islands, champion dependency) are *operational* problems with known mitigations (reconciliation cadence, documentation standards). Route A/B's failure mode (unused artifacts) is a *adoption* problem that's harder to fix after the fact. We favor the strategy whose failures are more recoverable.

The paper should present this as: "We argue for Route C in the general case, for reasons we'll make explicit. Other starting points are appropriate under specific conditions."

---

## Narrative Structure

### ISSUE-19: Section Order — Theory After Diagnosis, Not Before
**Status:** RESOLVED
**Source:** External review + internal discussion

Current order: §1 (Pain) → §2 (Theory of meaning) → §3 (Structured gap) → §4 (Discovery)

Proposed reorder: §1 (Pain) → §3 (Diagnosis: here's why you're in pain) → §2 (Underlying cause: the nature of meaning) → §4 (How discovery should feel)

**Rationale:** Pedagogical. People follow stories; they resist theory. The current order breaks the narrative after §1 to deliver the densest section (four philosophical traditions). The reorder keeps the reader inside the analyst's experience through the diagnosis (§3: the gap is structured, the question evolves, silent incompleteness), then introduces theory as the *explanation* for the diagnosed problem — not as a prerequisite.

The theory becomes medicine the reader wants because they've just seen the disease. §2 answers "why is the gap structured this way?" instead of appearing before the reader knows the gap exists.

**Risk:** §3 currently references concepts from §2 (e.g., "irreducible levels of meaning"). The reorder requires §3 to be self-sufficient on first read, with §2 providing formal grounding afterward. This is achievable — §3's layer characterization (intent → concept → logical → physical) is intuitive without Frege.

**Decision needed:** Confirm reorder before drafting begins, since it affects the drafting sequence (currently §1 → §3 → §5 → §2).

---

## Naming

### ISSUE-13: Project / Paper Name
**Status:** RESOLVED — propagated

- **Code name:** TMS
- **Paper title:** "The Meaning Stack"
- **Deeper concept (introduced within the paper):** Semantic Topology — the study of which properties of meaning are preserved as data moves between representations, contexts, and levels of abstraction. Originally chosen as evocative framing, but now earns its literal mathematical meaning: if the structure of meaning is a typed graph with partial ordering and cross-cutting facets (not a linear stack), then studying invariants under transformation across this structure *is* topology. Introduce in section 2 or 6 as the formal name for what we're describing.
- **Folder:** `TMS`
