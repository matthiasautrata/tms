# The Meaning Stack — Extended Outline

**Working title:** *The Meaning Stack: Bridging Human Intent and Enterprise Data*

**Purpose:** Frame, motivate, and justify the need for semantic infrastructure that connects human intent to physical data assets through multiple irreducible layers of meaning. This paper precedes and motivates any specific architectural or standards-based proposal.

**Audience:** Data leaders, chief data officers, enterprise architects, senior analysts. Mildly technical. Must be able to follow without ontology background.

**Voice:** Story-driven, concrete, honest about difficulty. Examples over abstractions. Sober optimism — not hype, not academic.

**Relationship to other documents:**
- This paper comes FIRST — it frames the problem and motivates investment
- Downstream: specific architectural proposals (e.g., W3C standards-based approach, Semantipolis) become "mission alternatives" that implement the principles established here
- This paper prescribes NO specific standards or technologies

---

## 1. Opening: The Analyst's Monday Morning

**Format:** Narrative scene. Concrete, recognizable.

**Key messages:**
- An analyst receives a real business question: "Which product combinations are most profitable across our retail banking clients?"
- She knows this requires data from multiple systems. She doesn't know where it lives, what it's called, whether it's trustworthy, or whether she's allowed to use it.
- This is not a hypothetical edge case. This is the NORMAL state of most enterprises.
- The problem is not tooling. She has a catalog, a wiki, Slack. None of them bridge the gap between her question and the data.

**Tone:** Empathetic. The reader should think "that's me" or "that's my team."

**Considerations:**
- Must be specific enough to be credible (retail banking, product profitability)
- Must be general enough that non-banking readers see the pattern
- Avoid making the analyst seem incompetent — she's skilled, the environment fails her

---

## 2. Why Meaning Is the Problem

**Format:** Expository with examples. Build from the opening scene to general principles.

**Key messages:**

**2a. Meaning is not a property of data — it's a relationship.**
- The column `AMT` means nothing in isolation
- `AMT` in the context of "transaction amount in settlement currency for derivative trades" means something precise
- That meaning doesn't live in the column, the table, or the schema — it lives in the MAPPING between artifact and conceptual framework
- Implication: no amount of metadata annotation solves the problem unless annotations are grounded in a shared conceptual framework
- Tagging a column "customer address" is useless if the system doesn't formalize that "customer," "client," "counterparty," and "account holder" overlap in specific ways
- **Metadata without ontology is just more data**

**2b. Semantics has a formal definition — and it directly supports our architecture.**

*Presentation note:* This subsection carries more intellectual weight than the target audience requires in full. Strategy: lead with the composite definition and the five architectural implications (accessible core). Present the four traditions as a sidebar, callout box, or appendix for readers who want the grounding. The main narrative should feel like "here's why the concept layer isn't optional — four independent lines of argument say so" without requiring the reader to follow Tarski or Frege.

Four intellectual traditions define semantics, and all converge on points relevant to us:

- **Model-theoretic (Tarski, Montague):** Semantics is a mapping function from symbols to a domain of interpretation. M = (D, I) — a domain of things that exist, and an interpretation function assigning meaning to symbols. Critical insight: two systems with the same symbols but different interpretation functions I have DIFFERENT SEMANTICS. This is the multi-perspective problem stated formally. Same table, different I for risk vs. finance.

- **Semiotic (Ogden & Richards, 1923):** Meaning is a triadic relationship — symbol ↔ concept ↔ referent. The connection between symbol and real-world thing is INDIRECT — it passes through a concept held by an interpreter. The concept layer isn't optional; it's epistemically necessary. Without it, `CUST_ADDR_1` has no connection to a customer's postal address.

- **Structural (Saussure, Frege):** Meaning arises from difference and relationship within a system. "Customer" means what it means because it is NOT "prospect," "supplier," "employee." A taxonomy is not a filing system — it's a meaning-generating structure. And Frege's sense/reference distinction (1892) IS our multi-perspective problem: same reference (the table), different senses (how risk vs. finance interpret it).

- **Pragmatic (Wittgenstein):** "Meaning is use." Usage patterns contribute to meaning as evidence. Justifies the learning loop — observe how people use concepts, refine the model.

Composite definition for the paper:
> *Semantics is the structured relationship between symbols (data artifacts), the concepts they represent (domain understanding), and the real-world entities they refer to — as interpreted by specific agents for specific purposes.*

