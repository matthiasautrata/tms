---
title: "The Meaning Stack"
subtitle: "Toward a Semantic Topology of Enterprise Data"
author: Data Publishing Team
date: 2026-02-09
version: 0.5
bibliography: references.bib
csl: chicago-author-date.csl
reference-section-title: References
---

**v0.5 — Working Document**

---

## Abstract

Enterprise data professionals routinely spend more than half their time not on analysis but on finding, interpreting, and reconciling data. This paper argues that the root cause is not a tooling gap but a meaning gap: a structured distance between human intent and the data that could answer it, spanning four distinct levels — intent, domain concepts, logical models, and physical assets. We show that this distance has properties that current tools (catalogs, glossaries, master data management) do not address: the analyst's question evolves through contact with data, meaning is irreducibly multi-level and perspectival, and the most consequential failures are silently incomplete results rather than visible errors.

Drawing on six intellectual traditions — model-theoretic semantics, semiotics, structural linguistics, pragmatic philosophy, conceptual space theory, and information flow theory — we derive a minimal formal model: a four-parameter interpretation function `interprets(agent, asset, concept, context)` whose structure no tradition allows you to omit. We identify six architectural properties any solution must satisfy — multi-level reasoning independence, bidirectional traceability, multiple valid perspectives, monotonicity under extension, audit evidence as byproduct, and federated evolution — and restate them as testable invariants. We survey existing components — knowledge graphs, vocabulary standards, schema-driven code generation, vector similarity, large language models — and argue that the challenge is primarily systems integration rather than fundamental research. We propose three implementation routes, analyze their failure modes, and argue that all converge on the same steady state: a thin global semantic sketch with federated domain-level implementation underneath. The resulting architecture, which we call a *semantic topology*, is the substrate that makes enterprise data navigable by humans and trustworthy for AI.

---

## 1. The Analyst's Monday Morning

An analyst at a large retail bank opens her laptop on a Monday morning to a request from the head of consumer lending: *Which product combinations are most profitable across our retail banking client base?*

She knows immediately that this will be hard — not because the question is unusual, but because it is ordinary. Questions like this arrive weekly. They are never simple.

She needs transaction data from at least three systems. She needs pricing information that lives somewhere in a fourth. She needs cost allocation figures that she suspects exist but has never used. She needs to understand how "profitability" is calculated — risk-adjusted or gross? Per account, per client, or per household? Over what time horizon?

She has tools. The bank spent heavily on a data catalog. There is a glossary. There are wikis that were current two years ago. Discussion forums where someone once answered a similar question. None of these bridge the gap between what she has been asked and the data that would answer it.

The catalog helps her find tables. But which tables? `TXN_DAILY_SNAP`, `TXN_MONTHLY_AGG`, `CUST_PRODUCT_XREF` — she can search, she can browse metadata, she can read column descriptions written by engineers who were thinking about storage, not about profitability. The descriptions tell her what the columns *contain*. They do not tell her what the columns *mean* in the context of her question.

She does not know, yet, that "product combinations" (what clients actually hold) and "product bundles" (what the bank offers as packages) are different things with different data sources. She will discover this in three days, and it will reshape her entire approach.

She does not know that pricing varies by geography in ways that make profitability geography-dependent — a dimension absent from her original question. She will discover this in four days.

She does not know that the cost allocation model she needs was rebuilt last quarter and now uses different segmentation logic. She will discover this when her numbers don't match a report from six months ago, and she will spend a day finding out why.

This is not a story about an analyst who lacks skill. She is experienced, capable, and persistent. This is a story about an environment that forces skilled people to spend most of their time on discovery and reconciliation rather than analysis. Industry surveys consistently find that data professionals spend between half and three-quarters of their time on exactly this — finding, preparing, and reconciling data rather than analyzing it [@crowdflower2016; @figureeight2019]. Nearly half of all digital workers, not just data specialists, report difficulty finding the information they need to do their jobs [@gartner2023].

The analyst's problem is not a tooling gap. It is a meaning gap. Between her question and the data that answers it lies a structured distance that no current tool fully bridges. Understanding the structure of that distance is the subject of this paper. We will begin with the intuitive image of a "meaning stack" — layers of translation between intent and data. But the true architecture, as we will show, is richer than any stack: a multi-dimensional structure we call a *semantic topology*, where meaning is preserved, transformed, and navigated across perspectives, levels of abstraction, and domains.

---

## 2. The Gap Is Structured — and It Moves

The distance between "product basket profitability" and the SQL query that eventually answers it is not just large. It is structured. It passes through identifiable levels, each requiring a different kind of reasoning.

Consider the steps the analyst must take.

First, she must clarify what she is actually asking. "Most profitable product combinations" could mean highest absolute margin, highest margin per client, highest risk-adjusted return, or highest lifetime value. This is not a data question. It is a question about intent — what decision will this analysis support? Until intent is sharp, no amount of data access helps.

Second, she must map her clarified question onto domain concepts. Risk-adjusted return requires revenue, cost, risk metrics, and a time horizon. Each of these is itself a concept with structure: revenue decomposes into interest income and fee income; cost requires an allocation model; risk metrics depend on product type. This is not a data question either. It is a question about what kinds of things exist in the business and how they relate.

Third, she must understand how those concepts are realized in actual data models. Auto loans, mortgages, and credit cards are structurally different — different products, different risk profiles, different system architectures. "Loan" is a concept; the three systems that hold loan data each implement it differently. This is a structural question — the relationship between an abstraction and its concrete representations.

Fourth, she must locate the physical assets: specific tables, columns, systems, formats, access permissions, refresh schedules, quality profiles. This is operational — the mechanics of actually getting data.

Each step changes the nature of the problem. Step one is about clarifying what you want to know. Step two is about understanding what kinds of things exist. Step three is about navigating structural variation across systems. Step four is about locating and accessing concrete assets.

![The four translation levels. Each requires a different kind of reasoning; no single tool spans all four.](figures/fig1-translation-levels.pdf)

No single tool spans all four: A data catalog handles step four well and step three partially. A business glossary touches step two but rarely with enough structure to reason over. Step one — clarifying intent — is almost entirely unsupported by current technology. The analyst performs it through conversation, intuition, and experience.

### The question evolves, not just refines

If the gap were merely large but static, it would be a one-time mapping problem. Map concepts to tables, publish the mappings, move on. But the gap moves.

Refinement is narrowing within scope. The analyst starts with "profitability" and refines to "risk-adjusted return on lending products." The question gets sharper, but its shape is preserved.

Evolution is different. Evolution occurs when the analyst discovers a dimension she did not anticipate. She learns that pricing varies by geography. Now profitability is geography-dependent. She needs geographic data she did not know she needed. The question has not narrowed — it has grown a new axis.

She discovers the distinction between product combinations (what clients hold) and product bundles (what the bank packages and markets). This distinction did not exist in her original question. It changes the structure of the analysis.

By the end of the week, the analyst's working question may share only 30% of its concepts with the question she started with on Monday. The question evolved through contact with the data landscape — not because she was confused, but because the problem is genuinely complex and understanding it requires exploration.

### Silent incompleteness

The deepest risk in this process is not failure. Failure is visible — a query returns an error, a table is missing, access is denied. The deepest risk is success that is silently incomplete.

The analyst runs a query. It returns results. The results look plausible. But the query missed a product line because it lives in a system she never found. Or the cost allocation model changed and nobody updated the documentation. Or "active client" means something different in the system she queried than in the system the head of consumer lending has in mind.

The report goes out. The numbers are wrong — not because of a bug, but because of an invisible gap in coverage or meaning. Nobody knows until someone downstream notices an inconsistency, if they notice at all.

Silent incompleteness is worse than failure. Failure prompts investigation. Incompleteness passes undetected.

### Layers are the on-ramp. The structure is richer.

The four-step decomposition above — intent, concepts, logical models, physical assets — is a useful way to understand the gap. People think in layers. The metaphor is intuitive.

But it is also a simplification. The actual structure of meaning in an enterprise is not a neat stack where each layer sits cleanly above the one below.

A physical table participates in multiple concepts simultaneously — the transactions table is revenue data to finance, customer behavior data to marketing, and exposure data to risk. A concept like "customer" connects not just downward to tables but laterally to other concepts ("account," "household," "relationship") and upward to multiple business questions. Cross-cutting concerns like data quality, governance, and provenance don't belong to any single layer — they apply across all of them.

In fact, these cross-cutting concerns form their own decomposition, orthogonal to abstraction level. At every level of the stack, four distinct questions arise: *What exists?* (inventory — catalogs, registries, discovery metadata), *What does it mean?* (semantics — concepts, taxonomies, interpretation bindings), *Is it trustworthy?* (evidence — quality metrics, lineage, provenance, profiling), and *Can I use it?* (governance — policies, contracts, access rules, obligations). Each question applies at every abstraction level: a physical table has an inventory entry, semantic bindings, quality evidence, and governance constraints, and so does a domain concept or a logical model. The four concern types and the four abstraction levels are independent axes. Collapsing either dimension onto the other — treating governance as a property of physical assets only, or treating semantics as a single layer — produces the blind spots that current tools exhibit.

What we actually have is closer to a typed graph with a partial order on abstraction. Some things are strictly more concrete than others — a physical table is more concrete than the concept of profitability, always. But many pairs are not comparable, and the most interesting relationships are often lateral or diagonal rather than strictly vertical.

![The stack is the on-ramp. The graph is the territory.](figures/fig2-stack-vs-topology.pdf)

We begin with layers because they are intuitive. The full picture is richer — a network of typed relationships across multiple dimensions of abstraction, perspective, and domain. We will return to this richer structure when we discuss the properties any solution must have. For now, the key insight is that the gap between intent and data is not a void to be crossed in a single leap. It is a structured space to be navigated — and the structure itself is what makes navigation possible.

---

## 3. Why Meaning Is the Problem

The previous section described a structured gap. This section explains why it exists — and why it is not an accident of poor tooling but a consequence of what meaning is.

### Meaning is not a property of data. It is a relationship.

The column `AMT` means nothing in isolation. `AMT` in the context of "transaction amount in settlement currency for derivative trades" means something precise. That meaning does not live in the column, the table, or the schema. It lives in the mapping between the data artifact and a conceptual framework held by someone who uses it.

This distinction matters because it determines what a solution must look like. If meaning were a property of data, the solution would be better metadata — richer descriptions, more tags, more documentation. Enterprises have tried this for decades. The result is metadata that is itself unintegrated, inconsistent, and incomplete. Metadata without a shared conceptual framework is just more data.

Tagging a column "customer address" is useful. But it is useless if the system cannot formalize that "customer," "client," "counterparty," and "account holder" overlap in specific, structured ways that differ by business context. The tag gives you a label. What you need is a web of relationships that makes the label meaningful.

### Meaning is multi-level and irreducible

"Profitability" is not a column in any table. It emerges from the combination of revenue, cost, allocation logic, time horizon, and segmentation. No amount of staring at `TXN_AMT` will surface "profitability" — that concept exists at a different level of abstraction, with properties invisible to the levels below it.

This is not a quirk of financial data. It is a general property of complex systems. Properties at each level of organization are irreducible to the level below. The behavior of a market cannot be derived from the properties of individual trades. The function of an organ cannot be derived from the chemistry of its cells. You cannot understand the solar system by examining rocks and trees and lakes on Earth.

