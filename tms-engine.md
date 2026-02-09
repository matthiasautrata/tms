---
title: "TMS-engine (The Meaning Stack - Topology Meets Semantics)"
subtitle: "Architecture Decision and Delivery Plan"
author: Matthias Autrata
date: 2026-02-09
version: 0.4
bibliography: references.bib
csl: chicago-author-date.csl
reference-section-title: References
---

# TMS-engine Architecture: A Pragmatic Path to Semantic Navigation

## Executive Summary

TMS-engine implements *The Meaning Stack* — a semantic topology bridging intent and data — through a phased, pragmatic architecture. We start with a **monotonic PostgreSQL core** using URIs as the identity fabric, run an **LLM-assisted mapping bootstrap from Week 1**, and selectively add specialized reasoning engines only when justified by specific scaling or complexity needs. The design prioritizes semantic **exploration** (question refinement and perspective comparison), not only semantic lookup, which is where most existing stacks plateau.

---

## 1. Architectural Principles

### 1.1 Core Philosophy
- **Truth lives in PostgreSQL**: Append-only events form the canonical semantic record
- **URIs unify identity**: Consistent naming enables federation and traceability
- **Engines are sidecars**: Nemo, ASP, and vector indexes complement — never replace — the core
- **Complexity earns its keep**: Add components only when clear triggers justify them
- **Human input must compound**: Analysts review and correct suggestions; the system captures rationale once and reuses it everywhere

### 1.2 The Three-Layer Truth Model
```
Layer 1: Canonical Truth (PostgreSQL events)
    ↓ Derivation/validation
Layer 2: Derived Truth (SQL/Nemo materializations)  
    ↓ Perspective analysis
Layer 3: Perspective Outputs (ASP stable models)
```
Each layer depends on the one above; promotion to canonical requires explicit assertion.

---

## 2. Phase 1: PostgreSQL + URIs Foundation + LLM Bootstrap (Weeks 1-3)

### 2.1 Why Start Here
PostgreSQL delivers 80% of TMS value with 20% of complexity:
- **P4 Monotonicity**: Append-only tables prevent semantic drift
- **P5 Audit evidence**: Complete transaction log with provenance
- **P2 Traceability**: Foreign keys enable bidirectional navigation
- **Enterprise-ready**: Ubiquitous, battle-tested, operationally simple

### 2.2 Core Schema
```sql
-- Append-only interpretation events form the single source of truth
CREATE TABLE interpretation_events (
    event_uri TEXT PRIMARY KEY CHECK (event_uri LIKE 'urn:tms:event:%'),
    op TEXT NOT NULL CHECK (op IN ('assert', 'retract')),
    binding_uri TEXT NOT NULL CHECK (binding_uri LIKE 'urn:tms:binding:%'),
    agent_uri TEXT NOT NULL CHECK (agent_uri LIKE 'urn:tms:agent:%'),
    asset_uri TEXT NOT NULL CHECK (asset_uri LIKE 'urn:tms:asset:%'),
    concept_uri TEXT NOT NULL CHECK (concept_uri LIKE 'urn:tms:concept:%'),
    context_uri TEXT NOT NULL CHECK (context_uri LIKE 'urn:tms:context:%'),
    asserted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    valid_from TIMESTAMPTZ NOT NULL,
    evidence JSONB NOT NULL DEFAULT '{}',
    asserted_by TEXT NOT NULL  -- who made this interpretation
);

-- Current active bindings (materialized view for performance)
CREATE VIEW active_bindings AS
WITH latest_events AS (
    SELECT DISTINCT ON (binding_uri) *
    FROM interpretation_events
    ORDER BY binding_uri, asserted_at DESC
)
SELECT binding_uri, agent_uri, asset_uri, concept_uri, context_uri, 
       asserted_at, evidence
FROM latest_events
WHERE op = 'assert';

-- Critical query path index: concept + context + effective time filters
CREATE INDEX idx_ie_concept_context_valid
    ON interpretation_events (concept_uri, context_uri, valid_from DESC, asserted_at DESC);

-- Reverse trace and impact analysis index
CREATE INDEX idx_ie_asset_context_valid
    ON interpretation_events (asset_uri, context_uri, valid_from DESC, asserted_at DESC);

-- Flexible evidence lookup for provenance and review workflows
CREATE INDEX idx_ie_evidence_gin
    ON interpretation_events USING GIN (evidence);
```