This directly grounds the architecture: the concept layer is necessary (semiotic triangle), multiple perspectives are fundamental (Frege), taxonomies generate meaning (Saussure), the interpretation function varies by context (model theory), and usage feedback improves the system (Wittgenstein).

**2c. Meaning is multi-level and irreducible.**
- "Profitability" is not a column in any table. It EMERGES from combining revenue, cost, allocation, time, and segmentation
- No amount of staring at `TXN_AMT` will surface "profitability"
- Each level contributes properties invisible to levels below
- A concept layer that's merely a label on a table isn't an abstraction — it's a tag
- A real concept layer lets you reason about "profitability" without knowing whether underlying data is in Snowflake, Oracle, or a CSV
- **Analogy: You cannot understand the solar system by examining rocks on Earth**

**2d. Meaning is contextual and perspectival.**
- The same physical dataset means different things to different users
- The transactions table is "revenue" to finance, "customer behavior" to marketing, "exposure" to risk
- This is NOT ambiguity to be eliminated — it's a genuine feature of complex organizations
- The semantic layer must support MULTIPLE VALID INTERPRETATIONS, not force a single canonical reading
- **Concepts are a graph with multiple valid traversal paths, not a tree**

**Considerations:**
- 2d has deep technical implications (see ISSUES.md — RDF/triples limitation), but note that 2b provides formal grounding for the multi-perspective requirement via Frege and model theory
- Keep examples grounded in the banking scenario from section 1
- The "irreducibility" point is the intellectual core — spend time here
- Resist the urge to jump to solutions; this section is about the nature of the problem

---

## 3. The Gap Is Structured and It Moves

**Format:** Return to the analyst. Show the layers concretely. Then show how the question itself evolves.

**Key messages:**

**3a. The intent-to-data gap has identifiable layers.**
Between "product basket profitability" and `SELECT SUM(txn_amt) FROM transactions`:
- Intent → business question: "Which combinations of lending products yield highest risk-adjusted return per client relationship?"
- Business question → domain concepts: loan products, transaction history, client relationships, cost allocation, risk metrics
- Domain concepts → logical models: card products vs. auto loans vs. mortgages (structurally different)
- Logical models → physical tables: specific tables, columns, systems, formats, access rules

Each translation step CHANGES THE NATURE of the problem:
- Step 1 is about clarifying what you're asking (epistemological)
- Step 2 is about knowing what kinds of things exist (ontological)
- Step 3 is about understanding structural variation (schematic)
- Step 4 is about locating concrete assets (operational)

No single tool spans all four.

**3b. The question evolves, not just refines.**
- Refinement = narrowing within scope ("profitability" → "risk-adjusted return on lending")
- Evolution = growing new dimensions the analyst didn't anticipate
- She discovers pricing varies by geography → profitability is geography-dependent → she now needs geographic data she didn't know she needed
- She discovers the distinction between product COMBINATIONS (what clients hold) and product BUNDLES (what the bank offers) — a distinction that didn't exist in her original question
- **The analyst's final question may share only 30% of its concepts with her initial question**

**3c. The system must accommodate evolution, not just the initial formulation.**
- If the system only supports the initial question, it fails SILENTLY — not by returning errors but by returning incomplete results the analyst doesn't know are incomplete
- This is worse than failure. It's invisible incompleteness.

**3d. Layers are the pedagogical model. The topology is richer.**
- The four-step decomposition above is a useful on-ramp: people understand stacks.
- But a physical table participates in multiple concepts, a concept connects to multiple physical and logical artifacts in different directions, and cross-cutting concerns (governance, provenance, quality) don't fit neatly into any single layer.
- What we actually have is a **typed graph with a partial order on abstraction** — some things strictly more concrete than others, many pairs incomparable, interesting relationships often lateral or diagonal.
- The paper should make this move explicitly: "We begin with layers because they're intuitive. The full picture is richer." This mirrors the two-definition strategy in §2b — accessible version first, precise version follows.
- (See ISSUE-02 for the full topology analysis: typed graph, partial order, fiber bundle, and why "Semantic Topology" earns its literal mathematical meaning.)

