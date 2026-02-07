---
title: "The Meaning Stack"
subtitle: "Toward a Semantic Topology of Enterprise Data"
author: Matthias Autrata
date: 2026-02-07
version: 0.1
bibliography: references.bib
csl: chicago-author-date.csl
reference-section-title: References
---

**DRAFT v0.1 — Working Document**

---

## Abstract

Enterprise data professionals routinely spend more than half their time not on analysis but on finding, interpreting, and reconciling data. This paper argues that the root cause is not a tooling gap but a meaning gap: a structured distance between human intent and the data that could answer it, spanning four distinct levels — intent, domain concepts, logical models, and physical assets. We show that this distance has properties that current tools (catalogs, glossaries, master data management) do not address: the analyst's question evolves through contact with data, meaning is irreducibly multi-level and perspectival, and the most consequential failures are silently incomplete results rather than visible errors.

Drawing on model-theoretic semantics, semiotics, structural linguistics, and pragmatic philosophy, we derive a composite definition of enterprise semantics and identify six architectural properties any solution must satisfy: multi-level reasoning independence, bidirectional traceability, multiple valid perspectives, monotonicity under extension, audit evidence as byproduct, and federated evolution. We survey existing components — knowledge graphs, vocabulary standards, schema-driven code generation, vector similarity, large language models — and argue that the challenge is systems integration, not fundamental research. We propose three implementation routes, analyze their failure modes, and argue that all converge on the same steady state: a thin global semantic sketch with federated domain-level implementation underneath. The resulting architecture, which we call a *semantic topology*, is the substrate that makes enterprise data navigable by humans and trustworthy for AI.

---

## 1. The Analyst's Monday Morning

An analyst at a large retail bank opens her laptop on a Monday morning to a request from the head of consumer lending: *Which product combinations are most profitable across our retail banking client base?*

She knows immediately that this will be hard — not because the question is unusual, but because it is ordinary. Questions like this arrive weekly. They are never simple.

She needs transaction data from at least three systems. She needs pricing information that lives somewhere in a fourth. She needs cost allocation figures that she suspects exist but has never used. She needs to understand how "profitability" is calculated — risk-adjusted or gross? Per account, per client, or per household? Over what time horizon?

She has tools. The bank spent heavily on a data catalog. There is a glossary. There are wikis that were current two years ago. Slack channels where someone once answered a similar question. None of these bridge the gap between what she has been asked and the data that would answer it.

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

<!-- FIGURE 1: The four translation levels. Vertical stack: Intent → Domain Concepts → Logical Models → Physical Assets. Each level labeled with its characteristic question type ("What do I want to know?" / "What kinds of things exist?" / "How are they realized?" / "Where do they live?"). Arrows between levels show the analyst's traversal. Right margin: which current tools cover which levels (catalog → level 4; glossary → level 2; nothing → level 1). -->

No single tool spans all four. A data catalog handles step four well and step three partially. A business glossary touches step two but rarely with enough structure to reason over. Step one — clarifying intent — is almost entirely unsupported by current technology. The analyst performs it through conversation, intuition, and experience.

### The question evolves, not just refines

If the gap were merely large but static, it would be a one-time mapping problem. Map concepts to tables, publish the mappings, move on. But the gap moves.

Refinement is narrowing within scope. The analyst starts with "profitability" and refines to "risk-adjusted return on lending products." The question gets sharper, but its shape is preserved.

Evolution is different. Evolution is when the analyst discovers a dimension she did not anticipate. She learns that pricing varies by geography. Now profitability is geography-dependent. She needs geographic data she did not know she needed. The question has not narrowed — it has grown a new axis.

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

What we actually have is closer to a typed graph with a partial order on abstraction. Some things are strictly more concrete than others — a physical table is more concrete than the concept of profitability, always. But many pairs are not comparable, and the most interesting relationships are often lateral or diagonal rather than strictly vertical.

<!-- FIGURE 2: Side-by-side comparison. LEFT: the neat four-layer stack from Figure 1. RIGHT: the same nodes rearranged as a typed graph — showing lateral connections (customer↔account↔household), cross-cutting concerns (quality, provenance) spanning all levels, and the same physical table (transactions) connected upward to three different concepts (revenue, behavior, exposure) via different interpretation edges. Caption: "The stack is the on-ramp. The graph is the territory." -->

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

### Four traditions, one convergence