### 2.3 URI Design: The Identity Fabric
```python
# Consistent URI patterns enable unambiguous references
URIs = {
    "agent": "urn:tms:agent:{domain}:{role}",
    "asset": "urn:tms:asset:{system}:{schema}:{name}[/{part}]",
    "concept": "urn:tms:concept:{domain}:{name}[@{version}]", 
    "context": "urn:tms:context:{domain}:{purpose}",
    "binding": "urn:tms:binding:{uuid}",
    "event": "urn:tms:event:{timestamp}:{uuid}"
}
```

### 2.4 Standardized Lens Contract (`interprets`) 
```json
{
  "@context": {
    "tms": "urn:tms:",
    "agent": "tms:agent_uri",
    "asset": "tms:asset_uri",
    "concept": "tms:concept_uri",
    "context": "tms:context_uri",
    "effective_from": "tms:valid_from",
    "evidence": "tms:evidence"
  },
  "@type": "tms:InterpretationBinding",
  "required": ["agent", "asset", "concept", "context", "effective_from"],
  "notes": [
    "Concept labels are non-unique; concept_uri and optional @version are authoritative.",
    "This frame is the canonical export/import contract across tools and partners."
  ]
}
```

### 2.5 Immediate Value (End of Phase 1)
- **Analysts**: Find assets for concepts 50% faster via `trace_bindings` API
- **Engineers**: Stable semantic contracts between systems
- **Governance**: Complete audit trail of who interpreted what when
- **Measurable**: Daily semantic quality report (coverage, freshness, conflicts)

### 2.6 Parallel Track A: LLM-Assisted Mapping Bootstrap (Starts Week 1)
Use the LLM as a data-preparation accelerator before analyst-facing chat:
1. Ingest existing artifacts (`dbt`, SQL DDL, wiki pages, Confluence, report docs, code comments).
2. Generate top-`k` candidate `concept_uri` bindings per asset with confidence and rationale.
3. Route candidates to a human review queue (accept/edit/reject in seconds).
4. Persist accepted outputs as `interpretation_events` with model provenance in `evidence` and seed context-graph links.

Success metrics for this track:
- Suggestion acceptance rate >= 40% by end of Week 2
- Median review time per suggestion < 90 seconds
- Net positive binding growth week-over-week without increasing analyst mapping time

---

## 3. Phase 2: API & Analyst Flow (Weeks 4-5)

### 3.1 Core API Surface
```python
# Essential endpoints for discovery and validation
@router.get("/trace/concept/{concept_uri}")
async def trace_concept(concept_uri: str) -> Dict:
    """What assets realize this concept? (P2: downward traceability)"""
    
@router.get("/trace/asset/{asset_uri}")  
async def trace_asset(asset_uri: str) -> Dict:
    """What concepts does this asset participate in? (P2: upward traceability)"""

@router.get("/coverage")
async def coverage_report() -> Dict:
    """Which concepts lack realization? (silent incompleteness detection)"""

@router.post("/interpret")
async def add_interpretation(binding: BindingCreate) -> Dict:
    """Assert a new interpretation (event logged for P4/P5)"""

@router.get("/topology/subgraph")
async def topology_subgraph(seed_uri: str, depth: int = 2) -> Dict:
    """Graph neighborhood for vertical navigation, lateral discovery, backtracking"""
```

### 3.2 Daily Operations Pattern
```bash
# Batch processing maintains derived views
00:45  Ingest docs + metadata for mapping bootstrap
01:00  Generate LLM candidate bindings + confidence
01:10  Process analyst-approved candidates into interpretation_events
01:30  Refresh materialized views
02:00  Generate coverage/gap + review-backlog report
03:00  Publish semantic quality dashboard + topology snapshots
```

### 3.3 Success Criteria (Phase 2 Gate)
- **✓** 10+ successful daily runs without intervention
- **✓** Measured 30-50% reduction in discovery time for pilot analysts
- **✓** 100% traceability for all produced bindings
- **✓** Deterministic daily quality report
- **✓** Mapping workflow stays review-first (no analyst free-text bottleneck)

### 3.4 Visual Feedback (Non-Negotiable)
Analyst adoption depends on visible topology, not only API responses:
- **Vertical navigation**: concept -> assets -> fields -> reports
- **Lateral discovery**: related concepts and neighboring contexts
- **Backtracking**: click-through provenance path from answer to raw evidence
- **Trust signal**: every node/edge shows `as_of`, source URI, and confidence

---

