# TMS References

Organized by relevance to paper sections. Format: citation key, full reference, relevance note.

---

## Foundations of Meaning and Semantics (Section 2)

**[Frege 1892]** Frege, Gottlob. "Über Sinn und Bedeutung" (On Sense and Reference). *Zeitschrift für Philosophie und philosophische Kritik*, 100:25–50, 1892.
- Introduces the sense/reference distinction: same reference (Venus), different senses ("morning star" vs "evening star")
- Directly grounds the multi-perspective requirement: same data asset, different interpretations by different agents
- **TMS use: Section 2b — formal grounding for perspectival semantics. Section 6 — architectural invariant for multiple valid interpretations.**

**[Saussure 1916]** Saussure, Ferdinand de. *Course in General Linguistics* (Cours de linguistique générale). Edited by Charles Bally and Albert Sechehaye. Payot, 1916.
- Meaning arises from difference and relationship within a system, not from correspondence to external objects
- The signifier/signified relationship is arbitrary and conventional
- **TMS use: Section 2b — taxonomy as meaning-generating structure (not filing cabinet). Concepts derive meaning from their relationships to other concepts.**

**[Ogden-Richards 1923]** Ogden, C.K. and I.A. Richards. *The Meaning of Meaning: A Study of the Influence of Language upon Thought and of the Science of Symbolism*. Harcourt, Brace & World, 1923.
- The semiotic triangle: symbol ↔ thought/concept ↔ referent
- Connection between symbol and referent is INDIRECT — mediated by a concept held by an interpreter
- No direct link between word and thing; only through the mind of someone interpreting
- **TMS use: Section 2b — the concept layer is epistemically necessary, not optional. Without concepts mediating between data artifacts and reality, no semantic connection exists.**

**[Wittgenstein 1953]** Wittgenstein, Ludwig. *Philosophical Investigations* (Philosophische Untersuchungen). Blackwell, 1953.
- "The meaning of a word is its use in the language" (§43)
- Different language games give the same word different meanings
- Meaning is constituted by practice, not by static definition
- **TMS use: Section 2b — justifies learning loop. Usage patterns contribute to meaning as evidence. Section 8 — operating model where the semantic layer improves through use.**

**[Tarski 1933]** Tarski, Alfred. "The Concept of Truth in Formalized Languages" (Pojęcie prawdy w językach nauk dedukcyjnych). *Studia Philosophica*, 1:261–405, 1933.
- Foundational model-theoretic semantics: truth relative to an interpretation
- Model M = (D, I) where D is domain and I is interpretation function
- **TMS use: Section 2b — formal basis for "same symbols, different interpretation function = different semantics." The interpretation function I is where perspective lives.**

**[Montague 1970]** Montague, Richard. "English as a Formal Language." In Bruno Visentini et al. (eds.), *Linguaggi nella Società e nella Tecnica*, pp. 189–224. Edizioni di Comunità, 1970.
- https://doi.org/10.1111/j.1755-2567.1970.tb00434.x
- Demonstrates that natural language can be treated with the same formal rigor as logical languages
- **TMS use: Section 2b — foundational for compositional model-theoretic semantics.**

**[Montague 1973]** Montague, Richard. "The Proper Treatment of Quantification in Ordinary English." In J. Hintikka, J. Moravcsik, and P. Suppes (eds.), *Approaches to Natural Language*, pp. 221–242. Reidel, 1973.
- Extends model-theoretic semantics to natural language
- Compositionality: meaning of whole derived from meanings of parts and their mode of combination
- **TMS use: Section 2b — supports compositionality across meaning stack layers.**

**[Davidson 1967]** Davidson, Donald. "Truth and Meaning." *Synthese* 17(1):304–323, 1967.
- https://doi.org/10.1007/BF00485035
- Proposes that a theory of meaning for a language can be given via a Tarskian truth theory
- Meaning of a sentence = its truth conditions
- **TMS use: Section 2b — truth-conditional foundation. A semantic layer that can't support valid inference isn't doing semantics.**