The claims above — that meaning is relational, multi-level, contextual, and perspectival — are not novel assertions. They are well-established conclusions from four independent intellectual traditions, each of which directly prescribes an architectural requirement.

**Model-theoretic semantics** [@tarski1933; @montague1970] defines meaning as a mapping from symbols to a domain of interpretation. The critical insight: two systems with the same symbols but different interpretation functions have *different semantics*. Apply this to enterprise data: the same table, interpreted by the risk function and the finance function, means different things — not because someone made a mistake, but because the interpretation function differs. Any system that does not explicitly represent the interpretation function cannot model this.

**The semiotic tradition** [@ogden1923] holds that the connection between a symbol and the thing it refers to is indirect — it passes through a concept held by an interpreter. There is no direct link between the column name `CUST_ADDR_1` and a customer's postal address. The link exists only through someone's understanding of what that column represents. The concept layer is not optional. It is epistemically necessary.

<!-- FIGURE 3: The semiotic triangle applied to enterprise data. Three vertices: Symbol (column: CUST_ADDR_1), Concept ("customer's postal address"), Referent (the actual address in the real world). Solid lines between Symbol↔Concept and Concept↔Referent. Dashed line between Symbol↔Referent with a cross through it: no direct link. The triangle makes the argument visual: without the concept vertex, the symbol is meaningless. -->

<!-- FIGURE 4: Frege's sense/reference applied to enterprise data. One physical table ("transactions") at bottom center. Three interpretation arrows diverging upward to three different senses: "revenue" (Finance lens), "customer behavior" (Marketing lens), "exposure" (Risk lens). Same referent, different senses. Visually: a fan from one node to three, each arrow labeled with the interpreting function/perspective. This is the core multi-perspective requirement in one image. -->

**Structural linguistics** [@saussure1916; @frege1892] establishes that meaning arises from difference and relationship within a system. "Customer" means what it means because it is *not* "prospect," *not* "supplier," *not* "employee." A taxonomy is not a filing cabinet. It is a meaning-generating structure — the relationships between concepts are what give individual concepts their meaning. Frege's distinction between sense and reference [-@frege1892] is precisely our multi-perspective requirement: the same reference (a data table), different senses (how different business functions interpret it).

**Pragmatic philosophy** [@wittgenstein1953] holds that meaning is constituted by use. How people actually use a concept contributes to what it means. This justifies a design requirement: the semantic layer must learn from usage patterns. If analysts consistently navigate from "customer" to "household" to "relationship value," that pattern is evidence about meaning — evidence the system should capture and feed back into its model.

These four traditions converge on a composite definition:

> *Semantics is the structured relationship between symbols (data artifacts), the concepts they represent (domain understanding), and the real-world entities they refer to — as interpreted by specific agents for specific purposes.*

For readers who want the precise formulation: semantics is the context-parameterized interpretation relation between representations and what they denote, sufficient to support valid inference. If your semantic layer does not let you reason correctly, it is not doing semantics. It is labeling.

This definition is not decorative. Each of its components prescribes a concrete architectural requirement: the concept layer is mandatory (semiotic triangle), multiple interpretation functions must coexist (model theory and Frege), taxonomies must be treated as meaning-generating structures (Saussure), and usage must feed back into the model (Wittgenstein). Any architecture that omits any of these is, by this definition, semantically incomplete.

We call the study of how these properties of meaning are preserved or lost as data moves between representations, contexts, and levels of abstraction *semantic topology*. The term is not purely metaphorical. If the structure of meaning is a typed graph with partial ordering and cross-cutting perspectives — not a linear stack — then the central question is which properties of meaning are invariant under transformation across this structure. That question is topological in character, even if a full formalization (spaces, continuity, homeomorphisms) remains future work. The accessible name is on the cover: the meaning stack. The precise name is semantic topology. Even the initials practice the principle — TMS reads as *The Meaning Stack* or *Topology Meets Semantics*, two valid interpretations of the same symbol, each accurate from a different perspective. Which is, of course, exactly the point.

---

## 4. The Fractal of Discovery

Return to the analyst. She has clarified her question, identified the concepts she needs, and begun tracing them to data. What she finds is not a map. It is a territory that reveals more territory with every step.

Auto loans live in System A, mortgages in System B, credit cards are modeled entirely differently in System C. Pricing sits in a fourth system, segmented by geography that does not align with the customer segmentation used in the lending systems. Each layer peeled reveals more layers.