## 4. Phase 3: Analyst-Facing LLM Integration via MCP (Weeks 6-7)

### 4.1 Grounded LLM Interaction
```
LLM Agent → MCP Tools (typed, deterministic) → TMS API → PostgreSQL Core
```

### 4.2 Minimal Tool Surface (6-9 tools max)
```python
@tool
def resolve_terms(terms: List[str]) -> List[ConceptCandidate]:
    """Vector similarity finds concept candidates"""
    
@tool  
def get_concept(concept_uri: str) -> ConceptDetail:
    """Authority concept definition and relationships"""
    
@tool
def trace_bindings(concept_uri: str) -> List[Binding]:
    """Assets realizing concept with provenance"""
    
@tool
def coverage_report() -> CoverageSummary:
    """Gaps and stale mappings"""
    
@tool
def build_query_plan(question: str) -> StructuredPlan:
    """Retrieval plan, not free-form execution"""
```

### 4.3 Non-Negotiable Guardrails
1. **Tool outputs are typed JSON**, not prose blobs
2. **Every answer cites source URIs** and `as_of` timestamp
3. **LLM never fabricates joins** — must use semantic tools
4. **Inferred outputs require explicit assertion** to become canonical
5. **Bootstrap LLM suggestions are non-canonical** until human-approved and event-logged

### 4.4 Vector Index (HNSW) for Candidate Retrieval
- **When to add**: Natural language vocabulary drift causes poor exact-match recall
- **What it gives**: High-recall concept candidates before symbolic validation
- **Why it matters**: Better LLM grounding at minimal cost; fewer wrong starts

---

## 5. Optional Sidecars: Add Only When Triggered

### 5.1 Nemo: For Scalable Monotonic Inference
**Trigger**: Recursive SQL/rule maintenance starts to bottleneck
**What it gives**: Deterministic forward-chaining, scalable transitive closure
**Example use**: `broader*` (inheritance), `part_of*` (composition) at scale
**Integration**: Daily batch materialization from PostgreSQL events

```prolog
// Nemo rule example: inheritance propagation
inferred_binding(Agent, Asset, Super, Context) :-
    binding(Agent, Asset, Sub, Context),
    broader_transitive(Super, Sub).
```

### 5.2 ASP: For Multi-Perspective Reasoning  
**Trigger**: Unresolved interpretive conflicts repeatedly block decisions
**What it gives**: Explicit perspective computation under constraints
**Example use**: Risk vs Marketing interpretations of same data
**Integration**: Sidecar analysis; results can be promoted via assertion
**Operating requirement**: Assign at least one dedicated engineer comfortable with logic programming

```prolog
% ASP: Each stable model = one consistent perspective
{ active(binding1) ; active(binding2) } :- conflicting(binding1, binding2).
:- active(B1), active(B2), direct_conflict(B1, B2).
```

### 5.3 Streaming CDC
**Trigger**: Daily freshness breaches agreed SLA
**Alternative**: Keep daily batch until justified

---

## 6. Appendix B.5 Alignment: Identity and Role-Based Resolution

Appendix B.5 in `/Users/matthias/src/TMS/tms-architecture.md` is aligned with TMS-engine, but not fully implemented in early phases.

### 6.1 Support Status

| B.5 Requirement | Current Support | Mechanism |
|-----------|---------|------------|
| URI-based identity anchors | Full | URI contract for agents/assets/concepts/contexts |
| Perspectival identity assertions | Full | `agent_uri` + `context_uri` in canonical events |
| Auditable identity evidence | Full | `asserted_by`, `asserted_at`, `evidence` fields |
| Explicit role participation (`plays`) | Partial | Can be approximated through concept/context bindings |
| Role compatibility (`compatible`) | Missing | Planned in ASP/Nemo sidecars |
| Cross-domain isomorphism checks | Partial | Namespace support exists; formal equivalence checks are future work |

### 6.2 Planned Extension (Phase 5+)