**[Lewis 1970]** Lewis, David. "General Semantics." *Synthese* 22(1–2):18–67, 1970.
- https://doi.org/10.1007/BF00413598
- Extends Montague's program with intensional semantics: meanings as functions from contexts (possible worlds) to extensions
- Formalizes context-dependence as a parameter of the interpretation function
- **TMS use: Section 2b — direct formal precedent for "context-parameterized interpretation." Different contexts (= perspectives) yield different extensions from the same intension.**

**[Harris 1954]** Harris, Zellig S. "Distributional Structure." *WORD* 10(2–3):146–162, 1954.
- https://doi.org/10.1080/00437956.1954.11659520
- "Difference of meaning correlates with difference of distribution"
- Foundational for distributional/computational semantics (word2vec, embeddings)
- **TMS use: Section 2b — justifies embedding-based similarity as a valid (if partial) semantic signal. Usage patterns carry meaning information.**

**[RDF 1.1 Semantics]** W3C. "RDF 1.1 Semantics." W3C Recommendation, 25 February 2014.
- https://www.w3.org/TR/2014/REC-rdf11-mt-20140225/
- Defines formal model-theoretic semantics and entailment regimes for RDF
- Explicitly acknowledges that not all social/usage meaning is captured by the formal semantics
- **TMS use: ISSUE-01 — RDF's own specification admits its semantic scope is bounded. The gap between RDF's formal semantics and enterprise meaning is acknowledged by the standard itself.**

**[Gruber 1993]** Gruber, Thomas R. "Toward Principles for the Design of Ontologies Used for Knowledge Sharing." *International Journal of Human-Computer Studies*, 43(5-6):907–928, 1995. (Originally presented 1993.)
- "An ontology is an explicit specification of a conceptualization"
- Distinguishes ontology as computational artifact from philosophical ontology
- **TMS use: Section 2b — grounding for the relationship between formal ontologies and shared meaning. Section 5 — feasibility evidence.**

**[Guarino 2009]** Guarino, Nicola, Daniel Oberle, and Steffen Staab. "What Is an Ontology?" In Steffen Staab and Rudi Studer (eds.), *Handbook on Ontologies*, 2nd ed., pp. 1–17. Springer, 2009.
- https://iaoa.org/isc2012/docs/Guarino2009_What_is_an_Ontology.pdf
- Formalizes Gruber's definition: conceptualization as intentional rather than extensional
- Distinguishes intended models from all possible models of a logical theory
- **TMS use: Section 2b — the distinction between extensional (what's recorded) and intensional (what's meant) is central to the meaning stack.**

**[Guizzardi 2023]** Guizzardi, Giancarlo, et al. "Semantics, Ontology and Explanation." *Data & Knowledge Engineering*, 2024.
- https://www.sciencedirect.com/science/article/pii/S0169023X24000491
- "Semantics is a function mapping elements in a domain of symbols to a semantic domain"
- Introduces "ontological unpacking" — revealing the ontological conceptual model behind an information artifact
- **TMS use: Section 2b — formal definition of semantics as function. Concept of ontological unpacking parallels the meaning stack's layer traversal.**

---

## Knowledge Representation and Standards (Section 5 — Feasibility)

**[DCAT 3]** W3C. "Data Catalog Vocabulary (DCAT) - Version 3." W3C Recommendation, 2024.
- https://www.w3.org/TR/vocab-dcat-3/
- Vocabulary for data catalogs used by EU and US federal government
- **TMS use: Section 5a — existence proof that vocabulary standards are mature and in production.**

**[SKOS]** W3C. "SKOS Simple Knowledge Organization System Reference." W3C Recommendation, 18 August 2009.
- https://www.w3.org/TR/skos-reference/
- Vocabulary for taxonomies, thesauri, and controlled vocabularies
- Supports hierarchical, associative, and equivalence relationships
- **TMS use: Section 5a — existence proof for vocabulary management standards.**

**[OWL 2]** W3C. "OWL 2 Web Ontology Language." W3C Recommendation, 11 December 2012.
- https://www.w3.org/TR/owl2-overview/
- Ontology language for formal semantic modeling
- **TMS use: Section 5a — existence proof for formal ontology standards.**