This experience is closer to how a reference librarian works than how a search engine works. A search engine takes a query and returns results. A reference librarian helps you figure out what you are actually looking for. She asks questions. She suggests adjacent resources you did not know existed. She tells you when your question contains an assumption that needs examining. The analyst navigating a complex data landscape needs a reference librarian, not a search engine.

### Three movements

Effective discovery through a semantic structure requires three distinct movements.

**Vertical navigation** is zooming: moving from a concept down to its subconcepts, logical models, and physical tables, or back up from a table to the concepts it serves. This is the movement most tools support today, at least partially. If you know the concept, you can sometimes find the table. If you have a table, you can sometimes find a description.

**Lateral discovery** is the more consequential movement. It is stumbling into the adjacent concept that reshapes the question. The analyst was not looking for geographic segmentation, but navigating from "pricing" to "pricing dimensions" reveals geography as a factor. She was not thinking about product bundles, but exploring "product" surfaces the distinction between what clients hold and what the bank sells. Lateral discovery is where evolution happens — where the question grows new dimensions.

**Backtracking** is the ability to recognize that a path is unproductive and return to an earlier point with new understanding. The analyst spent a day exploring a cost allocation model, only to discover it was rebuilt on different assumptions. She needs to back up not just operationally (close the spreadsheet) but conceptually (the assumptions she was building on are invalid). The system must support this without losing the knowledge gained from the dead end.

<!-- FIGURE 5: The three movements through a concept graph. A small subgraph with ~10 nodes at varying abstraction levels. Three colored arrow paths: (a) VERTICAL (blue): "profitability" down through "revenue" to a physical table; (b) LATERAL (orange): from "pricing" sideways to "geographic segmentation" — the unexpected discovery; (c) BACKTRACK (red, dashed): a path into "cost allocation v1" that dead-ends, with return arrow to the branching node. Shows the analyst's actual navigation pattern, not the clean hierarchy. -->

### The working set reshapes

As the analyst explores, her working set of relevant concepts grows. But it does not just grow — it reorganizes. She started with a flat list of needs: profitability data, product data, customer data. After a week of exploration, she has a structured understanding: profitability decomposes into revenue and cost, each with substructure; products relate to each other through bundles and combinations; customers exist at multiple levels of aggregation (account, individual, household); and geography cuts across everything.

The working set is not just larger. It is differently organized. The analyst now sees relationships that were invisible at the start — not because they were hidden, but because she did not yet have the conceptual framework to perceive them. Discovery through a semantic structure builds that framework incrementally.

This is the interaction pattern the paper calls progressive refinement: structured navigation through a concept hierarchy where traversal itself reshapes the question. It is well-described in information science — Bates called it berrypicking [-@bates1989], Marchionini called it exploratory search [-@marchionini2006] — but it has not been applied to enterprise data discovery. Current catalogs support lookup: finding data that matches a known query. Progressive refinement supports a different and more fundamental need: learning what query to ask.

---

## 5. Is This Even Possible?

A reasonable reader, at this point, might suspect that what has been described is a beautiful theory with no practical path to implementation. This section argues otherwise — honestly, with attention to what is proven, what is not, and where the real risks lie.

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

Current data catalogs have made significant progress in search, natural language access, and AI-powered metadata enrichment. They increasingly support what might be called a semantic layer — glossary terms linked to technical assets with lineage tracking. They excel at helping analysts find data assets that match a known query.

The progressive refinement pattern described in this paper — where navigating semantic structure reveals adjacent concepts, surfaces unexpected dimensions, and causes the analyst's question itself to evolve — represents a different interaction model. To our knowledge, no current catalog product supports it. Current tools answer the question you ask. They do not help you discover that you are asking the wrong question.

The integrated loop from intent through concepts to logical models to physical schema, with bidirectional traceability across all levels, does not exist as a product. The components exist. The integration does not.

And there is one gap that cuts deeper than integration. Most tools assume a single canonical meaning per data asset. The multi-perspective requirement — that the same asset participates in multiple valid interpretations simultaneously — is poorly supported. This is not a bug in current tools. It reflects a genuine limitation in the most widely used knowledge representation standard. RDF [@w3c2014rdf], the foundation of most linked data and knowledge graph implementations, is optimized for assertions: "X is true." Modeling interpretations — "X means Y to agent Z in context C" — is possible but requires encoding perspective as a meta-layer bolted onto a framework designed for flat assertion. Named graphs, RDF-star [@w3c2023rdfstar], reification, property graphs, and type-theoretic databases [@typedb] can all represent contextual meaning, but they do so awkwardly: each trades off verbosity, query complexity, tooling support, or inferential power. These are workarounds for a framework whose native grain runs in a different direction, not first-class support for the multi-perspective requirement.