```sql
-- Explicit role participation: entity plays role in context
CREATE TABLE role_assignments (
    entity_uri TEXT NOT NULL,
    role_uri TEXT NOT NULL,
    context_uri TEXT NOT NULL,
    valid_from TIMESTAMPTZ NOT NULL,
    evidence JSONB NOT NULL DEFAULT '{}',
    asserted_by TEXT NOT NULL,
    asserted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (entity_uri, role_uri, context_uri, valid_from)
);

-- Identity assertions as first-class events
CREATE TABLE identity_events (
    event_uri TEXT PRIMARY KEY CHECK (event_uri LIKE 'urn:tms:event:%'),
    op TEXT NOT NULL CHECK (op IN ('identify', 'separate')),
    agent_uri TEXT NOT NULL,
    entity1_uri TEXT NOT NULL,
    entity2_uri TEXT NOT NULL,
    context_uri TEXT NOT NULL,
    confidence DOUBLE PRECISION,
    evidence JSONB NOT NULL DEFAULT '{}',
    asserted_by TEXT NOT NULL,
    asserted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (entity1_uri <> entity2_uri)
);
```

### 6.3 LLM/MCP Identity Tools (Phase 5+)

```python
@tool
def resolve_entity(entity_hints: Dict) -> List[EntityCandidate]:
    """Role-aware entity resolution candidates"""

@tool
def check_role_compatibility(entity1_uri: str, entity2_uri: str, context_uri: str) -> Dict:
    """Compatibility/constraint check for identity decisions"""
```

### 6.4 Why This Is Deferred

Phase 1-3 optimizes for discovery-tax reduction. Full B.5 formalization is added only when role/identity ambiguity becomes a recurring blocker. This preserves delivery speed without closing the extension path.

---

## 7. Invariant Coverage Map

| Invariant | PostgreSQL Mechanism | Extended by |
|-----------|---------------------|-------------|
| **P1** Multi-level independence | Separate tables per level | Nemo rules per level |
| **P2** Bidirectional traceability | Foreign keys + reverse indexes | Graph materialization |
| **P3** Multiple perspectives | - | ASP stable models |
| **P4** Monotonicity | Append-only event log | Nemo monotonic inference |
| **P5** Audit evidence | Complete transaction log | ASP constraint violations |
| **P6** Federated evolution | Namespace-safe URIs | Domain adapters |

---

## 8. Delivery Roadmap with Gates

| Phase | Window | Deliverable | Business Benefit | Success Gate |
|-------|--------|-------------|------------------|--------------|
| **0. Domain Slice** | Week 1 | Pilot scope, URI conventions | Shared semantic contract | ≥80% pilot questions map to concepts |
| **1. Canonical Core** | Weeks 2-3 | Event log, ingest, SQL trace, performance indexes | Semantic auditability | 10 successful daily runs |
| **1b. LLM Bootstrap (parallel)** | Weeks 1-4 | Candidate binding pipeline + review UI | Solves semantic cold start | Suggestion precision/acceptance thresholds met |
| **2. API + Flow + Lens** | Weeks 4-5 | Trace/coverage APIs, topology UI, JSON-LD lens contract | Faster discovery + portability | Time reduction + successful graph usage |
| **3. Vector + MCP (analyst-facing)** | Weeks 6-7 | HNSW index, MCP tools | Reliable NL navigation | LLM grounding meets threshold |
| **4. Nemo (opt)** | Weeks 8-9 | Rule packs, closure materialization | Scaled inference | Outperforms SQL recursive |
| **5. ASP + Identity (opt)** | Weeks 10-11 | Constraint programs, role compatibility, identity workflow | Conflict + identity resolution | Resolves recurring conflict/identity class |
| **6. Federation** | Week 12+ | Cross-domain links, governance | Multi-domain navigation | End-to-end cross-query validated |

---

## 9. Operational Simplicity

### 9.1 Daily Batch (Initial)
```text
00:45  Ingest source mappings + documentation
01:00  Generate and score LLM mapping candidates
01:10  Process approved interpretation events  
01:30  Refresh materialized views + topology cache
02:00  Update vector index (if enabled)
02:20  Run Nemo inference (if enabled)
02:40  ASP perspective/identity analysis (if enabled)
03:00  Publish quality + adoption dashboard
```

### 9.2 Required Controls
1. **Idempotent runs**: `run_id` + deduplication keys
2. **Full replay**: Entire state rebuildable from event log
3. **Freshness metadata**: Every API response includes `as_of` timestamp
4. **Automated checks**: Duplicates, stale concepts, unresolved mappings
5. **Query SLOs**: P95 latency targets for concept+context+time filters
6. **Review governance**: Candidate queue SLA and explicit owner per domain

### 9.3 Monitoring Essentials
- Semantic coverage percentage
- Binding assertion rate and sources
- API latency for semantic-gap queries (`concept + context + valid_from`)
- LLM tool success/failure rates
- Candidate mapping acceptance/rejection rate
- Analyst review backlog and median time-to-approve
- Engine-specific metrics (if enabled)