**[SHACL]** W3C. "Shapes Constraint Language (SHACL)." W3C Recommendation, 20 July 2017.
- https://www.w3.org/TR/shacl/
- Constraint language for validating RDF graphs
- **TMS use: Section 5a — existence proof for validation standards.**

**[RDF 1.1]** W3C. "RDF 1.1 Concepts and Abstract Syntax." W3C Recommendation, 25 February 2014.
- https://www.w3.org/TR/rdf11-concepts/
- Foundation data model for linked data and knowledge graphs
- **TMS use: Section 5a — existence proof. ISSUE-01 — RDF's assertion model vs. interpretation model.**

**[PROV-O]** W3C. "PROV-O: The PROV Ontology." W3C Recommendation, 30 April 2013.
- https://www.w3.org/TR/prov-o/
- ISO-standardized provenance vocabulary
- **TMS use: Section 5a — existence proof for lineage/provenance standards.**

**[ODRL 2.2]** W3C. "ODRL Information Model 2.2." W3C Recommendation, 15 February 2018.
- https://www.w3.org/TR/odrl-model/
- Machine-readable policy language for permissions, prohibitions, obligations
- **TMS use: Section 5a — existence proof for policy expression standards.**

**[DPROD 2024]** Object Management Group. "Data Product Ontology (DPROD) Version 1.0." OMG Specification, 2024.
- https://www.omg.org/spec/DPROD/
- Extends W3C DCAT for data product metadata
- **TMS use: Section 5a — existence proof for data product standards.**

**[LinkML]** Moxon, Sierra, et al. "LinkML: A General-Purpose Modeling Language." 2023.
- https://linkml.io/
- Schema modeling with multi-format code generation (JSON Schema, SHACL, SQL DDL, etc.)
- **TMS use: Section 5a — existence proof for "define once, derive many" schema modeling.**

---

## Knowledge Graphs at Scale (Section 5 — Feasibility)

**[FIBO]** EDM Council. "Financial Industry Business Ontology (FIBO)."
- https://spec.edmcouncil.org/fibo/
- Industry-standard ontology for financial services
- **TMS use: Section 5a — existence proof for domain ontology at scale. ISSUE-03 — potential seed taxonomy for financial services. ISSUE-01 — investigate how FIBO handles multi-perspective semantics.**

**[Google KG]** Singhal, Amit. "Introducing the Knowledge Graph: things, not strings." Google Blog, May 16, 2012.
- https://blog.google/products/search/introducing-knowledge-graph-things-not/
- Demonstrates knowledge graph at web scale
- **TMS use: Section 5a — existence proof that semantic structure works at scale.**

**[Wikidata]** Vrandečić, Denny, and Markus Krötzsch. "Wikidata: A Free Collaborative Knowledgebase." *Communications of the ACM* 57(10):78–85, 2014.
- https://doi.org/10.1145/2629489
- Collaborative knowledge graph with millions of items and community governance
- **TMS use: Section 5a — existence proof for collaborative semantic modeling. Section 8d — evidence that community-governed semantic resources can work.**

---

## Regulatory Drivers (Section 8)

**[BCBS 239]** Basel Committee on Banking Supervision. "Principles for Effective Risk Data Aggregation and Risk Reporting." Bank for International Settlements, January 2013.
- https://www.bis.org/publ/bcbs239.htm
- Requires data lineage, common taxonomy, demonstrable audit trails
- **TMS use: Section 8c — regulatory floor argument.**

**[ECB RDARR]** European Central Bank. "Guide on Effective Risk Data Aggregation and Risk Reporting." ECB Banking Supervision, May 2024.
- Machine-readable lineage at data attribute level
- **TMS use: Section 8c — regulatory floor argument.**

---

## Discovery and Information Seeking (Section 4)

**[Bates 1989]** Bates, Marcia J. "The Design of Browsing and Berrypicking Techniques for the Online Search Interface." *Online Review* 13(5):407–424, 1989.
- https://doi.org/10.1108/eb024320
- Berrypicking model: search queries evolve, information is gathered iteratively from multiple sources
- Users don't formulate one perfect query — they adapt as they learn
- **TMS use: Section 4 — academic grounding for progressive refinement as the natural mode of information seeking, not a fallback. ISSUE-11 — prior art for the discovery UX pattern.**