This paper does not claim the problem is solved. It claims the problem is addressable — that the right abstraction is an explicit, named interpretation function (what we might call a semantic lens) that parameterizes meaning by perspective. Whether that abstraction compiles to named graphs, attributed edges, materialized views, or something not yet built is an implementation question. The requirement is architectural: the system must represent *who sees what as meaning what*, not just *what is true*.

To make this concrete: the Risk function interprets the `TRANSACTIONS` table as *exposure* in the context of regulatory reporting. Marketing interprets the same table as *customer behavior* in the context of campaign analysis. A semantic lens is the named, explicit triple `interprets(agent, asset, concept, context)` — for instance, `interprets(Risk, TRANSACTIONS, exposure, regulatory-reporting)` alongside `interprets(Marketing, TRANSACTIONS, customer-behavior, campaign-analysis)`. Both coexist. Neither overrides the other. The lens is what current systems lack: not the data, not the metadata, but the interpretation relation that connects them.

### What kind of challenge is this?

The meaning stack is a systems integration challenge, not a fundamental research problem. The risk is not "we don't know if this can work." The risk is "how long does integration take and will adoption follow."

This places it in the same category as building a modern data platform, or a city transit system. Trains exist. Tracks exist. Signaling exists. The hard part is making them work together, keeping them maintained, and getting people to ride.

### What this is not

Three common misreadings are worth preempting.

**This is not a data catalog.** Data catalogs help analysts find assets that match a known query — search, browse, read descriptions. The meaning stack addresses a different problem: navigating a structured space of concepts where the act of navigation reshapes the query itself. Catalogs answer the question you bring. The meaning stack helps you discover you are asking the wrong question.

**This is not a context graph.** Context graphs capture retrospective usage patterns — what happened, who queried what, which assets co-occur. The meaning stack captures prospective semantics — what things *are* and what they *could be used for*. These are complementary: usage evidence informs semantics, and semantics grounds usage-based recommendations. But they are fundamentally different in kind.

**This is not master data management.** MDM aims to produce canonical instances — the one true customer record, the golden source. The meaning stack embraces the opposite insight: "customer" means different things to risk and marketing, and both interpretations are correct. MDM resolves ambiguity. The meaning stack models it.

### What about AI?

Current approaches to AI over enterprise data — often marketed as "context graphs" or "agentic data platforms" — capture provenance and usage patterns: what happened, who queried what, which assets co-occur. This is genuinely valuable for recommendations and lineage.

What these approaches do not capture is prospective semantics: what things *are* and what they *could be used for*, as opposed to what people *have done* with them. A context graph can tell you that analysts frequently query tables A, B, and C together. It cannot tell you *why* — what conceptual relationship connects them — or whether table D, which nobody has queried yet, belongs in the same analysis. These are complementary signals, not competing ones: usage evidence can inform a semantic layer, and a semantic layer can ground usage-based recommendations.

Without semantic grounding, AI assistants operating on enterprise data face a specific and predictable failure mode: they make confident, plausible, wrong statements. A language model asked about "customer profitability" will generate SQL that looks reasonable but may join the wrong tables, confuse product types, or miss an entire system. It does this not because the model is bad, but because it has no access to the semantic structure that a human expert carries in her head — the structure the meaning stack is designed to make explicit and machine-navigable.

The semantic layer is not competing with AI. It is the substrate that makes AI trustworthy on enterprise data. Semantic grounding enables language models to navigate typed relationships with provenance — the same structure a human expert uses, made machine-traversable — rather than relying on column name similarity and training priors.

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

In regulated industries, this is not optional. BCBS 239 [@bcbs2013] establishes principles for accurate, complete, and timely risk data aggregation; the ECB's RDARR Guide [@ecb2024] sharpens these into an explicit requirement for complete data lineage at the attribute level, from capture to final reporting. The choice is not whether to produce this evidence, but whether to produce it as a natural byproduct of a working semantic layer or as a standalone compliance artifact. The former serves discovery, governance, and audit simultaneously. The latter serves only auditors — the same investment, dramatically different return.