In enterprise data, this irreducibility means that a concept layer is not a convenience — it is a necessity. A concept layer that merely labels tables is not an abstraction. It is a tag. A real concept layer lets you reason about "profitability" without knowing whether the underlying data is in Snowflake, Oracle, or a CSV file. It lets you ask "what contributes to profitability?" and get a structured answer that spans systems, schemas, and organizational boundaries.

### Meaning is contextual and perspectival

The same physical dataset means different things to different users. The transactions table is "revenue" to finance, "customer behavior" to marketing, and "exposure" to risk. This is not ambiguity to be eliminated. It is a genuine feature of complex organizations where the same underlying reality serves multiple legitimate purposes.

Any system that forces a single canonical interpretation — "this table means X, period" — is not modeling meaning. It is suppressing it. The semantic layer must support multiple valid interpretations of the same data, parameterized by the perspective of the user.

This requirement is not new. It has been a known property of meaning for over 130 years.

### Six traditions, one function

The claims above — that meaning is relational, multi-level, contextual, and perspectival — are not novel assertions. They are well-established conclusions from independent intellectual traditions spanning formal logic, linguistics, philosophy, cognitive science, and information theory. Each tradition contributes a specific, non-redundant architectural requirement. Taken together, they do not merely *motivate* the need for a semantic layer — they *derive* its minimal formal structure.

**Model-theoretic semantics** [@tarski1933; @montague1970] defines meaning as a mapping from symbols to a domain of interpretation: a model $\mathcal{M} = (D, I)$ where $D$ is the domain and $I$ is the interpretation function that assigns denotations to symbols. The critical insight: two systems with the same symbols but different interpretation functions have *different semantics*. Apply this to enterprise data: the same table, interpreted by the risk function and the finance function, means different things — not because someone made a mistake, but because the interpretation function differs. **Contribution to the function:** meaning requires an explicit interpretation function $I$. Any system that does not represent $I$ cannot distinguish different valid readings of the same data.

**The semiotic tradition** [@ogden1923] holds that the connection between a symbol and the thing it refers to is indirect — it passes through a concept held by an interpreter. There is no direct link between the column name `CUST_ADDR_1` and a customer's postal address. The link exists only through someone's understanding of what that column represents. **Contribution to the function:** the concept is a mandatory intermediate — a first-class parameter, not an optional annotation. The concept layer is epistemically necessary.

![The semiotic triangle applied to enterprise data. Without the concept vertex, the symbol has no connection to what it denotes.](figures/fig3-semiotic-triangle.pdf)

![Same reference, different senses. The multi-perspective requirement is not a design choice — it is a property of meaning itself.](figures/fig4-frege-sense-reference.pdf)

**Structural linguistics** [@saussure1916; @frege1892] establishes that meaning arises from difference and relationship within a system. "Customer" means what it means because it is *not* "prospect," *not* "supplier," *not* "employee." A taxonomy is not a filing cabinet. It is a meaning-generating structure — the relationships between concepts are what give individual concepts their meaning. Frege's distinction between sense and reference [-@frege1892] is precisely our multi-perspective requirement: the same reference (a data table), different senses (how different business functions interpret it). **Contribution to the function:** concepts form a relational structure (a graph), not a flat list. Isolated concepts are labels, not abstractions.

**Pragmatic philosophy** [@wittgenstein1953] holds that meaning is constituted by use. How people actually use a concept contributes to what it means. If analysts consistently navigate from "customer" to "household" to "relationship value," that pattern is evidence about meaning — evidence the system should capture and feed back into its model. **Contribution to the function:** interpretation is situated — it requires a context parameter that captures who is interpreting, for what purpose.

**Conceptual space theory** [@gardenfors2000; @gardenfors2014] provides a geometric account of how concepts organize into similarity structures. Gärdenfors argues that concepts are not arbitrary symbols but convex regions in quality-dimension spaces — and that meaning arises from proximity and betweenness within these spaces. For enterprise semantics, this provides a theoretical basis for the lateral discovery described in §4: navigating from "pricing" to "geographic segmentation" works because these concepts are geometrically *near* in the relevant quality dimensions, even though they have no direct taxonomic link. **Contribution to the function:** the concept graph has metric structure, not just logical structure. Similarity and adjacency are first-class properties.

**Information flow theory** [@barwise1997] formalizes how information moves across distributed systems through *channels* — structured connections between classifications (type systems) held by different agents. Barwise and Seligman's central insight is that information flow is always *relative to an analysis*: the same data carries different information depending on the regularities (constraints) the interpreter brings. This is the multi-perspective requirement given a mathematical foundation: interpretations are not just different opinions but different valid analyses of the same tokens through different classification systems. **Contribution to the function:** interpretation is agent-relative and channel-mediated. The interpreter is not an annotation on the result — it is a parameter of the function.

Recent work in ontological foundations confirms and sharpens this convergence. Guarino, Guizzardi, and Mylopoulos [-@guarino2020] argue that conceptual models are necessarily grounded in ontological commitments — and that making these commitments explicit through foundational ontologies is a prerequisite for semantic interoperability, not an optional refinement. The Unified Foundational Ontology (UFO) [@guizzardi2022ufo] provides a formal micro-theory infrastructure for exactly the kind of multi-perspective, multi-level modeling this paper requires: types, roles, relational properties, and the distinction between intrinsic and relational qualities are all first-class citizens. Guizzardi's argument [-@guizzardi2020fair] that semantic interoperability is impossible without both ontologies (as meaning contracts) and Ontology (as the discipline that grounds them) is, in essence, our claim stated from the ontological engineering side: without explicit interpretation structure, data integration is syntactic coincidence.

These six traditions converge not merely on a shared *definition* but on a shared *function signature*. Each tradition contributes a parameter that the others do not:

| Tradition | Contribution | Parameter |
|---|---|---|
| Model-theoretic semantics | Meaning requires an interpretation function | The function itself |
| Semiotics | Concepts are mandatory intermediates | **concept** |
| Structural linguistics | Concepts form a relational structure | The concept graph |
| Pragmatic philosophy | Interpretation is situated | **context** |
| Conceptual space theory | Concepts have metric structure | Similarity relations |
| Information flow theory | Interpretation is agent-relative | **agent** |

The minimal formalization satisfying all six requirements simultaneously is a four-parameter function:

> `interprets(agent, asset, concept, context) → binding`

where **agent** is the interpreting entity (a role, team, or system), **asset** is the data artifact being interpreted, **concept** is the domain abstraction through which interpretation passes, and **context** is the usage situation that selects which regularities apply. The function is not a design choice. It is the *minimal* structure that no tradition allows you to omit.

For readers who want a more compact statement: semantics is the context-parameterized interpretation relation between representations and what they denote, sufficient to support valid inference. If your semantic layer does not let you reason correctly, it is not doing semantics. It is labeling.

Any architecture that omits any of these parameters is, by this analysis, semantically incomplete: drop the agent and you cannot model multiple valid perspectives; drop the concept and you have metadata, not semantics; drop the context and you cannot distinguish regulatory reporting from campaign analysis; drop the relational structure and your concepts are tags, not abstractions.

We call the study of how these properties of meaning are preserved or lost as data moves between representations, contexts, and levels of abstraction *semantic topology*. The term is not purely metaphorical. If the structure of meaning is a typed graph with partial ordering and cross-cutting perspectives — not a linear stack — then the central question is which properties of meaning are invariant under transformation across this structure. That question is topological in character, even if a full formalization (spaces, continuity, homeomorphisms) remains future work. The accessible name is on the cover: the meaning stack. The precise name is semantic topology. Even the initials practice the principle — TMS reads as *The Meaning Stack* or *Topology Meets Semantics*, two valid interpretations of the same symbol, each accurate from a different perspective. Which is, of course, exactly the point.

---

## 4. The Fractal Nature of Discovery

Return to the analyst. She has clarified her question, identified the concepts she needs, and begun tracing them to data. What she finds is not a map. It is a territory that reveals more territory with every step.

Auto loans live in System A, mortgages in System B, credit cards are modeled entirely differently in System C. Pricing sits in a fourth system, segmented by geography that does not align with the customer segmentation used in the lending systems. Each layer peeled reveals more layers.

This experience is closer to how a reference librarian works than how a search engine works. A search engine takes a query and returns results. A reference librarian helps you figure out what you are actually looking for. She asks questions. She suggests adjacent resources you did not know existed. She tells you when your question contains an assumption that needs examining. The analyst navigating a complex data landscape needs a reference librarian, not a search engine.

### Three movements

Effective discovery through a semantic structure requires three distinct movements.

**Vertical navigation** is zooming: moving from a concept down to its subconcepts, logical models, and physical tables, or back up from a table to the concepts it serves. This is the movement most tools support today, at least partially. If you know the concept, you can sometimes find the table. If you have a table, you can sometimes find a description.

**Lateral discovery** is the more consequential movement. It is stumbling into the adjacent concept that reshapes the question. The analyst was not looking for geographic segmentation, but navigating from "pricing" to "pricing dimensions" reveals geography as a factor. She was not thinking about product bundles, but exploring "product" surfaces the distinction between what clients hold and what the bank sells. Lateral discovery is where evolution happens — where the question grows new dimensions.

**Backtracking** is the ability to recognize that a path is unproductive and return to an earlier point with new understanding. The analyst spent a day exploring a cost allocation model, only to discover it was rebuilt on different assumptions. She needs to back up not just operationally (close the spreadsheet) but conceptually (the assumptions she was building on are invalid). The system must support this without losing the knowledge gained from the dead end.