**[Marchionini 2006]** Marchionini, Gary. "Exploratory Search: From Finding to Understanding." *Communications of the ACM* 49(4):41–46, 2006.
- https://doi.org/10.1145/1121949.1121979
- Distinguishes lookup search (known-item) from exploratory search (learning, investigating)
- Exploratory search involves learning and understanding, not just finding
- **TMS use: Section 4 — the meaning stack supports exploratory search, not just lookup. The analyst's journey IS exploratory search applied to enterprise data.**

---

## Emergence and Multi-Level Systems (Section 3)

**[Simon 1962]** Simon, Herbert A. "The Architecture of Complexity." *Proceedings of the American Philosophical Society* 106(6):467–482, 1962.
- Nearly-decomposable systems: interactions within subsystems are stronger than between
- Complex systems have hierarchical structure that enables understanding and evolution
- **TMS use: Section 3 — grounding for why meaning has identifiable layers. Section 6d — monotonicity under extension relates to nearly-decomposable architecture.**

---

## Multi-Perspective Modeling (ISSUE-01)

**[RDF-star]** W3C. "RDF-star and SPARQL-star." W3C Community Group Report.
- https://w3c.github.io/rdf-star/
- Extension allowing triples to be subjects of other triples
- **TMS use: ISSUE-01 — one possible resolution for perspective-qualified semantics in RDF.**

**[TypeDB]** Vaticle. "TypeDB: The Polymorphic Database."
- https://typedb.com/
- Type-theoretic database where relationships are first-class entities with attributes
- Context modeling through typed, attributed relationships
- **TMS use: ISSUE-01 — alternative representation that handles perspective more naturally than RDF triples.**

---

## Economic Arguments (Section 8)

**[Gartner 2023 Digital Workers]** Gartner, Inc. "Gartner Survey Reveals 47% of Digital Workers Struggle to Find the Information Needed to Effectively Perform Their Jobs." Gartner Newsroom, 10 May 2023.
- https://www.gartner.com/en/newsroom/press-releases/2023-05-10-gartner-survey-reveals-47-percent-of-digital-workers-struggle-to-find-the-information-needed-to-effectively-perform-their-jobs
- 47% of digital workers (not just data specialists) cannot find what they need
- **TMS use: Section 8a — sourced claim for the "hidden tax" argument. Stronger than data-scientist-only surveys because it covers the entire knowledge workforce.**

**[Crowdflower 2016]** CrowdFlower. "2016 Data Science Report." CrowdFlower (now Figure Eight), 2016.
- https://visit.figure-eight.com/rs/416-ZBE-142/images/CrowdFlower_DataScienceReport_2016.pdf
- 60% of data scientist time on cleaning and organizing data; 19% on collecting data sets
- **TMS use: Section 8a — sourced claim for data professional time allocation.**

**[Dodds 2020]** Dodds, Leigh. "Do data scientists spend 80% of their time cleaning data? Turns out, no?" Lost Boy blog, 31 January 2020.
- https://blog.ldodds.com/2020/01/31/do-data-scientists-spend-80-of-their-time-cleaning-data-turns-out-no/
- Traces the "80%" citation chain: circular (IBM → HBR → IBM → Crowdflower). Actual survey data ranges 50–60% at most.
- **TMS use: Internal reference — ensures we don't use the debunked 80% figure. See ISSUE-15.**

**[IBM Data Quality]** Redman, Thomas C. "Bad Data Costs the U.S. $3 Trillion Per Year." Harvard Business Review, 22 September 2016.
- https://hbr.org/2016/09/bad-data-costs-the-u-s-3-trillion-per-year
- Poor data quality costs ~$3.1 trillion/year to US economy
- **TMS use: Section 8a — economic scale of the problem.**

---

## Governance and Operating Model (Section 8)