### Federated evolution

Domains must be able to evolve independently while sharing meaning at boundaries. No global coordination should be required for local change.

This rules out any architecture that requires a single central team to approve all changes, or a single global model that must be updated atomically. The semantic layer is too large and too dynamic for centralized control. Domains own their concepts and mappings. Shared vocabulary at boundaries — the thin global sketch — is what enables interoperability without requiring uniformity.

---

## 7. How to Start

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

<!-- FIGURE 6: Convergence diagram. Three starting points (A: top-down, B: bottom-up, C: middle-out) shown as distinct entry arrows from different directions, all converging on the same central target: "Steady State" — a thin global sketch with federated domain implementations underneath. Each arrow labeled with its characteristic risk (A: adoption failure; B: semantic silos; C: island effect). The visual makes the key argument: the destination is the same, only the path differs. -->

---

## 8. Why It's Worth It

### The hidden tax

Industry surveys consistently find that data professionals spend between half and three-quarters of their time on data discovery, preparation, and reconciliation rather than analysis [@crowdflower2016; @figureeight2019]. Nearly half of all digital workers — not just data specialists — report difficulty finding the information they need to do their jobs [@gartner2023].

This is not a one-time cost. It is a tax on every analytical project, compounding across the organization. Every new question triggers a new round of discovery. Every new team member retraces paths that predecessors walked. Every organizational change — a new product, a new regulation, a restructuring — invalidates accumulated knowledge and restarts the cycle.

The semantic layer is not an investment in new capability. It is the elimination of a hidden tax that every data interaction currently pays. Even halving this tax produces immediate, measurable return.

### The rework trap

Two teams independently define "active customer" differently. Finance counts accounts with activity in the last 90 days. Marketing counts individuals who opened the app in the last 30 days. Both definitions are reasonable. Neither team knows the other's definition exists.

Every downstream artifact — every report, every dashboard, every model — that depends on either definition is suspect when the discrepancy surfaces. The cost is not the duplicated work. It is the reconciliation: finding every artifact affected, determining which definition each uses, deciding which to keep, and rebuilding what must change. This cost scales superlinearly with organizational complexity. The more teams, the more systems, the more products, the more opportunities for silent divergence.

### The category change

A top-10 NYC-based investment bank needed to assess insider risk: which employees, if compromised, could cause the most damage — and how much. The report required integrating employee entitlements, system and service dependencies (including cascading failure paths), business-function impact, and financial exposure estimates. Four domains, four source vocabularies, one question.

The conventional approach — build a new database, locate the source data, design ETL pipelines, produce reports — was estimated at three months. A separate team, working from a knowledge graph that already integrated much of the relevant data, produced the first useful version in under a week.[^insider] The semantic infrastructure was far from complete — the ontologies captured structure, not the rich multi-perspective graph this paper envisions — but even that partial foundation, combined with expert knowledge of the domain, was enough. Graph reasoning handled the unification of perspectives that would otherwise have consumed months of manual reconciliation.

Three months to one week is not an efficiency gain. It is a category change — from building disposable plumbing to reasoning over durable structure. And characteristically, the rapid first result generated new questions that would never have been asked under a three-month timeline. Success created demand for deeper analysis — exactly the progressive refinement pattern described in section 4.

The catch: that week depended on experts who understood both the data and the ontologies. The goal of semantic infrastructure is to democratize exactly this — to make the structural reasoning that turned three months into one week available without requiring the experts in the room.

### The regulatory floor

For regulated institutions, attribute-level lineage is not optional. BCBS 239 [@bcbs2013] sets the principles; the ECB's RDARR Guide [@ecb2024] makes the requirement explicit, demanding complete data lineage from capture to final reporting, common taxonomies, and auditable data quality controls. The question is not whether to build this capability, but whether to build it as infrastructure that serves discovery, governance, and audit simultaneously — or as a compliance artifact that serves only auditors. Same investment. Dramatically different return.

### What can go wrong

Any honest treatment of the semantic layer must name its failure modes before claiming success.

**Ontology overdesign.** Modeling the world instead of solving problems. Teams spend months building a comprehensive ontology that nobody needs. This violates federated evolution — it forces global coordination where local autonomy should suffice. Cure: always tie concepts to use cases. If a concept does not serve a question someone is asking, it does not belong in the model yet.