**Considerations:**
- The refinement vs. evolution distinction is important — don't conflate them
- "Silent incompleteness" is a powerful concept — worth naming explicitly
- The layer characterization (epistemological, ontological, schematic, operational) might be too academic for the audience. Test this. Maybe just name them without the philosophy labels.
- Section 3 now has a narrative arc: introduce layers (3a) → show they move (3b-3c) → reveal they're a simplification of something richer (3d). This is the right order.

---

## 4. The Fractal of Discovery

**Format:** Continue the analyst's story. Show how each layer reveals more layers.

**Key messages:**

**4a. Discovery is iterative, not lookup.**
- Auto loans in System A, mortgages in System B, credit cards modeled completely differently in System C
- Pricing in yet another system, segmented by geography that doesn't align with customer segmentation
- Each layer peeled reveals more layers
- Closer to how a reference librarian works than how a search engine works

**4b. The system must support three movements:**
- Vertical navigation: zoom in (concept → subconcepts → models → tables) and zoom out
- Lateral discovery: stumble into adjacent concepts that reshape the question ("I wasn't looking for geographic segmentation but now I need it")
- Backtracking: "this path isn't productive, let me try a different decomposition"

**4c. The working set accumulates and reshapes.**
- As the analyst explores, her "working set" of relevant concepts grows
- The working set isn't just larger — it's DIFFERENTLY ORGANIZED than what she started with
- She started with a flat list of needs; she now has a structured understanding of how concepts relate

**Considerations:**
- The fractal metaphor is evocative but must not become whimsical
- The reference librarian analogy is strong — consider making it more prominent
- This section could benefit from a visual (in later drafts): the analyst's evolving concept map

---

## 5. Is This Even Possible?

**Format:** Direct, honest assessment. What's proven, what's not, what the real risks are.

**Purpose:** Prevent the reader from checking out with "sounds great, can't be built."

**Key messages:**

**5a. Component existence — these pieces work individually:**
- Knowledge graphs at scale: Google Knowledge Graph, Wikidata, FIBO. Billions of queries answered daily using semantic structure.
- Vocabulary standards: SKOS, DCAT, PROV are mature W3C standards in production use. EU Open Data Portal runs on DCAT. BBC content management runs on linked data.
- Schema modeling with code generation: define once, derive many (schemas, validation, documentation). LinkML, JSON Schema demonstrate this.
- Vector similarity for semantic navigation: HNSW and similar — sub-millisecond, production technology in every search engine.
- LLMs for intent interpretation: translate fuzzy intent to structured queries. Not perfect, but good enough when combined with human validation.

**5b. What current tools do well, and where the gap remains:**
- Current data catalogs have made significant progress in search, natural language access, and AI-powered metadata enrichment. They excel at helping analysts find data assets that match a known query. Some (notably Collibra) now claim a "semantic layer" linking glossary terms to technical assets.
- The progressive refinement pattern — where navigating semantic structure reveals adjacent concepts, surfaces unexpected dimensions, and causes the analyst's question itself to evolve — represents a different interaction model. This is closer to Marchionini's exploratory search (2006) or Bates's berrypicking (1989) than to traditional information retrieval, and to our knowledge remains unsupported by current catalog products.
- The integrated stack: to our knowledge, no current product integrates the full loop from intent → concept → logical model → physical schema with bidirectional traceability across all levels.
- Multi-perspective semantic modeling: most tools assume one canonical meaning per asset. (See ISSUES.md ISSUE-16 for vendor survey and detailed gap analysis.)

**5c. Classification of the challenge:**
- This is a SYSTEMS INTEGRATION challenge, not a fundamental research challenge
- The risk is not "we don't know if this can work"
- The risk is "how long does integration take and will adoption follow"
- Same category as "build a modern data platform" — hard, uncertain timeline, but within engineering reach
- **Analogy: building a city transit system.** Trains exist, tracks exist, signaling exists. The hard part is integration, maintenance, and getting people to use it.

**5d. What about the AI hype?**
- Current "context graph" approaches capture provenance and usage patterns — what happened, who queried what, which assets co-occur. This is genuinely valuable for recommendation and lineage.
- What they do not capture is semantics and intent — what things ARE and COULD BE used for, as opposed to what people DID with them. These are complementary, not competing: usage evidence can *inform* a semantic layer, and a semantic layer can *ground* usage-based recommendations.
- LLMs amplify the problem: without semantic grounding, AI assistants make confident, plausible, wrong statements about data
- The semantic layer is not competing with AI — it's the SUBSTRATE that makes AI trustworthy on enterprise data