**[Hohfeld 1919]** Hohfeld, Wesley Newcomb. *Fundamental Legal Conceptions as Applied in Judicial Reasoning*. Yale University Press, 1919.
- Defines eight fundamental legal relations: Privilege, Duty, Claim, Power, Liability, Immunity, No-Right, Disability
- Any normative relationship can be decomposed into these primitives
- **TMS use: Section 8d — if the semantic layer is a "protocol," governance becomes a question of normative relations. Who has the *power* to define concepts? Who has the *duty* to maintain mappings? Hohfeldian analysis could formalize the social contract. Downstream architecture, not TMS itself — but referenced as theoretical grounding.**
- *Source: RL2 project (internal path — omit from publication)*

**[Promise Theory]** Burgess, Mark, and Jan Bergstra. *Promise Theory: Principles and Applications*. 2014.
- http://markburgess.org/promises.html
- Voluntary cooperation model: agents make promises about their own behavior, not demands on others
- Scales without central authority; aligns with distributed governance
- **TMS use: Section 8d — the operating model for a semantic layer across autonomous domain teams. Teams *promise* to maintain their mappings to shared vocabulary. No central mandate required. This is the "protocol, not product" claim formalized.**
- *Source: RL2 project (internal path — omit from publication)*

**[von Wright 1963]** von Wright, Georg Henrik. *Norm and Action: A Logical Enquiry*. Routledge & Kegan Paul, 1963.
- Foundational distinction between action norms (obligation to *do* A) and state norms (obligation that *p be the case*)
- **TMS use: Section 8d — governance of the semantic layer involves both: action norms (teams must update mappings when schemas change) and state norms (the semantic layer must always be traceable end-to-end). Different enforcement mechanisms for each.**
- *Source: RL2 project (internal path — omit from publication)*

---

## Enterprise Data Architecture (Sections 3, 7, 8)

**[Kimball 1996]** Kimball, Ralph. *The Data Warehouse Toolkit: Practical Techniques for Building Dimensional Data Warehouses*. John Wiley & Sons, 1996.
- Dimensional modeling: facts and dimensions as the organizing abstraction for analytical data
- Conformed dimensions as shared vocabulary across business processes
- **TMS use: Section 3 — historical context. Conformed dimensions were an early attempt at shared semantics; the meaning stack generalizes the same impulse beyond star schemas.**

**[Inmon 2005]** Inmon, W.H. *Building the Data Warehouse*. 4th ed. John Wiley & Sons, 2005.
- Top-down enterprise data warehouse: model the enterprise first, derive departmental views
- Normalized hub as single source of truth
- **TMS use: Section 7 — Route A (top-down) is Inmon's strategy applied to semantics. Same strengths (coherence) and same failure mode (unused comprehensive artifacts).**

**[Dehghani 2022]** Dehghani, Zhamak. *Data Mesh: Delivering Data-Driven Value at Scale*. O'Reilly Media, 2022.
- Four principles: domain ownership, data as a product, self-serve platform, federated computational governance
- Decentralized ownership with interoperability through standards
- **TMS use: Section 7 — the meaning stack is arguably the "federated computational governance" layer of Data Mesh made concrete. Route C (use-case-first) aligns with domain ownership; the thin global sketch is the governance layer. Section 8d — "protocol, not product" directly parallels Dehghani's federated governance.**

---

## Cross-References to RL2

> **⚠️ INTERNAL ONLY — not for publication.** The RL2 local paths and cross-reference table below are working notes. For publication, cite the primary sources directly (all are listed above with full bibliographic entries). Remove this section before finalizing the paper bibliography.

Additional RL2 references with secondary relevance to TMS (see `/Users/matthias/src/RL2/RL2_References.md` for full entries):

| RL2 Reference | TMS Relevance |
|---|---|
| [DCAT] | Feasibility — catalog vocabulary standard (already cited above) |
| [SHACL] | Feasibility — validation standard (already cited above) |
| [OWL 2] | Feasibility — ontology language (already cited above) |
| [RDF 1.1] | Feasibility + ISSUE-01 (already cited above) |
| [ODRL 2.2] | Feasibility — policy expression standard (already cited above) |
| [DPROD 2024] | Feasibility — data product standard (already cited above) |
| [ODCS] | Feasibility — data contract standard |
| [Defeasible Normative Reasoning] | Potential — conflict resolution when perspectives disagree |
| [I/O Logic 2000] | Potential — formal model for "if context X, then meaning Y" derivation |