**Contract theater.** Formal agreements that nobody reads or enforces. Governance artifacts that exist to satisfy auditors, not to serve users. This undermines audit evidence as byproduct — when governance is a separate activity, it decays. Cure: make contracts machine-readable and machine-enforced. A contract that a system can check is more valuable than a contract a human must remember.

**Stale mappings.** The ontology says X, the data says Y, nobody notices. This is a failure of bidirectional traceability — the link between concept and physical asset has broken without anyone detecting the break. Cure: automated consistency checks that run continuously, not annually.

**Semantic drift without detection.** The meaning of a concept changes over time — through organizational change, through product evolution, through accumulated informal reinterpretation — but the formal model does not reflect the change. This is silent incompleteness at the semantic level, and it is the worst failure mode. It violates monotonicity: the system has changed in a way that invalidates existing structure without anyone authorizing or detecting the change. Cure: continuous validation that compares actual usage patterns against the formal model, surfacing divergence before it causes harm.

**Adoption collapse.** The system works, but nobody uses it because Slack and tribal knowledge are easier. No property of the system survives if nobody uses it. Cure: design for the path of least resistance. The semantic layer must be where people naturally go when they have a data question, not where governance tells them to go.

**AI hallucination from weak grounding.** Language models make confident, wrong statements about data because they lack access to semantic structure. This is a failure of multi-level reasoning independence — the model operates at the physical level (column names, table structures) without access to the concept level that gives those artifacts meaning. Without grounding, AI amplifies the very problem the meaning stack solves: plausible-sounding answers that are silently incomplete or wrong.

These failure modes are not speculative. They are drawn from decades of experience with enterprise data management. Each has known mitigations. The purpose of listing them is not to discourage investment but to ensure that investment is directed at the real risks rather than the imagined ones.

---

## 9. Return to the Analyst

Monday afternoon, a few months later. The same analyst receives a similar question: profitability analysis across a new product segment. The environment has changed.

She starts at the concept level. "Product profitability" leads her to a structured decomposition: revenue components, cost allocation models, risk adjustments, segmentation dimensions. She did not build this structure. It was built incrementally by domain teams working on their own questions, following shared conventions.

Navigating from "revenue" she discovers that the new segment uses a pricing model she has not seen before. The system surfaces it — not because someone anticipated her question, but because the concept of "pricing model" is connected to "revenue" in the shared vocabulary, and the new model was added when the product team mapped their domain. She follows the link. Her question grows a dimension she did not anticipate. This is the system working as intended.

She traces concepts to logical models, logical models to physical tables. She checks quality profiles and access permissions. The traceability is bidirectional — she can see what concepts each table serves, and what tables each concept requires. Coverage gaps are visible, not silent.

Her question evolved through interaction with the structure. Her final analysis shares perhaps half its concepts with her initial question. But the evolution took a day, not a week. She spent her time on analysis — on understanding profitability, not on finding and reconciling data.

This is not a utopia. She still has hard analytical work to do. The data is still messy in places. Some mappings are incomplete. The semantic layer is an imperfect, evolving infrastructure, not a finished product.

But the nature of her work has changed. She is no longer building disposable plumbing for each question. She is navigating durable structure that improves with each use. The gap between her intent and the data has not disappeared. It has become navigable.

That is the value of the meaning stack.

### The argument in brief

The gap between human intent and enterprise data is structured, multi-level, and perspectival. It cannot be closed by better metadata, better catalogs, or better search alone. Closing it requires an explicit semantic layer — a topology of typed relationships across levels of abstraction, domains, and perspectives — that satisfies six non-negotiable properties: multi-level reasoning independence, bidirectional traceability, multiple valid perspectives, monotonicity under extension, audit evidence as byproduct, and federated evolution. Every component needed to build this layer exists in production today. The challenge is integration, not research. Start with use cases that cross domain boundaries, invest in the thin global sketch that makes domains composable, and build a system that learns from the people who use it. The meaning stack is not a product to be purchased. It is a protocol to be adopted — and the organizations that adopt it first will spend their time on analysis, not plumbing.

---

*This paper is upstream of any specific implementation or standards choice. It frames the problem and establishes the principles. Specific architectural proposals, technology evaluations, and implementation strategies follow in companion documents.*

---

[^insider]: Based on the author's direct experience. Institution and specific details anonymized.

<!-- pandoc generates the References section automatically from references.bib -->