**Considerations:**
- This section must be honest, not salesy. Acknowledge real difficulty.
- The "context graph" critique should be sharp but not dismissive — some readers may be investing in exactly this
- The transit analogy is strong — consider extending it (zoning = governance, maps = discovery, tickets = contracts)

---

## 6. Properties Any Solution Must Have

**Format:** Concise, assertive. These are building codes, not suggestions.

**Key messages:**

**6a. Multi-level reasoning independence.**
You must be able to reason about "profitability" without resolving to tables. You must be able to reason about tables without knowing why someone wants them. Each level is autonomous.

**6b. Bidirectional traceability.**
From any concept → physical assets that serve it. From any physical asset → concepts it participates in. Both directions, always.

**6c. Multiple valid perspectives.**
Same data, different legitimate meanings for different users. Not ambiguity to resolve — reality to model.

**6d. Monotonicity under extension.**
Adding new concepts, products, dimensions, or data sources must NEVER invalidate existing structure. Only genuine reorganization (rare, intentional) should require rework.
- The HELOC test: No Home Equity Line products today. Introduced next year. How much changes?
  - New instance of existing concept → zero structural change
  - New subtype (HELOC as lending product) → taxonomy extension + new logical model; everything else untouched
  - New cross-cutting dimension (ESG risk) → additive, existing analyses remain valid
  - Structural reorganization (merge retail + commercial) → localized rework, not global cascade

**6e. Audit evidence as byproduct.**
Traceability and governance artifacts emerge from normal use. No separate documentation effort.

**6f. Federated evolution.**
Domains evolve independently while sharing meaning at boundaries. No global coordination required for local change.

**Considerations:**
- Keep this section tight — these are constraints, not a design document
- The monotonicity property and HELOC test are the most concrete and testable — lead with those
- Consider: are there invariants we're missing? (Add candidates to ISSUES.md)

---

## 7. How to Start

**Format:** Present routes honestly. Not equal alternatives — starting positions that converge.

**Key messages:**

**7a. There is no single correct entry point.**
Different organizations should choose differently based on their constraints, maturity, and urgency.

**7b. Three starting strategies:**

**Route A: Concept-First (Top-Down)**
- Start with taxonomy/ontology, map downward
- Best for: heavy regulatory pressure, fragmented vocabulary, multiple definitions of same concept
- Risk: slow visible value if not paired with delivery use cases
- Typical adopter: regulated financial institution under BCBS 239 remediation

**Route B: Asset-First (Bottom-Up)**
- Start with data products/contracts/policies, align upward
- Best for: strong data platform teams, existing catalog investments, desire for quick wins
- Risk: local optimization without coherent semantic backbone. "Paved paths to nowhere."
- Typical adopter: tech-forward organization with mature data engineering

**Route C: Use-Case-First (Middle-Out)**
- Start from 2-3 high-value business questions, build both upward and downward
- Best for: business urgency + limited transformation bandwidth
- Risk: uneven coverage unless patterns are deliberately extracted and generalized
- Typical adopter: organization where a specific business problem is driving the investment
- NOTE: We argue for Route C in the general case, for reasons we'll make explicit. See below for when other routes are indicated.

**7b-addendum. When NOT to use Route C:**
- Regulatory deadline requires comprehensive coverage on fixed timeline → Route A may be necessary
- Mature industry ontology already exists (FIBO, SNOMED) → Route B leverages existing investment
- Strong central data governance with mandate and budget → Route A can work and may be faster
- Use cases too narrow/similar to generate the breadth needed for a general semantic layer

**Why we still favor Route C:**
Routes A and B share a known failure mode: comprehensive artifacts nobody uses. Route C's failure modes (island effect, champion dependency, premature generalization) are *operational* problems with known mitigations. Route A/B's failure mode (unused artifacts) is an *adoption* problem, harder to fix after the fact. We favor the strategy whose failures are more recoverable.

**Critical caveat:** Route C requires *stronger* standards at the boundaries than Route A, precisely because the internals are loosely coupled. Without federation protocols and reconciliation cadence, use-case-first produces semantic silos worse than the data silos it replaces. The thin global sketch is not optional — it's what prevents Route C from degenerating into N incompatible micro-ontologies. (See ISSUE-18 for detailed contraindication criteria and failure scenarios.)