---

## 10. Why This Architecture Wins

### 10.1 Risk-Managed Evolution
- **Start simple**: PostgreSQL-only proves value immediately
- **Add deliberately**: Each new component must justify itself
- **Preserve escape hatches**: Can always fall back to simpler layer

### 10.2 Enterprise Pragmatism  
- **Leverages existing skills**: SQL, Python, REST APIs
- **Minimizes new infrastructure**: PostgreSQL is already there
- **Controlled complexity**: Sidecars can be adopted incrementally
- **Complements existing metrics layers**: Wraps dbt/Cube/Looker-style contracts instead of replacing them

### 10.3 Theoretical Soundness
- **URIs implement** the interpretation function's identity requirements
- **Event log ensures** monotonicity and auditability
- **Sidecar architecture enables** specialized reasoning without coupling

### 10.4 Measurable Outcomes
By the end of Phase 2 (week 5), pilot teams will have:
1. 30-50% faster discovery of relevant data assets
2. 100% traceable interpretation history
3. Daily semantic quality metrics
4. Stable API for building semantic-aware tools

### 10.5 Critical Risks to Monitor
1. **The "Why" gap (mapping fatigue)**: If value is delayed, analysts stop curating metadata.
Mitigation: Week 1 LLM bootstrap + review-first workflow + visible "time saved" telemetry in dashboard.
2. **Semantic-gap query performance**: Multi-filter queries (`concept`, `context`, time) can degrade as graph size grows.
Mitigation: Compound indexes, materialized views, query SLO monitoring, and promotion to Nemo only when SQL plateaus.
3. **ASP adoption risk**: Logic-programming skills are specialized.
Mitigation: Keep ASP out of the critical path, assign a dedicated logic owner before Phase 5, and retain SQL fallback.

---

## 11. Decision Framework for Complexity

### When to Add Each Component:

| Component | Trigger | Validation |
|-----------|---------|------------|
| **Nemo** | Hierarchy/dependency queries bottleneck SQL | Nemo paths outperform SQL recursive CTEs |
| **ASP** | Interpretive conflicts repeatedly block decisions and dedicated owner is staffed | Resolves specific conflict class with formal reasoning |
| **Identity (B.5)** | Role/entity ambiguity repeatedly blocks integration or audit | Resolves specific role-compatibility and identity assertion class |
| **Vectors** | Natural language recall poor with exact matching | Improves candidate retrieval for LLM grounding |
| **Streaming** | Daily freshness insufficient for use cases | Clear SLA violation with daily batch |

### The Cardinal Rule:
**If PostgreSQL + SQL can solve it, keep it simple.** Add engines only when they demonstrably solve a scaling or complexity problem that the core cannot.

---

## 12. Getting Started

### Week 1 Checklist:
- [ ] Define pilot domain (e.g., "profitability analysis")
- [ ] Establish URI conventions for your organization  
- [ ] Seed 10-50 core concepts with definitions
- [ ] Define JSON-LD lens frame for `interprets(agent, asset, concept, context)`
- [ ] Identify 20-100 key assets (tables, columns, reports)
- [ ] Create PostgreSQL schema with interpretation_events
- [ ] Add compound indexes for concept/context/time query path
- [ ] Connect first LLM bootstrap source (e.g., dbt manifest or table DDL)
- [ ] Build first trace query: concept → assets

### Success Looks Like:
An analyst asking "Which assets contribute to risk-adjusted return?" gets:
1. A list of relevant tables/columns with URIs
2. Provenance showing who mapped them and when
3. Confidence indicators for each mapping
4. Clear gaps showing what's missing

---

## 13. Conclusion

TMS-engine delivers semantic navigation through a **pragmatic, phased architecture** that starts with proven technology (PostgreSQL), accelerates cold-start mapping with early LLM assistance, and adds specialized reasoning (Nemo, ASP) only when justified. The URI-based identity fabric enables federation; the event log ensures auditability; and the sidecar design keeps operational complexity bounded.

**The promise**: Analysts spend their time on analysis, not discovery.  
**The path**: Start simple, measure value, add complexity only when it pays for itself.  
**The result**: Enterprise data that's semantically navigable, auditably interpreted, and reliably grounded for both humans and AI.

*This document represents architecture v0.4. Implementation begins with Phase 1 (PostgreSQL + URIs + bootstrap track) and evolves based on measured outcomes and clear triggers.*