![Three movements through a concept graph: vertical navigation (blue), lateral discovery (orange), and backtracking from a dead end (red). The analyst's actual path is never the clean hierarchy.](figures/fig5-discovery-movements.pdf)

### The working set reshapes

As the analyst explores, her working set of relevant concepts grows. But it does not just grow — it reorganizes. She started with a flat list of needs: profitability data, product data, customer data. After a week of exploration, she has a structured understanding: profitability decomposes into revenue and cost, each with substructure; products relate to each other through bundles and combinations; customers exist at multiple levels of aggregation (account, individual, household); and geography cuts across everything.

The working set is not just larger. It is differently organized. The analyst now sees relationships that were invisible at the start — not because they were hidden, but because she did not yet have the conceptual framework to perceive them. Discovery through a semantic structure builds that framework incrementally.

This is the interaction pattern the paper calls progressive refinement: structured navigation through a concept hierarchy where traversal itself reshapes the question. It is well-described in information science — Bates called it berrypicking [-@bates1989], Marchionini called it exploratory search [-@marchionini2006] — but it has not been applied to enterprise data discovery. Current catalogs support lookup: finding data that matches a known query. Progressive refinement supports a different and more fundamental need: learning what query to ask.

---

## 5. Is This Even Possible?

A reasonable reader, at this point, might suspect that what has been described is a beautiful theory with no practical path to implementation. This section argues otherwise — with attention to what is proven, what is not, and where the real risks lie.

### The components exist

Every capability the meaning stack requires has been demonstrated individually, at scale, in production.

Knowledge graphs work. Google's Knowledge Graph [@singhal2012], Wikidata [@vrandecic2014], and the Financial Industry Business Ontology [@fibo] prove that semantic structure can be built, maintained, and queried at scale. Billions of queries are answered daily using semantic relationships.

Vocabulary and taxonomy standards are mature. SKOS [@w3c2009skos] provides a W3C-standard framework for managing concept hierarchies, equivalences, and associative relationships. DCAT [@w3c2024dcat] standardizes data catalog metadata. Both are in production use by government agencies, international organizations, and large enterprises.

Schema modeling with code generation is proven. Tools like LinkML [@moxon2023] allow a concept to be defined once and derived into multiple representations — JSON Schema, validation rules, SQL DDL, documentation — eliminating the manual synchronization that introduces semantic drift.

Vector similarity enables semantic navigation at interactive speed. The approximate nearest-neighbor algorithms that power modern search engines deliver sub-millisecond similarity queries over millions of items. This is the engine behind lateral discovery — finding concepts that are semantically adjacent to the one you are examining.

Large language models interpret fuzzy intent. They are imperfect, but when combined with structured semantic context, they can translate a business question into a navigable starting point. The semantic structure provides the guardrails that prevent the language model from hallucinating.

Provenance, validation, and policy expression all have mature standards. PROV-O [@w3c2013provo] tracks lineage. SHACL [@w3c2017shacl] validates graph structure. ODRL [@w3c2018odrl] expresses access policies in machine-readable form. These are not research prototypes. They are W3C Recommendations with multiple production implementations.

A candid assessment, however, must note what these standards do *not* cover. SKOS handles taxonomies well but lacks formal constraint expression — it can say that two concepts are related but cannot enforce structural rules about how they combine. PROV-O tracks the provenance of data artifacts but not the provenance of *interpretations* — it can tell you where a table came from but not why Risk and Marketing read it differently. DCAT describes datasets as catalog entries but not the concepts *within* them — it knows that a dataset exists, not what it means. The semantic topology this paper describes sits *over* these standards, not in place of them. It is the layer that connects vocabularies (SKOS) to data descriptions (DCAT) to lineage (PROV-O) to validation (SHACL) through a shared interpretation framework that none of them individually provides.

### Where the gap remains

The industry has moved beyond individual components. Since 2024, major platforms have converged on a recognizable pattern: warehouse-native semantic objects. Metrics, dimensions, and relationships are now governed schema-level artifacts — defined in YAML or SQL, versioned alongside tables, queryable through standard interfaces.[^semantic-convergence] Simultaneously, natural-language agent interfaces ground language model queries in these metric definitions, adding verified answers, prompt matching, and scoped instructions as guardrails. The knowledge-graph path remains active as well, with virtual-first implementations mapping SPARQL directly to SQL over relational sources, providing formal semantics and provenance without data movement.

[^semantic-convergence]: Representative implementations include Snowflake Semantic Views, Databricks Unity Catalog metric views, dbt Semantic Layer with MetricFlow, and Cube. Natural-language agent interfaces include Databricks Genie, Looker Conversational Analytics, and Power BI Copilot. Virtual knowledge graph implementations include Stardog and Ontop. The pattern is general; specific products are cited as evidence of convergence, not endorsement.

This is genuine progress. It solves the lookup case convincingly. An analyst who knows she wants risk-adjusted return on auto loans for the third quarter can now express that in natural language, receive governed SQL grounded in authoritative metric definitions, and trace the result to source tables with lineage. The metric layer handles steps three and four of the gap described in §2 — logical model to physical asset — and touches step one by accepting natural language as input. For known questions over governed metrics, the problem is approaching solved.

What this convergence does not address is the problem this paper is about. Metric layers assume the analyst's question is stable: she asks, the system answers. They do not support the interaction pattern described in §4, where the question evolves through contact with the data landscape — where discovering that pricing varies by geography restructures the entire analysis. These systems represent meaning as a fixed mapping from metric name to SQL query, authored by an engineer in YAML, with the agent, concept, and context parameters of the interpretation function hard-coded and invisible. The metric definition admits exactly one reading. It cannot represent that Risk and Marketing interpret the same data differently, because the definition encodes a single interpretation. It cannot represent that "profitability" decomposes into concepts with relational structure, because metrics are defined individually — not as a navigable graph. These systems optimize for answered questions. The harder problem is the question the analyst does not yet know how to ask.

The rapid proliferation itself creates a new problem. Metric definitions in one platform do not compose with those in another. Semantic objects in one warehouse are opaque to another's agent interface. Interchange initiatives — notably the Open Semantic Interchange effort — have emerged specifically to address this fragmentation, evidence that the interoperability problem described in this paper is now reproducing at the semantic layer itself. The gap has not been closed. It has migrated one level up.

The integrated loop from intent through concepts to logical models to physical schema, with bidirectional traceability across all levels, has been demonstrated in principle but not yet delivered at scale. The components are no longer just individually proven — they are being composed into metric layers and agent-grounding patterns. But the composition addresses lookup, not exploration. It addresses agreed-upon meaning, not contested or evolving meaning. Integration remains the hard part — and the metric-layer convergence has sharpened rather than resolved the question of what, exactly, integration requires. The companion design document (`tms-design.md`) shows how three of the gaps identified here can be closed: progressive refinement of answers through abstraction levels addresses the exploration problem; layer-scoped rules provide the constraint enforcement that metric layers lack; and grounding LLM context in resolved semantic structure rather than raw schema addresses the AI trustworthiness problem described below. The principles are those of this paper; the mechanisms are engineering choices that follow.

And there is one gap that cuts deeper than integration. Most tools assume a single canonical meaning per data asset, so multi-perspective interpretation is weakly supported. This is less a product bug than a limitation in dominant representation standards. RDF [@w3c2014rdf], the foundation of most linked data and knowledge graph implementations, is optimized for assertions: "X is true." It can represent interpretations — "X means Y to agent Z in context C" — but perspective is usually encoded as an added meta-layer. Named graphs, RDF-star [@w3c2023rdfstar], reification, and property graphs can all represent contextual meaning, with tradeoffs in verbosity, query complexity, tooling support, and inferential power.

The limitation may be deeper than RDF. The expressiveness-decidability tradeoff in Description Logic is well established: richer context-sensitive constructs often reduce decidability or tractability. Some authors, including Figay [-@figay2025], argue that OWL-centric formalisms are a poor fit for holarchic, perspective-dependent domains; we treat this as a convergent hypothesis, not a settled result. The broader tension between decidable inference and perspectival, multi-level semantics is well recognized in knowledge representation. Alternative approaches exist — type-theoretic databases [@typedb], category-theoretic formalisms, context-aware logics — but whether any current system provides first-class support for the multi-perspective requirement remains an open question.

This paper does not claim the problem is solved. It claims the problem is addressable. The key abstraction is an explicit interpretation function (a semantic lens) that parameterizes meaning by perspective. Whether that abstraction compiles to named graphs, attributed edges, materialized views, or something else is an implementation question. The architectural requirement is stable: represent *who sees what as meaning what*, not only *what is true*.

To make this concrete using the interpretation function derived in §3: the Risk function interprets the `TRANSACTIONS` table as *exposure* in the context of regulatory reporting — `interprets(Risk, TRANSACTIONS, exposure, regulatory-reporting)`. Marketing interprets the same table as *customer behavior* in the context of campaign analysis — `interprets(Marketing, TRANSACTIONS, customer-behavior, campaign-analysis)`. Both coexist. Neither overrides the other.

Each evaluation of the function produces an *interpretation binding* — a first-class object in the semantic layer that asserts: this agent, viewing this asset in this context, understands it as realizing this concept. The binding carries its own metadata: provenance (who created it and when), confidence (asserted vs. inferred vs. contested), and validity scope (does it hold enterprise-wide or only within a business unit). Because bindings are explicit and queryable, the system can answer questions that no current tool addresses: which assets realize a given concept, and for whom? Where do two agents' interpretations of the same asset diverge? If an asset changes, which interpretations are affected? The lens is what current systems lack: not the data, not the metadata, but the interpretation relation that connects them — and makes that connection navigable, auditable, and contestable. (§7 formalizes the domains and invariants.)

### The identity prerequisite

The semantic topology described in this paper assumes that entities within each domain can be reliably identified. When we write $A$ (agents), $S$ (assets), $C$ (concepts), we treat these as well-defined sets with decidable membership. This is a significant assumption, and in practice, establishing it is often as challenging as the semantic layer itself.

**Agent identity** requires organizational hierarchy to be represented with enough fidelity that "Risk" and "Market Risk" can be distinguished when their interpretations diverge, and unified when they should be treated as a single perspective. Enterprise org charts are notoriously fluid.

**Asset identity** is partially addressed by data lineage systems — if table A is derived from table B, the lineage graph establishes a relationship that aids identification. But cross-system asset identity — when is the "customer" table in the CRM the same logical entity as the "account holder" table in the ledger? — remains a challenge, especially in federated environments where no single authority controls the namespace.

**Entity identity** — the hardest case — is the subject of significant standardization effort. Legal Entity Identifiers (LEI) provide global unique identification for legal persons in financial services [@gleif]. Securities have ISINs (International Securities Identification Number) and CUSIPs. Master Data Management (MDM) frameworks attempt to resolve customer identity across systems. Yet adoption remains incomplete, and even where standards exist, the mapping from local identifiers to global identifiers is often missing or stale.

Identity resolution is itself a semantic challenge — determining that two representations refer to the same entity often requires understanding *what role that entity plays in a given context*. "Goldman Sachs Group, Inc." as counterparty in a derivative trade is the same legal entity as "Goldman Sachs" as issuer of a bond, but recognizing this equivalence requires reasoning about roles, not just string matching on names. Seen this way, identity is not merely a property-matching problem ("do these records share an LEI?") but a *relational* problem: two representations identify the same entity when they participate in compatible roles across contexts.

The semantic layer depends on identity resolution but does not provide it. This paper treats the sets $A$, $S$, and $C$ as given, with element identity well-defined. In practice, constructing these sets — especially $S$ in a federated environment with thousands of tables, files, and APIs — is itself a substantial semantic undertaking. The meaning stack requires entity resolution as a foundation. It is not a substitute for it.

Appendix B.5 provides a formal treatment showing how identity could be integrated into the TMS framework through role-based reasoning, without claiming that TMS solves the identity problem itself.

### What kind of challenge is this?

The meaning stack is primarily a systems integration challenge. The core components exist; the open question is whether they can be composed into a coherent whole and whether adoption follows. This places it in the same category as building a modern data platform, or a city transit system. Trains exist. Tracks exist. Signaling exists. The hard part is making them work together, keeping them maintained, and getting people to ride.

That said, some open questions are genuinely theoretical — whether Description Logic can faithfully represent perspectival semantics (§5), whether quality spaces for enterprise domains can be identified with enough rigor to ground geometric reasoning (Appendix A.5), and how grounded information flow composes at scale (Appendix A.7). These are research programs, not blockers: none of them must be resolved before useful infrastructure can be built, but all of them shape how far that infrastructure can eventually reach.

### What this is not

Three common misreadings are worth preempting.

**This is not a data catalog.** Data catalogs help analysts find assets that match a known query — search, browse, read descriptions. The meaning stack addresses a different problem: navigating a structured space of concepts where the act of navigation reshapes the query itself. Catalogs answer the question you bring. The meaning stack helps you discover you are asking the wrong question.

**This is not a context graph.** Context graphs capture retrospective usage patterns — what happened, who queried what, which assets co-occur. The meaning stack captures prospective semantics — what things *are* and what they *could be used for*. These are complementary: usage evidence informs semantics, and semantics grounds usage-based recommendations. But they are fundamentally different in kind.

**This is not master data management.** MDM aims to produce canonical instances — the one true customer record, the golden source. The meaning stack embraces the opposite insight: "customer" means different things to risk and marketing, and both interpretations are correct. MDM resolves ambiguity. The meaning stack models it.

### What about AI?

Current approaches to AI over enterprise data — often marketed as "context graphs" or "agentic data platforms" — capture provenance and usage patterns: what happened, who queried what, which assets co-occur. This is genuinely valuable for recommendations and lineage.

What these approaches do not capture is prospective semantics: what things *are* and what they *could be used for*, as opposed to what people *have done* with them. A context graph can tell you that analysts frequently query tables A, B, and C together. It cannot tell you *why* — what conceptual relationship connects them — or whether table D, which nobody has queried yet, belongs in the same analysis. These are complementary signals, not competing ones: usage evidence can inform a semantic layer, and a semantic layer can ground usage-based recommendations.

Without semantic grounding, AI assistants operating on enterprise data face a specific and predictable failure mode: they make confident, plausible, wrong statements. A language model asked about "customer profitability" will generate SQL that looks reasonable but may join the wrong tables, confuse product types, or miss an entire system. It does this not because the model is bad, but because it has no access to the semantic structure that a human expert carries in her head — the structure the meaning stack is designed to make explicit and machine-navigable.

The semantic layer is not competing with AI. It is the substrate that makes AI trustworthy on enterprise data. Semantic grounding enables language models to navigate typed relationships with provenance — the same structure a human expert uses, made machine-traversable — rather than relying on column name similarity and training priors. The operational principle is resolution before generation: the semantic structure resolves intent to context before any language model sees it, ensuring that AI operates on validated, rule-filtered, confidence-ranked content rather than on raw schema artifacts. This principle — resolve first, generate second — is the semantic layer's contribution to AI trustworthiness; the engineering mechanism for injecting resolved context into language-model prompts is detailed in the companion design document.

---

## 6. Properties Any Solution Must Have

Whatever form the meaning stack takes — whatever technologies implement it, whatever standards underlie it — it must satisfy certain properties. These are not design preferences. They are structural requirements that follow from the nature of the problem. Violate any of them, and the system will fail in ways that are difficult to diagnose and expensive to repair.

### Multi-level reasoning independence

You must be able to reason about "profitability" without resolving it to specific tables. You must be able to reason about tables without knowing why someone wants them. Each level of the meaning stack is autonomous — it has its own concepts, its own valid operations, its own internal consistency. The concept layer does not depend on the physical layer for its coherence, and vice versa.

This is not abstraction for elegance. It is a practical requirement. If reasoning about profitability requires knowing the table structure, then every schema change forces a reconceptualization of business concepts. If understanding a table requires knowing the business question it serves, then tables cannot be shared across questions. Independence between levels is what makes the system composable.

### Bidirectional traceability

From any concept, you must be able to reach the physical assets that serve it. From any physical asset, you must be able to reach the concepts it participates in. Both directions, always.

This is the property that eliminates silent incompleteness. If the analyst can navigate from "product profitability" downward through the concept hierarchy to every table that contributes, she can verify coverage. If she can navigate from a table upward to every concept it serves, she can assess impact when the table changes. Without bidirectional traceability, the system is a documentation project. With it, the system is a reasoning tool.

### Multiple valid perspectives

The same data must support different legitimate interpretations by different users. The transactions table is revenue to finance, behavior to marketing, exposure to risk. None of these is wrong. All must coexist.

This is not a feature to be added later. It is a foundational requirement that shapes the data model, the query semantics, and the governance structure. A system that assumes one canonical meaning per asset will eventually force one department's interpretation onto all others — creating the illusion of agreement while suppressing the diversity of meaning that the business actually requires.

### Monotonicity under extension

Adding new concepts, products, dimensions, or data sources must never invalidate existing structure. Only genuine reorganization — rare and intentional — should require rework.

Consider a concrete test. A retail bank has no Home Equity Line of Credit products today. Next year, it introduces HELOCs. How much of the existing semantic structure must change?

If HELOC is a new instance of an existing concept (a lending product), the answer is zero structural change — the new product inherits the existing concept's relationships and properties. If HELOC introduces a new subtype with distinct characteristics, the taxonomy extends and a new logical model is added, but existing analyses of auto loan profitability are untouched. If a new cross-cutting dimension emerges (say, ESG risk), it is additive — existing analyses remain valid with or without the new dimension.

The only case requiring significant rework is a genuine structural reorganization — merging retail and commercial banking divisions, for example. This is rare, intentional, and properly the subject of a governance process, not a cascading failure.

Monotonicity under extension is what distinguishes infrastructure from a project. Projects are built once. Infrastructure accommodates growth.

### Audit evidence as byproduct

Traceability and governance artifacts must emerge from normal use. If producing an audit trail requires a separate documentation effort, it will be incomplete, stale, or both.

In regulated industries, this is often not optional. For globally significant banks, BCBS 239 [@bcbs2013] establishes principles for accurate, complete, and timely risk data aggregation. In the euro area, the ECB's RDARR Guide [@ecb2024] sharpens these into an explicit requirement for complete data lineage at the attribute level, from capture to final reporting. (Other jurisdictions impose analogous but not identical requirements; the specifics vary.) The choice is not whether to produce this evidence, but whether to produce it as a natural byproduct of a working semantic layer or as a standalone compliance artifact. The former serves discovery, governance, and audit simultaneously. The latter serves only auditors — the same investment, dramatically different return.

### Federated evolution

Domains must be able to evolve independently while sharing meaning at boundaries. No global coordination should be required for local change.

This rules out any architecture that requires a single central team to approve all changes, or a single global model that must be updated atomically. The semantic layer is too large and too dynamic for centralized control. Domains own their concepts and mappings. Shared vocabulary at boundaries — the thin global sketch — is what enables interoperability without requiring uniformity.

---

## 7. A Minimal Formal Model

The six traditions in §3 derived a function signature. The properties in §6 stated requirements in prose. This section gives both precise form — defining the semantic domains, the interpretation function, and the six properties as testable invariants. The goal is not completeness but refutability: a formalization sharp enough that a proposed implementation can be checked against it.

### Semantic domains

Let the following sets be given:

- $A$ — **Agents**: roles, teams, or systems that interpret data (e.g., Risk, Marketing, a specific ML pipeline).
- $S$ — **Assets**: data artifacts at any granularity — tables, columns, files, API endpoints, reports.
- $C$ — **Concepts**: domain abstractions organized in a graph $(C, R_C)$ where $R_C \subseteq C \times C \times L$ and $L = \{\texttt{broader}, \texttt{narrower}, \texttt{partitive}, \texttt{associative}, \texttt{derivedFrom}\}$ is the set of relation labels. This is the meaning-generating structure: Saussure's point formalized.
- $X$ — **Contexts**: usage situations that select which regularities apply (e.g., regulatory reporting, campaign analysis, ad-hoc exploration).
- $B$ — **Bindings**: the range of the interpretation function.

### The interpretation function

$\texttt{interprets} : A \times S \times C \times X \rightharpoonup B$

The function is *partial* — not every combination of agent, asset, concept, and context yields a binding. Gaps are meaningful: they represent interpretations that have not been made (or have been withdrawn).

Each binding $b \in B$ carries metadata:

- $\texttt{provenance}(b)$: who created it, when, and on what authority.
- $\texttt{confidence}(b) \in \{\texttt{asserted}, \texttt{inferred}, \texttt{contested}\}$: the epistemic status.
- $\texttt{scope}(b)$: the organizational boundary within which $b$ is valid.
- $\texttt{valid\_from}(b)$, $\texttt{valid\_to}(b)$: temporal validity bounds (optional, defaults to unbounded). When interpretation validity changes over time — for instance, when business logic changes or cost allocation models are rebuilt — bindings carry explicit time bounds indicating the period during which the interpretation holds.[^temporal-evidence]

[^temporal-evidence]: Evidence about when interpretation validity changed can be harvested from usage patterns. If a context graph shows that analysts stopped querying table T through concept C after date D, that is evidence that $\texttt{valid\_to}$ should be set to D. The complementary relationship: context graphs provide retrospective evidence; temporal bindings provide prospective semantics. Both are needed.

### The abstraction order

Define a partial order $\leq$ on the set $\{\texttt{Intent}, \texttt{Concept}, \texttt{LogicalModel}, \texttt{PhysicalAsset}\}$:

$\texttt{PhysicalAsset} \leq \texttt{LogicalModel} \leq \texttt{Concept} \leq \texttt{Intent}$

This makes the "zooming" metaphor precise. Vertical navigation in §4 is movement along $\leq$. Multi-level reasoning independence (Property 1) is the requirement that reasoning at level $\ell$ does not require resolving to any $\ell' < \ell$.

**Progressive and cumulative refinement.** Movement along the abstraction order has a structural property relevant to the integration question raised in §5: refinement at each level *accumulates* rather than *replaces*. When an intent is resolved through the concept layer, the resulting conceptual structure persists through logical and physical resolution — it is not discarded once a more concrete level is reached. Each level transforms and specializes the representation, but the full provenance of the transformation remains traceable. This is not an implementation detail; it is a consequence of bidirectional traceability (P2) applied to multi-level resolution. If physical resolution could discard the conceptual structure that motivated it, P2 would fail — there would be no path from the physical artifact back to the concept it serves. The accumulation property is what makes progressive refinement (§4) architecturally sound rather than merely a description of analyst behavior.

**Scoping note.** The four levels are not four additional domains. They are a *classification over* $S$ and $C$: every asset has a level (physical assets and logical models are both elements of $S$, distinguished by a level assignment $\lambda: S \cup C \to \{\texttt{Intent}, \texttt{Concept}, \texttt{LogicalModel}, \texttt{PhysicalAsset}\}$). Intent-level elements are concepts whose $\lambda$-value is $\texttt{Intent}$; logical models are assets whose $\lambda$-value is $\texttt{LogicalModel}$. The interpretation function operates *across* levels — a binding connects elements at different $\lambda$-values — but the function signature does not need to mention $\lambda$ explicitly because the level is a property of its arguments, not an independent parameter. A richer formalization might promote $\lambda$ to a first-class typing discipline; the present model treats it as metadata on $S$ and $C$ to keep the core function minimal.

### Properties as invariants

The six properties from §6, restated as testable conditions:

**P1. Multi-level reasoning independence.** Changes at one level do not force changes at another:

$\forall\, c \in C,\, s \in S: \quad \texttt{change}(\texttt{schema}(s)) \not\Rightarrow \texttt{change}(c) \quad \wedge \quad \texttt{change}(\texttt{definition}(c)) \not\Rightarrow \texttt{change}(\texttt{schema}(s))$

**P2. Bidirectional traceability.** From any concept, the assets that realize it are enumerable; from any asset, the concepts it participates in are enumerable:

$\forall\, c \in C: \; \{ s \in S \mid \exists\, b \in B: b.\text{concept} = c \wedge b.\text{asset} = s \} \text{ is enumerable}$
$\forall\, s \in S: \; \{ c \in C \mid \exists\, b \in B: b.\text{asset} = s \wedge b.\text{concept} = c \} \text{ is enumerable}$

**P3. Perspective coexistence.** The system imposes no functional dependency from asset to binding. Distinct agents or contexts may independently bind the same asset to different concepts, and all resulting bindings are simultaneously valid:

$\forall\, s \in S,\, a_1, a_2 \in A,\, c_1, c_2 \in C,\, x_1, x_2 \in X:\;$
$\texttt{interprets}(a_1, s, c_1, x_1) = b_1 \;\wedge\; \texttt{interprets}(a_2, s, c_2, x_2) = b_2 \;\wedge\; (a_1, c_1, x_1) \neq (a_2, c_2, x_2)$
$\implies \texttt{valid}(b_1) \wedge \texttt{valid}(b_2) \quad \text{(no uniqueness constraint on } s \text{)}$

**P4. Monotonicity under extension.** Adding a binding does not invalidate existing bindings:

$\forall\, B,\, b_{\text{new}}: \quad b \in B \wedge \texttt{valid}(b, B) \implies \texttt{valid}(b, B \cup \{b_{\text{new}}\})$

**P5. Audit evidence.** Every binding has non-null provenance:

$\forall\, b \in B: \; \texttt{provenance}(b) \neq \bot$

**P6. Federated evolution.** Local additions require no global coordination:

$\forall\, \text{domain } D,\, c_{\text{local}} \in D: \quad \texttt{add}(c_{\text{local}}) \text{ requires no change to } C \setminus D$

These invariants are deliberately minimal. They do not prescribe implementation. They define the *contract* that any implementation must satisfy — and the *test* by which it can be evaluated. A system that satisfies P1–P6 is a semantic topology in the sense of this paper, regardless of whether it is built on RDF, property graphs, relational databases, or something else entirely.

---

## 8. How to Start

The properties above describe what the system must be. This section addresses a more immediate question: how to begin building it. There is no single correct entry point. Different organizations should choose differently based on their constraints, maturity, and urgency. But the starting strategies are not arbitrary — they have known strengths, known failure modes, and they converge on the same steady state.

### Route A: Concept-First (Top-Down)

Start with a taxonomy or ontology. Define the concepts that matter to the business, their relationships, and their hierarchical structure. Map downward to logical models and physical assets.

This is indicated when regulatory pressure demands comprehensive coverage (BCBS 239 [@bcbs2013] remediation), when vocabulary is fragmented across the organization (multiple definitions of "customer," "product," "transaction"), or when a mature industry ontology already exists and can be adopted rather than built from scratch.

The risk is well-documented: top-down efforts produce comprehensive artifacts that nobody uses. The ontology is complete, logically consistent, and irrelevant to the analyst's Monday morning because it was built by modelers, not by the people who need it. Slow visible value erodes sponsorship before the infrastructure matures.

### Route B: Asset-First (Bottom-Up)

Start with data products, contracts, or policies. Catalog the physical assets, enrich their metadata, and align upward toward shared concepts.

This is indicated when strong data platform teams exist, when there is significant prior investment in catalogs and metadata management, or when the organization demands quick wins to justify continued investment.

The risk is local optimization without coherence. Each domain catalogs its own assets, tags them with its own vocabulary, and declares victory. The result is paved paths to nowhere — well-documented data silos that still cannot interoperate because they lack shared concepts at the boundaries.

### Route C: Use-Case-First (Middle-Out)

Start with two or three high-value business questions that span at least two domains. Build the semantic structure needed to answer those questions — upward to concepts, downward to physical assets, and laterally to adjacent domains touched by the questions.

This is the starting strategy we favor in the general case, for reasons we will make explicit.

Route C is indicated when the organization has no existing taxonomy or semantic infrastructure, when the political environment requires demonstrating business value before requesting investment, when transformation bandwidth is limited, and when analyst teams are willing early adopters who can co-develop.

Route C is contraindicated when a regulatory deadline requires comprehensive coverage on a fixed timeline (Route A may be necessary), when a mature industry ontology already exists for the domain (Route A leverages existing concepts), when strong central governance has both mandate and budget (Route A can work and may be faster), or when available use cases are too narrow or too similar to generate the breadth needed for a general semantic layer.

### Why we favor Route C

Routes A and B share a known, well-documented failure mode: they produce comprehensive artifacts nobody uses. Route C's failure modes are different: local taxonomies that don't reconcile (the island effect), dependency on a champion who moves on, premature generalization from too few examples, or scope creep when early success attracts demand faster than infrastructure can absorb.

The distinction matters. Route A and B failures are *adoption* problems — the artifacts exist but nobody uses them, and persuading people to adopt unused infrastructure is the hardest organizational challenge in data management. Route C failures are *operational* problems — islands can be reconciled, champions can be replaced by documentation, premature abstractions can be revised. We favor the strategy whose failures are more recoverable.

The critical caveat: Route C requires *stronger* standards at the boundaries than Route A, precisely because its internals are loosely coupled. Without reconciliation cadence and federation protocols, use-case-first produces semantic silos worse than the data silos it was meant to cure. The thin global sketch — shared concepts, shared relationships, shared building codes — is not optional. It is what prevents Route C from degenerating into isolated micro-ontologies.

### All routes converge

The choice between routes is not permanent. It is a choice of starting point. All three converge on the same steady state: a thin global semantic sketch providing shared vocabulary and building codes, with iterative domain-by-domain implementation of mappings, models, and quality profiles underneath. The steady-state operating model is not a peer of Routes A, B, and C. It is where they all arrive. The question is: which starting strategy gets you there fastest given your constraints?

The thin global sketch itself has three minimal, necessary components. First, a small set of shared *type* concepts — the top-level categories that every domain must speak: Party, Product, Event, Contract, Location, and a handful more. These are not definitions of everything. They are the joints at which domains meet. Second, a minimal set of core relationships that connect these types: `hasPart`, `involvedIn`, `classifies`, `derivedFrom`, `governedBy`. These are the shared grammar; domains supply the vocabulary. Third, a federation protocol: how domains declare their local concepts, how they publish mappings to the shared types at boundaries, and how conflicts are surfaced and resolved. The sketch is deliberately small. Its function is not to model the enterprise but to make domain models composable.

### The operating model

Concepts are owned by the business — domain experts, not IT. Mappings between concepts and physical assets are shared between domain teams and platform teams. Infrastructure is owned by the data platform.

The critical insight is that the semantic layer is not a team's product. It is a protocol that teams contribute to. Like a city's street grid — no single team builds all of it, everyone benefits from it, and everyone follows the building codes. The difference between a living semantic layer and a documentation project is whether usage feeds back into the model. If the system improves as people use it, it lives. If it requires a separate maintenance effort, it dies.

If using the semantic layer is harder than not using it, it will die regardless of how elegant it is. The system must be the path of least resistance for data discovery, not an additional step imposed by governance.

![Three starting strategies, one steady state. The choice is not permanent — it is a choice of entry point. Each route carries a characteristic risk.](figures/fig6-convergence.pdf)

---

## 9. Why It's Worth It

### The hidden tax

Industry surveys consistently find that data professionals spend between half and three-quarters of their time on data discovery, preparation, and reconciliation rather than analysis [@crowdflower2016; @figureeight2019]. Nearly half of all digital workers — not just data specialists — report difficulty finding the information they need to do their jobs [@gartner2023].

This is not a one-time cost. It is a tax on every analytical project, compounding across the organization. Every new question triggers a new round of discovery. Every new team member retraces paths that predecessors walked. Every organizational change — a new product, a new regulation, a restructuring — invalidates accumulated knowledge and restarts the cycle.

The semantic layer is not an investment in new capability. It is the elimination of a hidden tax that every data interaction currently pays. Even halving this tax produces immediate, measurable return.

### The rework trap

Two teams independently define "active customer" differently. Finance counts accounts with activity in the last 90 days. Marketing counts individuals who opened the app in the last 30 days. Both definitions are reasonable. Neither team knows the other's definition exists.

Every downstream artifact — every report, every dashboard, every model — that depends on either definition is suspect when the discrepancy surfaces. The cost is not the duplicated work. It is the reconciliation: finding every artifact affected, determining which definition each uses, deciding which to keep, and rebuilding what must change. This cost scales superlinearly with organizational complexity. The more teams, the more systems, the more products, the more opportunities for silent divergence.

### The category change

A top-10 NYC-based investment bank needed to assess insider risk: which employees, if compromised, could cause the most damage — and how much? The report required integrating employee entitlements, system and service dependencies (including cascading failure paths), business-function impact, and financial exposure estimates. Four domains, four source vocabularies, one question.

In this case, a conventional approach — build a new database, locate source data, design ETL pipelines, and produce reports — was estimated at about three months. A separate team used a knowledge graph that already integrated much of the relevant data and produced an initial useful version in under a week.[^insider] The semantic infrastructure was incomplete, and the result depended on expert practitioners who knew both the data and the ontology. The claim is directional, not universal: pre-existing semantic structure can materially shorten time-to-first-answer.

This is more than a marginal efficiency gain. It shifts work from building disposable plumbing to reasoning over reusable structure. In this case, the rapid first result also generated follow-up questions that likely would not have surfaced under a longer initial delivery cycle.

The constraint is expertise. The short cycle depended on people who understood both the data and the ontology. A practical goal of semantic infrastructure is to reduce that dependency over time.

### The regulatory floor

For regulated institutions — particularly globally significant banks subject to BCBS 239 [@bcbs2013] and, in the euro area, the ECB's RDARR Guide [@ecb2024] — attribute-level lineage is a supervisory expectation, not a design choice. The specific requirements (common taxonomies, auditable data quality controls, complete lineage from capture to final reporting) vary by jurisdiction, but the direction is consistent. The question is not whether to build this capability, but whether to build it as infrastructure that serves discovery, governance, and audit simultaneously — or as a compliance artifact that serves only auditors. Same investment. Dramatically different return.

### What can go wrong

Any honest treatment of the semantic layer must name its failure modes before claiming success.

**Ontology overdesign.** Modeling the world instead of solving problems. Teams spend months building a comprehensive ontology that nobody needs. This violates federated evolution — it forces global coordination where local autonomy should suffice. Cure: always tie concepts to use cases. If a concept does not serve a question someone is asking, it does not belong in the model yet.

**Contract theater.** Formal agreements that nobody reads or enforces. Governance artifacts that exist to satisfy auditors, not to serve users. This undermines audit evidence as byproduct — when governance is a separate activity, it decays. Cure: make contracts machine-readable and machine-enforced. A contract that a system can check is more valuable than a contract a human must remember.

**Stale mappings.** The ontology says X, the data says Y, nobody notices. This is a failure of bidirectional traceability — the link between concept and physical asset has broken without anyone detecting the break. Cure: automated consistency checks that run continuously, not annually.

**Semantic drift without detection.** The meaning of a concept changes over time — through organizational change, through product evolution, through accumulated informal reinterpretation — but the formal model does not reflect the change. This is silent incompleteness at the semantic level, and it is the worst failure mode. It violates monotonicity: the system has changed in a way that invalidates existing structure without anyone authorizing or detecting the change. Cure: continuous validation that compares actual usage patterns against the formal model, surfacing divergence before it causes harm.

**Adoption collapse.** The system works, but nobody uses it because chat and tribal knowledge are easier. No property of the system survives if nobody uses it. Cure: design for the path of least resistance. The semantic layer must be where people naturally go when they have a data question, not where governance tells them to go.

**AI hallucination from weak grounding.** Language models make confident, wrong statements about data because they lack access to semantic structure. This is a failure of multi-level reasoning independence — the model operates at the physical level (column names, table structures) without access to the concept level that gives those artifacts meaning. Without grounding, AI amplifies the very problem the meaning stack solves: plausible-sounding answers that are silently incomplete or wrong. The correction — resolving semantic context before presenting it to a language model, so that generation operates on validated content rather than raw schema — follows directly from the resolution-before-generation principle stated in §5.

These failure modes are not speculative. They are drawn from decades of experience with enterprise data management. Each has known mitigations. The purpose of listing them is not to discourage investment but to ensure that investment is directed at the real risks rather than the imagined ones.

---

## 10. Return to the Analyst

Monday afternoon, a few months later. The same analyst receives a similar question: profitability analysis across a new product segment. The environment has changed.

She starts at the concept level. "Product profitability" leads her to a structured decomposition: revenue components, cost allocation models, risk adjustments, segmentation dimensions. She did not build this structure. It was built incrementally by domain teams working on their own questions, following shared conventions.

Navigating from "revenue" she discovers that the new segment uses a pricing model she has not seen before. The system surfaces it — not because someone anticipated her question, but because the concept of "pricing model" is connected to "revenue" in the shared vocabulary, and the new model was added when the product team mapped their domain. She follows the link. Her question grows a dimension she did not anticipate. This is the system working as intended.

She traces concepts to logical models, logical models to physical tables. She checks quality profiles and access permissions. The traceability is bidirectional — she can see what concepts each table serves, and what tables each concept requires. Coverage gaps are visible, not silent. At each step, the resolution accumulates: the conceptual structure that motivated her query persists as context through physical binding, and the full provenance of how she arrived at each table is preserved.

Her question evolved through interaction with the structure. Her final analysis shares perhaps half its concepts with her initial question. But the evolution took a day, not a week. She spent her time on analysis — on understanding profitability, not on finding and reconciling data.

This is not a utopia. She still has hard analytical work to do. The data is still messy in places. Some mappings are incomplete. The semantic layer is an imperfect, evolving infrastructure, not a finished product.

But the nature of her work has changed. She is no longer building disposable plumbing for each question. She is navigating durable structure that improves with each use. The gap between her intent and the data has not disappeared. It has become navigable.

That is the value of the meaning stack.

### The argument in brief

The gap between human intent and enterprise data is structured, multi-level, and perspectival. It cannot be closed by better metadata, better catalogs, or better search alone. Closing it requires an explicit semantic layer — a topology of typed relationships across levels of abstraction, domains, and perspectives — that satisfies six non-negotiable properties: multi-level reasoning independence, bidirectional traceability, multiple valid perspectives, monotonicity under extension, audit evidence as byproduct, and federated evolution. Every component needed to build this layer exists in production today. The challenge is primarily integration, not invention. Start with use cases that cross domain boundaries, invest in the thin global sketch that makes domains composable, and build a system that learns from the people who use it. The meaning stack is not a product to be purchased. It is a protocol to be adopted — and the organizations that adopt it first will spend their time on analysis, not plumbing.

---

*This paper is upstream of any specific implementation or standards choice. It frames the problem and establishes the principles. Architectural proposals, including the Abstract Answer Graph, layer-scoped rules, and Graph-RAG integration, are developed in the companion design document (`tms-design.md`). Implementation status and build details are documented in `tms-implementation.md`.*

---

[^insider]: Based on the author's direct experience. Institution and specific details anonymized.

---

## Appendix A. Theoretical Foundations — Extended Notes

Section 3 derives the interpretation function from six traditions. Each tradition is presented there in compressed form — enough to establish the architectural requirement it forces, not enough to evaluate the argument critically. This appendix provides the fuller treatment: the core claim of each tradition, its specific relevance to enterprise semantics, its limitations, and the connections between traditions.

### A.1. Model-Theoretic Semantics

Model theory, originating with Tarski [-@tarski1933] and extended to natural language by Montague [-@montague1970], defines meaning through the concept of a *model*: a structure $\mathcal{M} = (D, I)$ where $D$ is a domain of entities and $I$ is an interpretation function mapping symbols to elements of $D$ (or to sets, relations, and functions over $D$).

The power of this framework lies in what it makes *precise*. A sentence is not "true" or "false" in isolation — it is true *in a model*. Change the interpretation function, and the same sentence changes truth value. Two databases with identical schemas but different interpretation functions have *different semantics*, even though they look identical at the syntactic level.

For enterprise data, the interpretation function $I$ is exactly what is missing from current infrastructure. A data catalog describes what columns exist (syntax). A glossary attempts to describe what they mean (fragments of $I$). But no current tool represents $I$ as a first-class, queryable, versionable object. The consequence: when Risk and Finance interpret the same column differently, the system cannot detect, represent, or reason about the difference.

Model theory does not, however, address *who* is interpreting or *why*. The interpretation function is given as a fixed mapping. In enterprise settings, the function varies by agent and context — a generalization that model theory accommodates formally (parameterized families of models) but does not emphasize. This is where pragmatic philosophy and information flow theory take over.

### A.2. Semiotics and the Concept Vertex

The semiotic triangle [@ogden1923] — symbol, concept, referent — is deceptively simple. Its force lies in a negative claim: *there is no direct link between symbol and referent*. The dashed base of the triangle is not a simplification. It is the central thesis.

In enterprise data terms: there is no direct connection between the column name `CUST_ADDR_1` and the physical address of a customer. The connection exists only through a concept ("the postal address currently on file for this customer as maintained by the CRM system") held by an interpreter. Remove the interpreter and the concept, and `CUST_ADDR_1` is a string of characters with no denotation.

This is why metadata enrichment — adding descriptions, tags, and labels to data assets — is necessary but not sufficient. Tags are symbols attached to symbols. Without a structured concept layer that formalizes the *relationships between* concepts, tags are isolated labels that may or may not mean the same thing across systems. The semiotic tradition forces the concept to be a first-class entity in the architecture, not an annotation on something else.

The limitation: classical semiotics treats the concept as a mental object held by an individual interpreter. It does not provide a theory of how concepts are *shared* across a community or how they *compose* into larger structures. Structural linguistics and conceptual space theory address these gaps.

### A.3. Structural Linguistics and the Concept Graph

Saussure's [-@saussure1916] central insight is that linguistic signs have no inherent meaning — they acquire meaning through *differential relationships* within a system. "Customer" means what it means not because of any intrinsic property of the word but because it is *not* "prospect," *not* "supplier," *not* "employee," *not* "counterparty." The value of each sign is determined by its position in the system of differences.

Frege's [-@frege1892] distinction between *Sinn* (sense) and *Bedeutung* (reference) adds a second structural principle. Two expressions can refer to the same entity but carry different senses — different modes of presentation. "The morning star" and "the evening star" refer to Venus but present it differently. In enterprise terms: the transactions table is *referred to* by Risk, Marketing, and Finance, but each brings a different sense — a different conceptual framing — to the same referent.

Together, Saussure and Frege establish that the concept layer is not a flat list of definitions but a *relational structure* — a graph whose edges are as important as its nodes. A concept defined in isolation, without its relationships to neighboring concepts, is a label, not an abstraction. This is why glossaries fail: they define terms one at a time, as if meaning were a property of individual entries rather than a property of the structure.

The architectural requirement: concepts must be organized in a graph with typed edges (broader, narrower, partitive, associative, derivedFrom). The graph *is* the meaning. Destroying the graph destroys the meaning even if the individual concept definitions survive.

### A.4. Pragmatic Philosophy and Context

Wittgenstein's [-@wittgenstein1953] later philosophy is often summarized as "meaning is use" — but the full claim is more specific. Meaning is not determined by definition or by reference but by the *role a word plays in a language game*: a situated activity with rules, participants, and purposes. The same word in different language games may function entirely differently.

For enterprise semantics, "language games" map directly to business contexts. "Customer" in the context of KYC compliance means something different from "customer" in the context of marketing segmentation, not because the word is ambiguous but because the *activity* is different. KYC cares about legal identity, beneficial ownership, and jurisdiction. Marketing cares about purchasing behavior, channel preference, and lifetime value. Both uses are valid. Neither reduces to the other.

This forces context into the interpretation function as a first-class parameter. The function `interprets(agent, asset, concept, context)` does not merely record that an agent interprets an asset through a concept — it records *the situation in which that interpretation is valid*. Without the context parameter, you cannot distinguish a binding that holds for regulatory reporting from one that holds for campaign analysis.

The limitation: Wittgenstein provides a philosophical justification for contextual meaning but not a *formal* theory of how contexts compose or interact. He would likely resist any such formalization as a misunderstanding of his point. For engineering purposes, we need the formalization anyway — which is where information flow theory enters.

### A.5. Conceptual Space Theory

Gärdenfors [-@gardenfors2000; -@gardenfors2014] proposes that concepts are best understood as geometric structures — specifically, as *convex regions in multi-dimensional quality spaces*.

A quality space is a collection of dimensions representing measurable or perceivable qualities. Color has three dimensions (hue, saturation, brightness). Taste has five. More abstract domains have dimensions too, though they must be identified through domain analysis rather than perception. The space carries geometric structure: distances, betweenness, boundaries.

A concept is a *region* in this space — the set of points that fall under it. The critical constraint is **convexity**: if two points are instances of a concept, every point between them (along any dimension) is also an instance. This is not merely a mathematical convenience. It captures the cognitive fact that concepts are *coherent* — they don't have arbitrary gaps or disconnected islands.

For enterprise semantics, conceptual spaces provide three things that purely logical representations lack:

**Graded similarity.** In a logic-based ontology, two concepts are either related or not. In a conceptual space, they have a *distance*. "Revenue" is closer to "margin" than to "headcount" — not because a modeler declared a `relatedTo` edge but because they share quality dimensions (monetary value, time period, business unit). This is the theoretical foundation for vector-similarity-based concept navigation: the embeddings that power lateral discovery are, in Gärdenfors's framework, approximate projections of concepts onto a quality space.

**Concept quality criteria.** If a concept definition carves out a non-convex region — if there are instances between two members that are *not* members — the concept is likely two concepts conflated into one. This gives a testable criterion for concept quality that goes beyond logical consistency: a concept should be convex in the relevant quality dimensions. In enterprise terms: if "active customer" includes daily users and annual renewals but excludes monthly users, the concept is non-convex and should probably be split.

**Lateral navigation without explicit edges.** A taxonomic hierarchy connects concepts through explicit `broader`/`narrower` links. But the most consequential discoveries — the analyst finding that pricing varies by geography — often involve concepts with no direct taxonomic link. In a conceptual space, these concepts are *near* in the relevant quality dimensions even without an explicit edge. The geometric structure enables navigation that the logical structure alone cannot support.

The limitation is significant: for abstract enterprise concepts like "risk-adjusted return" or "regulatory reporting context," the quality dimensions are not perceptually grounded. They must be *posited* through domain analysis. The theory gives you structure once you have dimensions, but it does not give you the dimensions themselves. Whether the relevant quality spaces for enterprise domains can be identified with enough rigor to make geometric reasoning reliable is an open empirical question.

### A.6. Information Flow Theory

Barwise and Seligman's [-@barwise1997] information flow theory provides the most technically demanding of the six traditions, but also the one most precisely tailored to the multi-perspective problem.

The starting point is the concept of a **classification**: a triple $(\text{tok}, \text{typ}, \models)$ where $\text{tok}$ is a set of tokens (things being classified), $\text{typ}$ is a set of types (categories), and $\models$ is a relation saying which tokens are of which types. A bank's Risk team classifies transactions by exposure type, counterparty tier, and regulatory category. Marketing classifies the same transactions by channel, segment, and campaign response. Same tokens, different classifications.

Information flows between classifications through **channels**: structures that connect two or more classifications via a shared core. Formally, a channel from classification $A$ to classification $B$ consists of a core classification $C$ and two **infomorphisms** — structure-preserving maps $f: A \rightleftharpoons C$ and $g: B \rightleftharpoons C$. An infomorphism is a pair of contravariant maps between tokens and types that preserves the classification relation: if a token in $A$ is of a type that maps to a type in $C$, then the corresponding token in $C$ is of that type, and vice versa.

The central theorem of the theory is that **information flows from $A$ to $B$ only to the extent that constraints (regularities) holding in $A$ can be projected through the channel to valid constraints in $B$**. A constraint is a regularity like "every transaction of type X also has a counterparty of tier Y." If this constraint holds in Risk's classification and the channel preserves the relevant structure, then a corresponding constraint holds in the core and can be projected into Marketing's classification. If the channel does not preserve it, the information does not transfer — and the theory tells you *exactly where and why* the transfer fails.

For enterprise semantics, information flow theory provides:

**Agent-relativity as primitive.** The interpretation of data is not a property of the data but a property of the *classification an agent brings to it*. This is the multi-perspective requirement given a mathematical foundation: perspectives are not optional annotations — they are constitutive of what the data means.

**Composability of channels.** If domain $A$ has a channel to core $C$ and domain $B$ has a channel to core $C$, the channels compose. This gives a mathematical account of the "thin global sketch": the shared type concepts and core relations in §8 are, in channel-theoretic terms, the core classification through which domain-level channels compose. The sketch is minimal not as a design choice but because the core need only preserve enough structure for the relevant constraints to transfer.

**Partial flow as the norm.** Not all constraints transfer through every channel. Some regularities in Risk's classification have no counterpart in Marketing's. The theory does not force total agreement — it characterizes exactly how much information transfers and where it breaks down. This maps to the coexistence property (P3): perspectives are not required to agree on everything, only to be individually valid and composable where they overlap.

**A criterion for semantic interoperability.** Two domains are semantically interoperable to the extent that their channels to the shared core preserve the constraints that matter for the task at hand. This is more precise than "they use the same vocabulary" (syntactic) and more operational than "they mean the same thing" (vague). It says: interoperability is constraint preservation through a channel, and it admits of degrees.

The limitation: the formalism is category-theoretic in character and unfamiliar to most enterprise data practitioners. Implementing channel theory directly would require representing infomorphisms, tracking constraint preservation, and maintaining core classifications — an infrastructure investment disproportionate to most organizations' needs. The theory's value for TMS is foundational: it tells you *why* the architecture must represent agents and contexts as parameters, and *what it means* for two perspectives to be compatible. The implementation compiles this into simpler structures (typed edges, binding metadata, reconciliation protocols) that achieve the same properties without requiring the full formalism.

### A.7. The Composition: Grounded Information Flow

The six traditions are not merely additive. Two of them — conceptual space theory and information flow theory — compose in a way that yields a result stronger than either provides alone.

Barwise-Seligman channels require a core classification through which two agents' type systems connect. But the theory is agnostic about what makes a core classification *semantically meaningful* as opposed to merely structurally adequate. A core classification could, in principle, consist of arbitrary types that happen to preserve the right constraints — a purely formal device with no conceptual content.

Gärdenfors fills this gap. A core classification is *grounded* when its types correspond to regions in a shared quality space. Two agents are not just structurally compatible (their infomorphisms compose) — they are semantically compatible because the connecting structure refers to the same dimensions of variation. The quality space is what makes the channel's core *meaningful* rather than an accidental syntactic bridge.

Conversely, Gärdenfors tells you that two concepts are near in quality space but says nothing about how information *transfers* between agents who partition that space differently. Risk and Marketing may both operate in a space with dimensions like monetary value, time horizon, and counterparty — the same quality space — but carve it into incommensurable regions (exposure categories vs. customer segments). Geometric proximity alone does not tell you which of Risk's constraints have valid counterparts in Marketing's classification. Channel theory provides exactly this: the mechanism by which constraints in one partition project through the shared space into another.

The composition yields **grounded information flow**: channels whose cores are anchored in shared quality dimensions, carrying constraints that transfer precisely because the agents are reasoning over the same underlying geometric structure. In formal terms:

1. Identify a shared quality space $Q$ with dimensions relevant to both agents.
2. Each agent's classification partitions regions of $Q$ into its types.
3. The core classification partitions $Q$ at a coarser granularity that both agents' partitions refine.
4. Infomorphisms from each agent's classification to the core are grounded in the geometric structure of $Q$: they preserve not just formal constraints but dimensional relationships.
5. Information flows between agents to the extent that constraints in one partition project through the core, and this projection is geometrically meaningful — it maps near-regions to near-regions.

This composition provides the formal criterion for when two interpretation bindings are *about the same thing*. Given $b_1 = \texttt{interprets}(a_1, s, c_1, x_1)$ and $b_2 = \texttt{interprets}(a_2, s, c_2, x_2)$ — two agents interpreting the same asset through different concepts in different contexts — they are semantically interoperable when:

- $c_1$ and $c_2$ are regions in the same quality space (Gärdenfors: same topic), and
- there exists a channel through a core classification that preserves the relevant constraints between the agents' type systems (Barwise-Seligman: translatable).

Same topic, translatable language. Both conditions are necessary. Without shared quality space, the channel connects nothing to nothing. Without a channel, the shared space provides no mechanism for information transfer.

This is the theoretical foundation for the thin global sketch described in §8. The shared type concepts (Party, Product, Event, Contract, Location) are the core classification. The shared quality dimensions implicit in these types — what makes a Party a Party across domains — are the quality space that grounds the core. The federation protocol is the operational realization of the channel: how domains declare their local classifications, publish their infomorphisms to the shared types, and verify that the relevant constraints transfer.

A full formalization of grounded information flow — specifying the quality spaces for enterprise domains, proving that the infomorphisms preserve geometric structure, characterizing exactly which constraints transfer and which do not — is beyond the scope of this paper. It is a research program, not a single result. But the framework is concrete enough to guide architecture: any implementation should be evaluated against its ability to support grounded channels between domain classifications, not just syntactic mappings between vocabularies.

---

## Appendix B. Formal Model — Extended Definitions

Section 7 presents the minimal formal model: five domains, one function, six invariants. This appendix extends the formalization with precise definitions, edge cases, and connections to established formalisms.

### B.1. Domains and Their Structure

**Agents** ($A$). An agent is an interpreting entity — a role, team, organizational unit, or automated system. Agents are not necessarily individuals. The Risk function is an agent. A specific ML pipeline that classifies transactions is an agent. Agents may be hierarchically organized ($a_1 \sqsubseteq a_2$: agent $a_1$ operates within the scope of $a_2$), but the interpretation function does not require this structure — it takes agents as atomic parameters.

**Assets** ($S$). An asset is a data artifact at any granularity. The set $S$ carries a part-of relation: a column is part of a table, a table is part of a schema, a schema is part of a system. Formally, $(S, \sqsubseteq_S)$ is a partial order where $s_1 \sqsubseteq_S s_2$ means $s_1$ is a part of $s_2$. Bindings may be inherited along this order — if an agent interprets a table as realizing a concept, the columns of that table inherit a weaker form of the binding — but inheritance is defeasible: a column may be explicitly bound to a *different* concept that overrides the inherited binding.

**Concepts** ($C$). The concept graph $(C, R_C)$ is a labeled directed graph where $R_C \subseteq C \times C \times L$ and the label set $L = \{\texttt{broader}, \texttt{narrower}, \texttt{partitive}, \texttt{associative}, \texttt{derivedFrom}\}$ types each edge. The graph satisfies:

- *Antisymmetry of hierarchy*: if $(c_1, c_2, \texttt{broader}) \in R_C$ then $(c_2, c_1, \texttt{broader}) \notin R_C$.
- *Transitivity of hierarchy*: the transitive closure of $\texttt{broader}$ is acyclic.
- *Symmetry of association*: if $(c_1, c_2, \texttt{associative}) \in R_C$ then $(c_2, c_1, \texttt{associative}) \in R_C$.

These constraints are compatible with SKOS semantics [@w3c2009skos] and can be validated by SHACL shapes [@w3c2017shacl].

Following Gärdenfors, concepts may additionally carry geometric structure: each concept $c$ may be associated with a region $\rho(c)$ in a quality space $Q$, subject to the convexity constraint that $\rho(c)$ is convex in $Q$. This structure is optional — not all concepts have identified quality dimensions — but where present, it enables similarity-based navigation and concept quality assessment.

**Contexts** ($X$). A context specifies the usage situation that selects which regularities (in the Barwise-Seligman sense) the interpreter brings to the data. Contexts may be structured — a context for regulatory reporting includes the applicable regulation, the reporting period, and the supervisory jurisdiction — but the interpretation function treats them as atomic parameters. Context structure is relevant for governance (which contexts are valid for which domains) but not for the function's signature.

**Bindings** ($B$). A binding $b \in B$ is a quintuple:

$b = (a, s, c, x, m)$

where $a \in A$, $s \in S$, $c \in C$, $x \in X$, and $m$ is a metadata record:

$m = (\texttt{provenance}, \texttt{confidence}, \texttt{scope}, \texttt{timestamp}, \texttt{supersedes}, \texttt{valid\_from}, \texttt{valid\_to})$

- $\texttt{provenance}$: the authority and evidence for the binding.
- $\texttt{confidence} \in \{\texttt{asserted}, \texttt{inferred}, \texttt{contested}\}$: asserted bindings are created by authorized agents; inferred bindings are derived by automated processes; contested bindings are asserted bindings that another agent has challenged.
- $\texttt{scope}$: the organizational boundary within which $b$ is valid (a domain, a business unit, an enterprise).
- $\texttt{timestamp}$: when the binding was created or last affirmed.
- $\texttt{supersedes}$: an optional pointer to a previous binding that this one replaces, providing a change history.
- $\texttt{valid\_from}, \texttt{valid\_to}$: temporal validity bounds (optional, both default to unbounded). Bindings may be temporally scoped when interpretation validity changes. For example, a cost allocation model rebuilt in Q3 2024 produces bindings with $\texttt{valid\_to} = \texttt{2024-09-30}$ for the old model and $\texttt{valid\_from} = \texttt{2024-10-01}$ for the new. Bitemporal extension (assertion time vs. validity time) is straightforward but not formalized here.

### B.2. The Interpretation Function — Partiality and Composition

The function $\texttt{interprets}: A \times S \times C \times X \rightharpoonup B$ is *partial*. Not every combination $(a, s, c, x)$ yields a binding. The domain of the function — the set of tuples for which a binding exists — is itself a meaningful structure:

- **Gaps** (tuples not in the domain) represent interpretations that have not been made. These may be genuine (Risk has no interpretation of marketing campaign tables) or latent (nobody has yet recorded an interpretation that exists in practice).
- **Coverage** of a concept $c$ is the set $\{ s \in S \mid \exists\, a, x: (a, s, c, x) \in \text{dom}(\texttt{interprets}) \}$ — the assets that at least one agent, in at least one context, interprets through $c$. Coverage gaps are the formal correlate of silent incompleteness.

The function composes along the abstraction order. If $c_1 \leq_C c_2$ (concept $c_1$ is narrower than $c_2$), and an agent interprets an asset through $c_1$, this *implies* (defeasibly) that the asset also participates in $c_2$. Formally:

$\texttt{interprets}(a, s, c_1, x) = b_1 \wedge (c_1, c_2, \texttt{broader}) \in R_C \implies \texttt{interprets}(a, s, c_2, x) = b_2 \text{ (inferred)}$

Inferred bindings have $\texttt{confidence} = \texttt{inferred}$ and can be overridden by explicit bindings.

### B.3. Invariants — Formal Restatement with Edge Cases

**P1. Multi-level reasoning independence.**

Strong form: for any two levels $\ell_1, \ell_2$ in the abstraction order where $\ell_1 \neq \ell_2$, there exists no binding $b$ such that modifying $b$'s level-$\ell_1$ component requires modifying any binding at level $\ell_2$.

Edge case: cross-level *constraints* (e.g., "every concept must have at least one physical asset realization") may exist as governance rules, but they are *checked*, not *enforced by structural coupling*. A concept can exist without a physical realization — the constraint surfaces a gap, it does not prevent the concept from being defined.

**P4. Monotonicity under extension.**

Precise statement: for any set of bindings $B$ and new binding $b_\text{new}$, if $b \in B$ and $\texttt{valid}(b, B)$, then $\texttt{valid}(b, B \cup \{b_\text{new}\})$.

What $\texttt{valid}$ means: a binding is valid if its provenance is non-null, its concept exists in $(C, R_C)$, its agent exists in $A$, and its scope includes the current evaluation context. Monotonicity says: adding a new binding cannot invalidate any of these conditions for existing bindings.

What monotonicity does *not* guarantee: it does not guarantee that *inferences* drawn from $B$ are preserved. If $b_\text{new}$ introduces a contested binding for the same $(a, s, c, x)$ tuple, the inferred confidence of the original binding may change from $\texttt{asserted}$ to $\texttt{contested}$. This is correct behavior — contestation is not invalidation.

**P6. Federated evolution.**

Precise statement: let $D_1, D_2, \ldots, D_k$ be a partition of the concept graph into domains such that each domain $D_i$ is a connected subgraph of $(C, R_C)$. Then for any domain $D_i$ and new concept $c_\text{new}$ added to $D_i$:

$\texttt{add}(c_\text{new}, D_i) \implies \forall j \neq i: D_j \text{ is unchanged}$

The only exception: if $c_\text{new}$ is declared to have a cross-domain relationship to a concept in $D_j$, then $D_j$'s boundary is extended but its internal structure is unchanged. Cross-domain relationships are the "thin global sketch" at the formal level — they are boundary declarations, not internal modifications.

### B.4. Relationship to Existing Formalisms

The formal model presented here is deliberately lightweight. Its relationship to more established formalisms:

**SKOS** [@w3c2009skos]. The concept graph $(C, R_C)$ with labels $\{\texttt{broader}, \texttt{narrower}, \texttt{associative}\}$ is a superset of SKOS's concept scheme. SKOS does not support the $\texttt{partitive}$ or $\texttt{derivedFrom}$ relations, which must be modeled as extensions (using SKOS-XL or custom properties). SKOS also lacks the binding structure — it represents concepts and their relationships but not the interpretation function that connects concepts to assets and agents.

**OWL/Description Logic** [@w3c2012owl]. OWL can represent much of the concept graph and the abstraction order using class hierarchies, property restrictions, and individuals. However, OWL's open-world assumption and its optimization for decidable inference make it a poor fit for the binding structure, which requires closed-world reasoning ("this binding exists" vs. "we don't know whether this binding exists") and provenance tracking that OWL does not natively support.

**Property graphs.** The binding $(a, s, c, x, m)$ can be represented as a hyperedge-like structure in a property graph connecting four nodes (agent, asset, concept, context) with metadata on the relationship object. In practice this usually requires explicit reification (for example, a binding node plus typed edges) and careful modeling conventions, plus query and lifecycle engineering to keep role semantics and evolution manageable at scale.

**Channel theory** [@barwise1997]. The interpretation function can be viewed as a family of infomorphisms parameterized by context. For a fixed context $x$, the function $\texttt{interprets}(\cdot, \cdot, \cdot, x)$ defines a channel between the asset classification and the concept classification, mediated by the agent's type system. The formal model presented here does not require the full machinery of channel theory but is *compatible* with it: any implementation that satisfies P1–P6 can be shown to support the constraint-preservation properties that channel theory requires for information flow.

### B.5. Identity and Role-Based Resolution

Section 5 noted that the semantic topology assumes entity identity is given — that when we write $A$ (agents), $S$ (assets), $C$ (concepts), these sets have well-defined membership. In practice, establishing identity is often as hard as establishing semantics. This appendix shows how identity resolution *could* be formalized within the TMS framework, without claiming that TMS solves it.

#### Identity as Perspectival Relation

Identity in enterprise data is rarely absolute. Two representations may be "the same" for one purpose and "different" for another. "Goldman Sachs Group, Inc." as counterparty in a derivative trade and "Goldman Sachs" as issuer of a corporate bond refer to the same legal entity — but "Goldman Sachs" the investment bank and "Goldman Sachs" the asset manager are organizationally distinct for regulatory capital purposes.

This suggests that identity, like interpretation, should be parameterized by agent and context. We can extend the formal model with an identity function:

$\texttt{identifies}: A \times E \times E \times X \rightharpoonup B_{\text{identity}}$

where $E$ is a set of entity anchors (the underlying things that representations denote), and the function returns an identity binding when defined. The function is partial — not all pairs of entities have established identity relationships, and some identity questions remain unresolved.

#### Role-Based Identity

A more structured approach treats identity as *role-participation*. Two representations identify the same entity when they both participate in compatible roles within a relational structure.

Formally, introduce a set $R$ of roles and a ternary relation $\texttt{plays} \subseteq E \times R \times X$ indicating that entity $e$ plays role $r$ in context $x$. An asset $s \in S$ *realizes* a role when it carries information about entities playing that role:

$\texttt{realizes}: S \times R \times X \rightharpoonup \mathcal{P}(E)$

returning the set of entity anchors that the asset represents in the given role and context.

Two representations $s_1, s_2 \in S$ refer to the same entity when:

$\exists\, e \in E,\, r_1, r_2 \in R,\, x \in X: e \in \texttt{realizes}(s_1, r_1, x) \cap \texttt{realizes}(s_2, r_2, x) \wedge \texttt{compatible}(r_1, r_2, x)$

where $\texttt{compatible}(r_1, r_2, x)$ is a predicate stating that roles $r_1$ and $r_2$ admit the same entity anchor in context $x$. For example, $\texttt{Counterparty}$ and $\texttt{Issuer}$ are compatible roles for a legal entity in the context of derivative trade processing, but $\texttt{LegalEntity}$ and $\texttt{NaturalPerson}$ are not compatible — a representation cannot simultaneously be both.

#### Relation to External Standards

External identity systems (LEI for legal entities, ISIN/CUSIP for securities) provide authoritative anchors. In the role-based framework, these appear as distinguished roles with global scope:

$\texttt{plays}(e, \texttt{LEI\_Holder}, \texttt{global}) \wedge \texttt{realizes}(s, \texttt{LEI\_Holder}, x) = \{e\}$

asserts that asset $s$ carries an LEI that uniquely identifies legal entity $e$. The global context indicates this identification holds universally, not just within a local domain.

Master Data Management (MDM) systems similarly provide entity resolution functions. An MDM golden record is, in this framework, an asset that realizes multiple roles simultaneously and is designated as authoritative:

$\forall\, r \in R_{\text{entity}}: \texttt{realizes}(s_{\text{golden}}, r, x_{\text{enterprise}}) \supseteq \bigcup_{s \in S_{\text{source}}} \texttt{realizes}(s, r, x_{\text{enterprise}})$

The golden record aggregates all entity anchors that the source systems associate with a given role, resolving duplicates and conflicts according to MDM business rules.

#### Identity Bindings as First-Class Objects

Following the pattern of interpretation bindings, identity assertions can be reified as first-class objects:

$\texttt{identity\_binding} = (a, e_1, e_2, x, \texttt{confidence}, \texttt{evidence})$

where agent $a$ asserts (with confidence and evidence) that $e_1$ and $e_2$ should be treated as the same entity in context $x$. These bindings carry the same metadata structure as interpretation bindings: provenance, timestamp, scope, supersession pointers.

Identity bindings compose transitively (with confidence degradation) and support conflict detection: if two agents assert incompatible identities for the same pair, the system surfaces the conflict for resolution rather than silently choosing one.

#### Scaling to Data Spaces: Perspectival Isomorphism

The role-based identity approach extends beyond enterprise boundaries to federated data space architectures, where no central authority can enforce global identifiers.

The inadequacy of `owl:sameAs` becomes acute in data spaces. The assertion is binary, transitive, and context-blind: once two individuals are declared `sameAs`, all their properties merge globally. In a data space with multiple autonomous ontologies, this creates semantic meltdown. If Ontology A classifies `Entity_1` as "Retail Customer" and Ontology B classifies `Entity_2` as "Corporate Subsidiary," a `sameAs` link forces the entity to be both simultaneously — potentially violating local domain constraints. Two securities might be "the same" for risk aggregation (shared issuer) but "different" for tax reporting (different jurisdictions). The `owl:sameAs` predicate cannot distinguish these cases.

The role-based approach treats identity as **functional equivalence under constraints** rather than global equality. Two individuals $i_1$ and $i_2$ from different ontologies are role-equivalent when there exists a structure-preserving mapping $\phi$ that respects the constraints of the relevant context:

$i_1 \equiv_{R,x} i_2 \iff \exists\, \phi: \text{roles}(i_1, x) \to \text{roles}(i_2, x) \text{ preserving relevant constraints}$

This is **perspectival isomorphism** — not equality but homomorphism. It allows data space participants to say: "We don't require these entities to be globally identical; we require them to behave equivalently for this specific calculation."

In a data space, an entity doesn't "have" a global identity. It occupies a position in a conceptual space, playing different roles in different contexts. Identity becomes an evaluated functional state, not a static assertion:

- **Traditional:** $A = B$ (global unification, property inheritance forced)
- **Data Space:** $A \equiv B$ under role $R$ in context $X$ (constraint-gated equivalence, evaluated dynamically)

This is the pattern TypeDB's hyper-relational model implements through "anchor entities" that play reference roles without carrying properties themselves. But the principle is technology-neutral: any system that can evaluate role-based constraints at query time supports it. Property graphs with attributed edges, RDF-star with statement-level metadata, and materialized views with context filters all provide implementation paths.

The data space invariant is that local autonomy (each ontology evolves independently) composes with global interoperability (shared meaning at role boundaries) without requiring centralized coordination. The thin global sketch defines the role interfaces; domains map their local entities to those roles; queries evaluate equivalence dynamically based on which roles matter for the task.

This is what makes the meaning stack architecture **federation-native** rather than federation-adapted. The multi-perspective, role-based design wasn't chosen for elegance — it's the minimal structure that works across organizational and jurisdictional boundaries where no central authority exists.

#### Scope and Limitations

This formalization shows that identity resolution is *structurally compatible* with the TMS framework — it extends the same parameterization-by-perspective pattern to a different problem. But it does not claim that TMS *provides* identity resolution. Constructing the $\texttt{plays}$ and $\texttt{realizes}$ relations requires domain-specific logic, reference data from external standards, and often sophisticated probabilistic matching.

The contribution here is architectural: systems that provide identity resolution (LEI registries, MDM platforms, entity resolution services) can be integrated into the semantic topology by representing their outputs as identity bindings with explicit agent, context, and confidence metadata. The semantic layer then reasons *over* these bindings — navigating from "customer" concept to the various customer identifiers across systems, detecting when two domains use different resolution rules, and tracing impact when entity mappings change.

Identity is a prerequisite for semantics, not a component of it. But making identity assertions explicit, parameterized, and auditable — giving them the same first-class status as interpretation bindings — is what allows the semantic and identity layers to compose rather than conflict.

<!-- pandoc generates the References section automatically from references.bib -->