**7c. All routes converge on the same steady state:**
- Thin global semantic sketch (concepts, relationships, building codes)
- Iterative domain-by-domain implementation (mappings, models, quality profiles)
- Route D (Dual-Track Hybrid) is not a peer of A/B/C — it's the OPERATING MODEL they all converge toward
- The choice is: which starting strategy gets you to steady state fastest given YOUR constraints?

**Considerations:**
- Avoid false equivalence — make Route C's advantages clear while acknowledging its risks
- The "convergence" framing is important — readers should not think they're making an irreversible choice
- Consider adding: "How to tell which route is right for you" — 3-4 diagnostic questions

---

## 8. Why It's Worth It

**Format:** Economic argument, operating model, failure modes. Honest about costs.

**Key messages:**

**8a. The hidden tax.**
- Industry surveys consistently find that data professionals spend between half and three-quarters of their time on data discovery, preparation, and reconciliation rather than analysis [Crowdflower 2016, Figure Eight 2019, Gartner 2023]. Nearly half of all digital workers — not just data specialists — report difficulty finding the information they need [Gartner 2023].
- This is a tax on EVERY analytical project, compounding across the organization
- Even halving this tax produces immediate, measurable ROI
- **This is not an investment in new capability. It's the elimination of a hidden tax every data interaction currently pays.**
- NOTE: Do NOT use the "80%" figure. See ISSUE-15 for sourcing details and the Dodds (2020) circular-citation analysis.

**8b. The rework trap.**
- Two teams independently define "active customer" differently
- Every downstream artifact depending on either definition is suspect
- The cost isn't the duplicated work — it's reconciliation, delayed decisions, eroded trust
- Scales SUPERLINEARLY with organizational complexity

**8c. The regulatory floor.**
- Machine-readable lineage is not optional for regulated institutions (BCBS 239, RDARR)
- Choice: build it as infrastructure (serves discovery + governance + audit) or as compliance artifact (serves only auditors)
- Same investment, dramatically different return

**8d. Operating model sketch.**
- Concepts: owned by business (domain experts, not IT)
- Mappings: shared between domain teams and platform teams
- Infrastructure: owned by data platform
- Critical insight: the semantic layer is not a team's product. It's a PROTOCOL that teams contribute to.
- Like a city's street grid — no one team builds all of it, everyone benefits, everyone follows the codes

**8e. Failure modes (honest).**
- Ontology overdesign: modeling the world instead of solving problems. Cure: always tie concepts to use cases.
- Contract theater: formal agreements nobody reads or enforces. Cure: machine-readable, machine-enforced.
- Stale mappings: ontology says X, data says Y, nobody notices. Cure: automated consistency checks.
- Semantic drift without detection: silent incorrectness, the worst failure mode. Cure: continuous validation.
- Adoption collapse: system works but nobody uses it because Slack is easier. Cure: make the semantic layer the path of least resistance, not an additional step.
- AI hallucination from weak grounding: LLMs make confident wrong statements. Cure: semantic grounding is the substrate for trustworthy AI.

**Considerations:**
- "Hidden tax" figures now properly sourced (see ISSUE-15). Cite Crowdflower, Figure Eight, Gartner.
- The "protocol not product" insight is powerful — don't bury it
- Failure modes section must not be defensive. Present them as known risks with known mitigations.

---

## 9. Closing: Return to the Analyst

**Format:** Mirror the opening scene. Same analyst, same question, different experience.

**Key messages:**
- Monday afternoon. She starts at "product basket profitability"
- Navigates to related concepts. Discovers the combination/bundle distinction.
- Finds logical models across three domains. Traces to physical tables.
- Checks quality profiles. Confirms access.
- Her question evolved — the system supported the evolution instead of fighting it
- She still spends time on ANALYSIS. She no longer spends time on FINDING AND UNDERSTANDING.
- **That's the value.**

**Tone:** Satisfying but not utopian. She still has work to do. The system made the right work possible.

**Considerations:**
- Don't oversell. The closing should be credible, not magical.
- The contrast with the opening should be felt, not stated.

---

## Meta: What This Paper Does NOT Cover

Explicitly out of scope (addressed in downstream papers):
- Specific technology choices (RDF, LinkML, HNSW, etc.)
- Specific W3C or other standards
- Implementation architecture
- API or tool design
- Vendor comparisons

This paper is PROBLEM + PRINCIPLES + STRATEGIES. Solutions come next.
