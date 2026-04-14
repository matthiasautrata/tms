# Queryable Schema for TMS: TypeDB vs Datahike vs F-logic

**Status**: exploratory — personal experiment design
**Date**: 2026-03-22 (updated 2026-04-14 with §4: replikativ ecosystem assessment)
**Context**: Companion to `tms-implementation.md`. Investigates whether schema-in-the-deductive-space changes TMS's representational power, or merely its ergonomics. §4 extends the assessment to the replikativ ecosystem (Datahike + Stratum + Proximum + Yggdrasil) as a coherent TMS platform.

---

## The Question

TMS has three schema layers (physical, logical, ontological) connected by meaning edges. In the current Postgres+LinkML implementation, the layers are *described* in LinkML and *compiled* to relational DDL. Cross-layer semantics live in application logic. The question: what happens when the type system participates in inference — when you can write rules that quantify over schema structure, not just data?

Three systems occupy distinct points in this design space:

| System | Schema model | Inference | N-ary relations | Meta-level |
|---|---|---|---|---|
| TypeDB | Polymorphic type system | Recursive functions + stratified negation | Native (relations with roles) | Read-side: full (type variables in queries/functions). Write-side: no derived types |
| Datahike | EAV (schema = datoms) | Datalog | Reconstructed via entity grouping | Full (schema is data, same query language) |
| F-logic | First-class in logic | Deductive OO + rules | Objects with methods | Full (classes, methods, inheritance in logic) |

We model the same banking example in all three and observe what each makes easy, hard, or impossible.

---

## The Example Domain

### Physical layer (what exists in source systems)

A deliberately ugly 300+ column table, two transactional tables, a dimension:

```
ACCT_MASTER (
    acct_id             varchar(20) primary key,
    cust_id             varchar(20),
    acct_open_dt        date,
    acct_status_cd      char(1),
    -- lending columns (null for non-lending)
    loan_orig_amt       decimal(15,2),
    loan_bal            decimal(15,2),
    loan_rate           decimal(5,4),
    loan_term_months    int,
    loan_type_cd        char(3),       -- MTG, AUT, PER
    ltv_ratio           decimal(5,2),
    -- deposit columns (null for non-deposit)
    dep_bal             decimal(15,2),
    dep_apy             decimal(5,4),
    dep_type_cd         char(3),       -- CHK, SAV, MMA, CD
    dep_maturity_dt     date,          -- CD only
    -- card columns (null for non-card)
    card_limit          decimal(15,2),
    card_bal            decimal(15,2),
    card_apr             decimal(5,4),
    card_reward_cd      char(3),
    card_last_stmt_dt   date,
    -- cross-product (always populated)
    region_cd           char(3),
    branch_id           varchar(10),
    risk_score          int,           -- derived, formula unknown
    segment_cd          char(3),
    last_contact_dt     date
)

TXN_DAILY (
    txn_id              varchar(30) primary key,
    acct_id             varchar(20),
    txn_dt              date,
    txn_amt             decimal(15,2),
    txn_type_cd         char(3),
    channel_cd          char(3),
    merchant_cd         varchar(20)    -- null for non-card
)

CUST_DIM (
    cust_id             varchar(20) primary key,
    cust_nm             varchar(100),
    cust_since_dt       date,
    cust_type_cd        char(1),       -- I=individual, B=business
    tax_id_last4        char(4),
    addr_state          char(2),
    addr_zip            char(5)
)
```

Key observations: `ACCT_MASTER` is a union-typed flat table. Lending, deposit, and card columns are conditionally populated. `risk_score` is derived (opaque). `region_cd`, `branch_id`, `segment_cd` are cross-cutting operational dimensions.

### Logical layer (what should exist)

Decomposition by FD analysis and null co-occurrence would yield:

```
Party           { party_id, name, since, type, tax_id_last4, state, zip }
Account         { account_id, party_id, open_date, status, region, branch, segment }
LendingAccount  { account_id, orig_amount, balance, rate, term, loan_type, ltv }
DepositAccount  { account_id, balance, apy, deposit_type, maturity_date }
CardAccount     { account_id, credit_limit, balance, apr, reward_program, last_stmt }
Transaction     { txn_id, account_id, date, amount, type, channel, merchant }
```

`Party` is extracted from `CUST_DIM`. `Account` is the shared core of `ACCT_MASTER`. The three subtypes split by null pattern. `risk_score` is parked as unresolved — derived column, no logical home yet.

### Ontological layer (FIBO-aligned concepts)

```
fibo-loan:LoanAccount    skos:broader  fibo:Account
fibo-dep:DepositAccount  skos:broader  fibo:Account
fibo-card:CreditCardAgreement  skos:broader  fibo:Account
fibo:Account             skos:broader  fibo:FinancialProduct
fibo:MonetaryAmount      — type of balance, limit, amount
fibo:InterestRate        — type of rate, apy, apr
```

### Cross-layer links (the TMS-specific part)

```
Physical                     Logical              Ontological
─────────────────────────────────────────────────────────────
ACCT_MASTER.loan_bal    →  LendingAccount.balance  →  fibo:MonetaryAmount
ACCT_MASTER.dep_bal     →  DepositAccount.balance  →  fibo:MonetaryAmount
ACCT_MASTER.card_bal    →  CardAccount.balance      →  fibo:MonetaryAmount
ACCT_MASTER.loan_rate   →  LendingAccount.rate      →  fibo:InterestRate
ACCT_MASTER.card_apr    →  CardAccount.apr           →  fibo:InterestRate
ACCT_MASTER.risk_score  →  ???                       →  ???               (unresolved)
```

---

## 1. TypeDB

### Schema definition

```typeql
define

# --- Ontological layer ---
concept-node sub entity,
    owns uri @key,
    owns label,
    owns layer;            # "ontological", "logical", "physical"

broader sub relation,
    relates parent,
    relates child;
concept-node plays broader:parent, broader:child;

# --- Logical layer ---
party sub entity,
    owns party-id @key,
    owns name,
    owns party-type;

account sub entity,
    abstract,
    owns account-id @key,
    owns open-date,
    owns status,
    owns region,
    owns branch;

lending-account sub account,
    owns balance,
    owns rate,
    owns term,
    owns loan-type,
    owns ltv;

deposit-account sub account,
    owns balance,
    owns apy,
    owns deposit-type,
    owns maturity-date;

card-account sub account,
    owns credit-limit,
    owns balance,
    owns apr,
    owns reward-program;

ownership sub relation,
    relates owner,
    relates owned;
party plays ownership:owner;
account plays ownership:owned;

# --- Physical layer ---
physical-column sub entity,
    owns column-uri @key,
    owns table-name,
    owns column-name,
    owns data-type;

# --- Cross-layer: the interesting part ---
column-mapping sub relation,
    relates source,
    relates target,
    relates semantic-type,
    owns confidence,
    owns mapping-expression;  # the executable part
physical-column plays column-mapping:source;
account plays column-mapping:target;      # polymorphic — any account subtype
concept-node plays column-mapping:semantic-type;

# --- TMS core: interpretation binding ---
interprets sub relation,
    relates agent,
    relates asset,
    relates concept,
    relates context,
    owns confidence,
    owns valid-from,
    owns provenance;
party plays interprets:agent;             # repurposing party as agent
physical-column plays interprets:asset;
concept-node plays interprets:concept;
concept-node plays interprets:context;    # context is also a concept node
```

### Data insertion (fragment)

```typeql
insert
    $fibo-monetary isa concept-node,
        has uri "fibo:MonetaryAmount", has label "Monetary Amount", has layer "ontological";
    $fibo-rate isa concept-node,
        has uri "fibo:InterestRate", has label "Interest Rate", has layer "ontological";

    $col-loan-bal isa physical-column,
        has column-uri "acct_master.loan_bal",
        has table-name "ACCT_MASTER", has column-name "loan_bal", has data-type "decimal";

    $lending isa lending-account,
        has account-id "ACCT-001", has balance 145000.00, has rate 0.0425, has term 360;

    (source: $col-loan-bal, target: $lending, semantic-type: $fibo-monetary)
        isa column-mapping, has confidence 0.95,
        has mapping-expression "SELECT loan_bal FROM acct_master WHERE acct_id = $account_id";
```

### TypeDB functions (3.x) — executable mappings

```typeql
# A function that resolves which logical entity a physical column maps to
fun resolve_mapping($col: physical-column) -> { account }:
    match
        (source: $col, target: $acct, semantic-type: $type) isa column-mapping;
    return { $acct };

# Meta-query: find all mappings where target is a lending-account
match
    (source: $col, target: $acct, semantic-type: $type) isa column-mapping;
    $acct isa lending-account;
    $type has uri $concept-uri;
# returns: every physical column mapped to lending, with its ontological type
```

### What TypeDB makes natural

**N-ary `interprets` binding.** Four named roles, type-checked. The binding is atomic — one relation, not a reified blank node. Queries pattern-match on role structure directly.

**Polymorphic subtyping.** `account` is abstract; queries over `account` match all three subtypes without union or case logic. The logical layer's inheritance hierarchy is in the schema, enforced at write time.

**Cross-layer relations with typed role players.** `column-mapping` constrains which entity types can play `source` vs `target` vs `semantic-type`. A physical column cannot accidentally appear as a semantic type. The schema prevents category errors that Postgres allows silently.

**Recursive functions as first-class query abstractions.** `resolve_mapping` encapsulates a traversal pattern. Functions can be recursive, mutually recursive, and negated — they generalize Datalog-style logic programs within TypeDB's typed framework. This makes TypeDB 3.x substantially more expressive for traversal and inference than the earlier rule-only system.

### What TypeDB makes hard or impossible

**Schema is queryable from within the logic (read-side).** TypeQL has first-class type variables: `$entity isa $type; $type sub account;` binds the type of an entity and traverses the hierarchy in the same query. `$t sub relation; $t owns confidence;` discovers schema structure. `$x has $attr;` variablizes attributes. This means F-logic's R6 — cross-layer type propagation via class hierarchy — is directly expressible in TypeDB. The type system *does* participate in queries and functions.

**Schema is not derivable (write-side).** The remaining gap: TypeDB functions cannot *produce* new type memberships or schema facts. F-logic's `?X : tms_managed :- ?X[layer -> ?_L]` derives class membership from data; TypeDB cannot — types are assigned at insert time. You can read the full type hierarchy from within inference, but you cannot extend it by inference. For TMS, this means "find all entities whose type is a subclass of account" is native, but "infer that this entity belongs to a new derived category" requires application code.

**Recursive functions.** TypeDB 3.x supports recursive (and mutually recursive) functions natively. Transitive `broader` can be expressed directly:

```typeql
fun broader_transitive($x: concept-node) -> { concept-node }:
    match
        { ($child: $x, $parent: $y) isa broader; }
        or
        { let $z in broader_transitive($x);
          ($child: $z, $parent: $y) isa broader; };
    return { $y };
```

This handles CQ-05-style recursive traversal within the query language — no application-level iteration needed. Functions also support stratified negation, which covers some non-monotonic patterns.

**Limited non-monotonic reasoning.** Stratified negation in functions handles simple closed-world patterns (e.g., "columns with no mapping"). However, full perspective override logic — where one binding *defeats* another based on priority or inheritance hierarchy (CQ-08) — likely still requires external reasoning. TypeDB has no default logic or explicit priority mechanism between functions.

**Operational weight.** Server process, Java runtime, proprietary query language. Fine for an experiment; costly for a component in a polyglot architecture.

---

## 2. Datahike

### Schema definition (schema-as-data)

```clojure
;; Schema is just datoms — same store, same query language
(def schema
  [;; --- Meta: layer tracking ---
   {:db/ident       :layer/type
    :db/valueType   :db.type/keyword
    :db/cardinality :db.cardinality/one
    :db/doc         "Schema layer: :physical, :logical, :ontological"}

   ;; --- Ontological layer ---
   {:db/ident       :concept/uri
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one
    :db/unique      :db.unique/identity}
   {:db/ident       :concept/label
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one}
   {:db/ident       :concept/broader
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/many}

   ;; --- Physical layer ---
   {:db/ident       :column/uri
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one
    :db/unique      :db.unique/identity}
   {:db/ident       :column/table
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one}
   {:db/ident       :column/name
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one}
   {:db/ident       :column/data-type
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one}

   ;; --- Logical layer ---
   {:db/ident       :account/id
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one
    :db/unique      :db.unique/identity}
   {:db/ident       :account/type
    :db/valueType   :db.type/keyword
    :db/cardinality :db.cardinality/one
    :db/doc         ":lending, :deposit, :card"}
   {:db/ident       :account/balance
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}
   {:db/ident       :lending/rate
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}
   {:db/ident       :lending/term
    :db/valueType   :db.type/long
    :db/cardinality :db.cardinality/one}
   {:db/ident       :deposit/apy
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}
   {:db/ident       :card/apr
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}
   {:db/ident       :card/limit
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}

   ;; --- Cross-layer: column mapping ---
   {:db/ident       :mapping/source
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one
    :db/doc         "Ref to physical column entity"}
   {:db/ident       :mapping/target
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one
    :db/doc         "Ref to logical entity"}
   {:db/ident       :mapping/semantic-type
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one
    :db/doc         "Ref to ontological concept"}
   {:db/ident       :mapping/confidence
    :db/valueType   :db.type/double
    :db/cardinality :db.cardinality/one}
   {:db/ident       :mapping/expression
    :db/valueType   :db.type/string
    :db/cardinality :db.cardinality/one}

   ;; --- TMS core: interpretation binding (as entity with 4 refs) ---
   {:db/ident       :binding/agent
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one}
   {:db/ident       :binding/asset
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one}
   {:db/ident       :binding/concept
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one}
   {:db/ident       :binding/context
    :db/valueType   :db.type/ref
    :db/cardinality :db.cardinality/one}
   {:db/ident       :binding/confidence
    :db/valueType   :db.type/keyword
    :db/cardinality :db.cardinality/one}])
```

### Data insertion

```clojure
(d/transact conn
  [;; Ontological concepts
   {:concept/uri "fibo:MonetaryAmount" :concept/label "Monetary Amount"
    :layer/type :ontological}
   {:concept/uri "fibo:InterestRate" :concept/label "Interest Rate"
    :layer/type :ontological}
   {:concept/uri "fibo:Account" :concept/label "Account"
    :layer/type :ontological}

   ;; Physical column
   {:column/uri "acct_master.loan_bal" :column/table "ACCT_MASTER"
    :column/name "loan_bal" :column/data-type "decimal"
    :layer/type :physical}

   ;; Logical entity
   {:account/id "ACCT-001" :account/type :lending
    :account/balance 145000.0 :lending/rate 0.0425 :lending/term 360
    :layer/type :logical}

   ;; Cross-layer mapping (entity with refs)
   {:mapping/source  [:column/uri "acct_master.loan_bal"]
    :mapping/target  [:account/id "ACCT-001"]
    :mapping/semantic-type [:concept/uri "fibo:MonetaryAmount"]
    :mapping/confidence 0.95
    :mapping/expression "SELECT loan_bal FROM acct_master WHERE acct_id = ?"}])
```

### The meta-level query — this is the key differentiator

```clojure
;; Q1: "Which attributes in my schema have value-type double?"
;; This queries SCHEMA, not data — same language.
(d/q '[:find ?attr ?doc
        :where
        [?a :db/ident ?attr]
        [?a :db/valueType :db.type/double]
        [(get-else $ ?a :db/doc "") ?doc]]
     @conn)
;; => #{[:account/balance ""] [:lending/rate ""] [:card/apr ""] ...}

;; Q2: "Which schema attributes are refs (i.e., relationships)?"
(d/q '[:find ?attr ?doc
        :where
        [?a :db/ident ?attr]
        [?a :db/valueType :db.type/ref]
        [(get-else $ ?a :db/doc "") ?doc]]
     @conn)
;; => #{[:mapping/source "Ref to physical column entity"]
;;       [:mapping/target "Ref to logical entity"]
;;       [:concept/broader ""] ...}

;; Q3: "Find all entities in the physical layer that participate in
;;       a mapping to a logical entity in the lending domain."
;; This crosses all three layers in one query.
(d/q '[:find ?col-name ?table ?logical-id ?concept-label
        :where
        ;; physical
        [?col :column/name ?col-name]
        [?col :column/table ?table]
        [?col :layer/type :physical]
        ;; mapping
        [?m :mapping/source ?col]
        [?m :mapping/target ?logical]
        [?m :mapping/semantic-type ?concept]
        ;; logical
        [?logical :account/type :lending]
        [?logical :account/id ?logical-id]
        ;; ontological
        [?concept :concept/label ?concept-label]]
     @conn)

;; Q4: Meta-rule — "for every ref-typed attribute whose doc mentions
;;     'physical', find what it points to."
;; This is schema introspection driving data traversal.
(d/q '[:find ?attr ?target-layer
        :where
        [?a :db/ident ?attr]
        [?a :db/valueType :db.type/ref]
        [?a :db/doc ?doc]
        [(.contains ?doc "physical")]
        ;; now use this attribute dynamically — NOT possible in standard Datalog.
        ;; Datahike doesn't support this either. See commentary below.
        ]
     @conn)
```

### What Datahike makes natural

**Schema and data in the same query language.** Q1 and Q2 above are impossible in Postgres without `information_schema` queries in a different dialect. In Datahike, they're just Datalog. You can join schema facts with data facts in the same query (Q3).

**Temporal immutability built in.** Every datom has a transaction ID. Historical queries (`(d/as-of db tx)`) come free. Interpretation bindings are temporal by construction — no explicit `valid_from`/`valid_to` columns needed.

**Open schema.** Adding `:binding/contested-by` doesn't require DDL migration. Assert new schema datoms, transact new data. The conceptual act and the implementation act are one step — this is the latency-of-thought reduction.

**Recursive rules (Datalog).** Transitive `broader` is a one-liner:

```clojure
;; Rule: transitive broader
[[(broader-transitive ?x ?y)
  [?x :concept/broader ?y]]
 [(broader-transitive ?x ?y)
  [?x :concept/broader ?z]
  (broader-transitive ?z ?y)]]
```

### What Datahike makes hard or impossible

**Q4's dynamic attribute binding.** The one thing you *cannot* do: discover an attribute name from schema facts and then use it as a query variable in the same query. Datahike's Datalog (like Datomic's) requires attribute names to be compile-time constants. This is the HiLog gap — predicates are not first-class terms. You can *discover* attributes in one query and *use* them in a second, but the composition is in application code, not in the logic.

**No subtype polymorphism.** Unlike TypeDB, there's no `lending-account sub account`. The `:account/type :lending` is a keyword tag. Querying "all accounts" is easy; enforcing that lending accounts must have `:lending/rate` is a validation concern pushed to application code or spec.

**N-ary relations are entity-encoded.** The `interprets` binding is an entity with four `:binding/*` ref attributes. Logically equivalent to TypeDB's relation, but without role-typing enforcement. Nothing stops you from asserting `:binding/agent` pointing to a physical column. The structural guarantee is absent.

**JVM dependency.** The elephant. Datahike runs on the JVM. For a personal experiment this is fine; for TMS's polyglot architecture, it raises deployment questions.

---

## 3. F-logic (Flora-2)

### Schema and data (unified — this is the point)

```flora2
// --- Layer tagging (meta-class) ---
physical::layer.
logical::layer.
ontological::layer.

// --- Ontological layer ---
'fibo:MonetaryAmount' : concept[label -> 'Monetary Amount', layer -> ontological].
'fibo:InterestRate'   : concept[label -> 'Interest Rate',   layer -> ontological].
'fibo:Account'        : concept[label -> 'Account',         layer -> ontological].
'fibo:LoanAccount'    : concept[label -> 'Loan Account',    layer -> ontological,
                                broader -> 'fibo:Account'].

// --- Physical layer ---
'acct_master.loan_bal' : physical_column[
    table -> 'ACCT_MASTER', column -> 'loan_bal',
    data_type -> decimal, layer -> physical
].
'acct_master.dep_bal' : physical_column[
    table -> 'ACCT_MASTER', column -> 'dep_bal',
    data_type -> decimal, layer -> physical
].
'acct_master.risk_score' : physical_column[
    table -> 'ACCT_MASTER', column -> 'risk_score',
    data_type -> integer, layer -> physical,
    derived -> true   // flag: no known logical home
].

// --- Logical layer ---
account :: logical_entity.
lending_account :: account.    // subclass — inheritable
deposit_account :: account.
card_account :: account.

// Instance
'ACCT-001' : lending_account[
    balance -> 145000.00, rate -> 0.0425, term -> 360,
    layer -> logical
].

// --- Cross-layer mappings (as first-class objects) ---
'm1' : column_mapping[
    source -> 'acct_master.loan_bal',
    target -> 'ACCT-001',
    semantic_type -> 'fibo:MonetaryAmount',
    confidence -> 0.95,
    expression -> 'SELECT loan_bal FROM acct_master WHERE acct_id = ?'
].

// --- TMS core: interpretation binding ---
'b1' : interpretation[
    agent -> 'risk_analytics',
    asset -> 'acct_master.loan_bal',
    concept -> 'fibo:MonetaryAmount',
    context -> 'month_end_risk_review',
    confidence -> asserted
].

// --- Agents ---
'risk_analytics' : agent[label -> 'Risk Analytics', layer -> logical].
'marketing'      : agent[label -> 'Marketing Analytics', layer -> logical].
```

### Rules — schema participates in inference

```flora2
// R1: Transitive broader (trivial in F-logic)
?X[broader_transitive -> ?Y] :- ?X[broader -> ?Y].
?X[broader_transitive -> ?Y] :- ?X[broader -> ?Z], ?Z[broader_transitive -> ?Y].

// R2: META-RULE — "any entity with a 'layer' attribute is a TMS managed object"
// This quantifies over the schema itself.
?X : tms_managed :- ?X[layer -> ?_L].

// R3: META-RULE — "find all attributes of a class"
// ?C is a class, ?A is an attribute name used by any instance of ?C
?C[has_attribute -> ?A] :- ?X : ?C, ?X[?A -> ?_V].

// R4: Coverage rule — a concept is "covered" if at least one
// interpretation binding with confidence=asserted exists for it
?Concept[covered -> true] :-
    ?_B : interpretation[concept -> ?Concept, confidence -> asserted].

// R5: Unresolved physical column — no mapping target
?Col[unresolved -> true] :-
    ?Col : physical_column,
    \naf ?_M : column_mapping[source -> ?Col].

// R6: THE KEY RULE — cross-layer type propagation
// "If a physical column maps to a logical entity of class C,
//  and C is a subclass of account, then the column is account-relevant."
?Col[account_relevant -> true] :-
    ?_M : column_mapping[source -> ?Col, target -> ?Entity],
    ?Entity : ?Class,
    ?Class :: account.   // :: means subclass-of — meta-level!

// R7: Perspective disagreement detection
// Two bindings for the same asset+concept but different agents = disagreement
disagrees(?A1, ?A2, ?Asset, ?Concept) :-
    ?_B1 : interpretation[agent -> ?A1, asset -> ?Asset, concept -> ?Concept],
    ?_B2 : interpretation[agent -> ?A2, asset -> ?Asset, concept -> ?Concept],
    ?A1 \= ?A2.
```

### Queries

```flora2
// "Which physical columns are unresolved?"
?Col[unresolved -> true, table -> ?T, column -> ?C] ?

// "What attributes does the lending_account class have?"
// This is a meta-query — it inspects the schema by looking at instances.
lending_account[has_attribute -> ?A] ?

// "Which classes are subclasses of account?"
?C :: account ?
// => lending_account, deposit_account, card_account

// "For every class that is a subclass of account,
//  which of its instances have mappings from the physical layer?"
?Entity : ?Class, ?Class :: account,
?_M : column_mapping[target -> ?Entity, source -> ?Col],
?Col : physical_column ?

// "Where do Risk and Marketing disagree?"
disagrees('risk_analytics', 'marketing', ?Asset, ?Concept) ?
```

### What F-logic makes natural

**Schema is fully in the deductive space.** R3 discovers attributes by inspecting instances — the class doesn't declare them; the logic infers them. R6 uses `::` (subclass) *inside a rule body* — the type hierarchy participates in inference, not just in validation. This is the property Datahike lacks and TypeDB only partially provides.

**N-ary relations via objects.** Interpretation bindings are objects with named attributes — structurally identical to TypeDB relations but without a separate type/data split. The binding is a term in the logic, not a row in a table.

**Non-monotonic reasoning via `\naf`.** R5 uses negation-as-failure: a column is unresolved if no mapping exists. This is exactly the closed-world assumption TMS needs and OWL refuses to provide. Perspective overrides can be modeled as default rules with explicit exceptions.

**Meta-rules compose.** R6 chains a data-level fact (mapping exists), an instance-level fact (entity has class), and a schema-level fact (class hierarchy) in one rule. Three levels of the stack in three lines.

### What F-logic makes hard or impossible

**No shipping implementation.** Flora-2 is academic software on XSB Prolog. It works; it is not maintained at production quality. No one runs Flora-2 at scale. The ideas are sound; the runtime is a research prototype.

**No native persistence or temporal model.** F-logic has no built-in transaction log, no `as_of`, no immutability. You'd need to bolt on a storage layer — at which point you're building custom infrastructure around academic software.

**Performance is unknown.** Flora-2 hasn't been benchmarked on anything resembling enterprise-scale data. For 20 concepts and 300 columns, it's fine. For 10,000 concepts, probably fine. For a million facts — unclear.

**Ecosystem of one.** No community to speak of, no integrations, no libraries. Every tool you need, you build.

---

## 4. The Replikativ Ecosystem as a Coherent TMS Platform

### The question this section answers

The preceding sections treat Datahike, TypeDB, and F-logic as independent systems. Datahike, however, is not a standalone database — it is one component of the **replikativ ecosystem**, a set of JVM libraries sharing copy-on-write semantics and a common branching protocol (Yggdrasil). The other components are directly relevant to TMS:

| Component | Role | TMS relevance |
|---|---|---|
| Datahike | Immutable Datalog database | Semantic layer: concepts, bindings, meaning graph, taxonomy |
| Stratum | Columnar SQL engine with PostgreSQL wire protocol | Tabular computation layer, SQL access to ecosystem data |
| Proximum | HNSW vector search with versioning | Discovery/similarity layer, ANN candidate generation |
| Scriptum | Full-text search | Text-based discovery, glossary, documentation search |
| Yggdrasil | Branching protocol for coordinated snapshots | Coordinated versioning across all layers |
| konserve | Pluggable key-value store (File, LMDB, S3, JDBC, Redis, IndexedDB) | Storage backend abstraction |

The question: can TMS be built within this ecosystem, and does Datalog solve the problems that the current Postgres+LinkML implementation handles awkwardly?

### Datahike's JDBC backend — what it actually means

Datahike stores its datom log via konserve, which offers a JDBC storage backend. This is frequently misread as "Datahike can query SQL databases." It cannot. What JDBC gives you is **storage**: konserve serializes Datahike's internal index structures into a JDBC-compatible store. The data is there, but it is in Datahike's binary format — you cannot issue SQL against it. Query remains Datalog, always.

This is not a limitation for TMS. It is the right separation: Datahike manages the *semantic* layer (what things mean), and SQL manages the *physical* data layer (what the numbers are). These are different data with different access patterns. The semantic layer needs graph traversal and recursive inference; the physical layer needs aggregate queries and joins over large datasets. Datahike is designed for the former; Snowflake and Databricks are designed for the latter.

### Stratum — the SQL bridge

Stratum is the ecosystem's answer to SQL access. It is a columnar analytical engine that speaks the PostgreSQL wire protocol — any SQL client, BI tool, or ORM can connect directly. It is not a general-purpose database; it is optimized for analytical workloads on columnar data with SIMD acceleration and copy-on-write tables. Benchmarks show it competitive with DuckDB on analytical workloads.

For TMS, Stratum fills a specific role: it provides SQL access to *ecosystem-internal* tabular data. If TMS materializes intermediate results — cached query plans, derived tables, coverage analysis outputs, AAG snapshots — Stratum makes these queryable via SQL without leaving the ecosystem. This is an optimization, not a requirement: the same data could be materialized in Snowflake or Databricks if operational preference dictates.

### Proximum — beyond the prototype assessment

The implementation document (`tms-implementation.md §1`) assessed Proximum (v0.1.5) as "black-box top-k search — no graph topology access." This remains accurate: the API returns ranked ID/distance pairs, and HNSW layer topology is an indexing artifact, not a semantic structure (as `tms-discovery.md §3` argues). But Proximum has since matured in ways that matter:

- **Versioned snapshots** with git-like branching via the same copy-on-write mechanism as Datahike. A vector index state is reproducible and branchable — experiment with different embedding strategies, merge or discard.
- **Chunked edge storage** with structural sharing. Branching is O(1), not O(n) — a versioned index does not copy the full graph.
- **Java and Clojure API** with collection protocols. Integration into JVM applications is idiomatic.
- **Spring AI and LangChain4j integrations.** Standard AI/ML frameworks connect natively.

Critically, the implementation document's frame-and-body design — where ANN results are *materialized* into explicit meaning edges in the Datahike graph — is not weakened by Proximum being opaque. The materialization step is what provides semantics, auditability, and queryability. Proximum generates candidates; Datahike stores the results as first-class data. The two compose cleanly because neither tries to be the other.

### Yggdrasil — coordinated versioning

Yggdrasil is the branching protocol that ties the ecosystem together. It provides coordinated snapshots across Datahike, Stratum, Proximum, and Scriptum. In TMS terms: you can snapshot the entire semantic state — concept hierarchy, interpretation bindings, vector indices, full-text indices — as a single coherent version. Branch, modify, revert.

This directly serves TMS's temporal requirements. Interpretation bindings are temporal by nature ("valid as of Q3 2025 under Basel III"). In Datahike alone, transaction-scoped `as-of` queries serve this. Yggdrasil extends it to the full stack: a named version pins the state of *all* layers — semantic, vector, and text — to a single point in time.

### Does Datalog solve TMS's harder problems?

**The problems Datalog addresses well:**

1. **Recursive graph traversal.** Transitive `broader`, coverage graph analysis, meaning graph propagation — all are natural Datalog rules. Compare to the Postgres implementation, where these require recursive CTEs or application-level iteration.

2. **Schema-as-data.** The `:db/ident` system means schema facts and data facts coexist in the same store and query language. Q1–Q3 in §2 demonstrate this. The implementation document's "unibody" concept — frame and body edges as rows in the same table, distinguished by provenance — maps directly to datoms with different `:edge/provenance` values.

3. **Temporal queries.** Every datom has a transaction ID. `as-of` and `since` queries are built-in. Interpretation bindings carry temporal provenance without explicit timestamp columns.

4. **Open schema.** Adding a new relationship type (`:binding/contested-by`, `:concept/regulatory-source`) is a single transaction — assert schema datoms, transact data. No DDL migration, no ORM regeneration, no LinkML recompilation. The latency between "I need a new concept" and "the system accepts it" collapses to one transaction.

5. **Frame-and-body unibody.** Authored edges (frame) and derived edges (body) are the same data structure — datoms with provenance metadata. A single recursive query traverses both without switching storage engines or query languages. The implementation document describes this as an architectural principle; Datahike provides it natively.

**The problems Datalog does *not* solve — and the ecosystem doesn't address either:**

1. **HiLog-style predicate variables.** Cannot discover an attribute name from schema facts and use it dynamically in the same query. This remains application-code composition (two queries, joined in Clojure/Java). For TMS, this surfaces when writing generic coverage rules that need to "find all ref-typed attributes pointing to physical-layer entities." Workable but not elegant.

2. **Subtype polymorphism.** No native type hierarchy. `:account/type :lending` is a keyword tag, not a subtype relationship. Enforcing structural constraints ("lending accounts must have a rate") requires application validation. Minor ergonomic gap, not structural — the taxonomy in the concept layer provides the type hierarchy; Datahike stores it as data.

3. **Non-monotonic reasoning.** No negation-as-failure in Datahike's Datalog. Perspective override logic — where one binding defeats another based on authority hierarchy — requires external computation. The AAG pipeline's rule evaluation layer (`tms-design.md §5`) handles this explicitly in application code.

4. **SQL federation.** Datahike does not query Snowflake or Databricks. The physical data layer remains an external concern, accessed via JDBC/ODBC with generated SQL. This is the correct separation — Datalog is the wrong tool for scanning a billion-row fact table — but it means TMS always has a polyglot query surface: Datalog for the semantic layer, SQL for the physical layer.

### The SQL backend question

The user's environment runs Snowflake and Databricks. Can TMS use Datahike without closing off SQL access?

Yes. The architecture separates cleanly:

```
┌─────────────────────────────────────────────┐
│              TMS Pipeline                    │
│                                              │
│  ┌──────────────┐     ┌──────────────────┐  │
│  │  Semantic     │     │  Physical Data   │  │
│  │  Layer        │     │  Layer            │  │
│  │  (Datahike)   │     │  (Snowflake /     │  │
│  │               │     │   Databricks)     │  │
│  │  - Concepts   │     │                   │  │
│  │  - Bindings   │     │  - Business       │  │
│  │  - Taxonomy   │     │    data           │  │
│  │  - Meaning    │     │  - Aggregates     │  │
│  │    graph      │     │  - Joins          │  │
│  │  - Coverage   │     │                   │  │
│  └──────┬───────┘     └────────┬──────────┘  │
│         │                      │             │
│         └──────────┬───────────┘             │
│                    │                         │
│            ┌───────▼───────┐                 │
│            │   SQL Gen     │                 │
│            │   (confirmed  │                 │
│            │    bindings → │                 │
│            │    Snowflake  │                 │
│            │    SQL)       │                 │
│            └───────────────┘                 │
└─────────────────────────────────────────────┘
```

Confirmed bindings — the output of the interpretation side — reference physical assets by URI. These URIs resolve to Snowflake tables and Databricks schemas. The SQL generation step (`tms-discovery.md §7`) translates the covering graph into SQL targeted at the appropriate physical backend. Datahike stores the *metadata*; Snowflake/Databricks store the *data*. Neither replaces the other.

### Updated verdict

The replikativ ecosystem shifts the Datahike assessment. §2 concluded "80% of what TMS needs in one package, with a JVM question." The ecosystem fills several of the remaining 20% — vector search (Proximum), SQL access (Stratum), full-text search (Scriptum), coordinated versioning (Yggdrasil) — while confirming the structural gaps (HiLog, subtype polymorphism, non-monotonic reasoning) as application-layer concerns rather than blocking issues.

**What the ecosystem provides:** A coherent stack where semantic storage, vector search, full-text search, tabular SQL, and coordinated versioning share copy-on-write semantics and a common branching model. Datalog handles the recursive graph traversal that is TMS's central query pattern. The frame-and-body unibody — authored and derived edges as datoms with provenance — is a native feature, not a design aspiration.

**What the ecosystem does not change:** Snowflake and Databricks remain the physical data backends. SQL generation targets them, not Datahike. The JVM dependency remains the practical deployment consideration. Proximum as opaque candidate generation — producing top-k results that must be materialized into meaning edges — is confirmed by the mature API, not contradicted by it.

**The honest trade-off:** Building TMS on Datahike trades the operational familiarity of Postgres for Datalog's expressiveness on graph traversal and schema-as-data. The ecosystem mitigates the trade-off by providing SQL access (Stratum), vector search (Proximum), and versioning (Yggdrasil) as native companions. The risk is ecosystem maturity — all components are beta or early release. The reward is an architecture where the semantic layer's query language matches its structure: recursive, graph-native, schema-aware.

---

## Comparative Analysis

### The meta-level test

The sharpest differentiator is this query: **"For every relation type in my schema that has a confidence attribute, find all instances where confidence < 0.5."**

| System | Can express this? | How? |
|---|---|---|
| Postgres | No | Would need to query `information_schema` + dynamic SQL generation |
| TypeDB | Yes | `match $t sub relation; $t owns confidence; $x isa $t, has confidence < 0.5;` — type variables join schema and data in one query |
| Datahike | Almost | Can query `:db/ident` for attributes, find which entities have them; but cannot use discovered attribute as a variable in the same query |
| F-logic | Yes | `?X[?Attr -> ?V], ?V < 0.5, ?Attr :: confidence_bearing` (if the attribute taxonomy is declared) — or simply: `?X[confidence -> ?V], ?V < 0.5` with class-polymorphic dispatch |

### The executable mapping test

**"Given a physical column and its mapping, produce the logical value."**

| System | Can express this? | How? |
|---|---|---|
| Postgres | Yes | Stored procedures, dynamic SQL — but outside the data model |
| TypeDB | Partially | Functions can encapsulate read-only query patterns; cannot execute SQL or transformations |
| Datahike | No | Transaction functions can transform on write; no query-time computation from stored expressions |
| F-logic | In principle | Methods on objects can be defined with bodies — `?M[execute -> ?V] :- ?M[expression -> ?E], eval(?E, ?V)` — but `eval` is not safe and Flora-2 doesn't provide it |

Honest conclusion: **none of these systems solve executable mappings within the query language.** The mapping expression (`SELECT loan_bal FROM ...`) is fundamentally a cross-system call. It requires a host language orchestration layer regardless of how the metadata is stored. The OVM concept is the right response to this — the mapping is an IR instruction, not a query.

### The N-ary binding test

**Represent `interprets(agent, asset, concept, context)` as an atomic, queryable fact.**

| System | Representation | Atomic? | Type-safe? |
|---|---|---|---|
| Postgres | Row with 4 URI columns | Yes | No (URIs are strings) |
| TypeDB | Relation with 4 named roles | Yes | Yes (role player types enforced) |
| Datahike | Entity with 4 ref attributes | Yes (entity-grouped) | No (any ref can point anywhere) |
| F-logic | Object with 4 named attributes | Yes | Partially (class membership checked at query time, not write time) |

### The recursive traversal test (CQ-05)

**Transitive closure over `broader`, crossing layers.**

| System | Mechanism | Ergonomic? |
|---|---|---|
| Postgres | Recursive CTE | Works but verbose; cross-layer joins are manual |
| TypeDB | Recursive functions (3.x) | Natural; typed and readable |
| Datahike | Datalog rules | Natural; one rule, fully recursive |
| F-logic | Deductive rules with `::` | Natural; can recurse over class hierarchy too |

---

## Verdict: What Each Teaches

### TypeDB

The type system is the best representation of TMS's *intended* structure — named roles, polymorphic subtypes, explicit constraints. It *reads* like the conceptual model. TypeDB 3.x brings substantial inferential power: recursive functions with stratified negation, and — critically — first-class type variables that make the schema queryable from within queries and functions. You can bind an entity's type, traverse the subtype hierarchy, discover what attributes a type owns, and join all of this with data-level patterns in a single query. This is not "meta-level access via API" — it is schema participating in the logic.

The remaining gap from F-logic is on the write side: TypeDB cannot *derive* new type memberships or schema facts via inference. F-logic can conclude `?X : tms_managed` from a rule; TypeDB requires type assignment at insert time. For TMS, most of the interesting meta-level questions ("which layers exist?", "which mappings cross which boundaries?", "where are the unresolved gaps?") are read-side queries over schema structure — and TypeDB handles these natively. The write-side gap matters only for derived categorization (e.g., automatically classifying an entity into a new type based on its properties).

**What it teaches OVM**: the role-typed n-ary relation is the right surface syntax for interpretation bindings. OVM's IR should preserve named roles, not flatten to positional tuples. TypeDB's type variables demonstrate that read-side meta-level access is practical and performant — the IR should support this. The write-side gap (derived type membership) is the specific capability that requires either F-logic-style deductive objects or an application-layer workaround.

### Datahike

The closest thing to a practical system where schema is data. Datalog + EAV + temporal immutability is 80% of what TMS needs in one package. The 20% gap — no HiLog-style predicate variables, no subtype polymorphism, no non-monotonic reasoning — is real but bounded. §4 extends this assessment by examining Datahike within its replikativ ecosystem: Stratum provides SQL access, Proximum provides versioned vector search, Yggdrasil provides coordinated versioning across all layers, and konserve provides pluggable storage including JDBC. The JVM question remains the practical deployment consideration, not the model.

**What it teaches OVM**: EAV-as-datoms is a viable IR for the "everything is a fact" requirement. The schema/data unification pattern is simpler than F-logic's full OO and more powerful than TypeDB's closed types. If OVM's EDN hypothesis holds, the IR looks a lot like datoms. The ecosystem dimension adds a further lesson: the frame-and-body unibody — authored and derived edges as the same data structure with provenance metadata — is a native Datahike property, not an application-layer design. OVM's IR should preserve this: edge provenance as a first-class attribute, not an external annotation.

### F-logic

The theory you want. Full meta-level access, deductive objects, negation-as-failure, class hierarchies in rule bodies. Every rule in the example above (R2–R7) expresses something that requires multiple systems or application code in the other approaches. The cost: no shipping runtime, no ecosystem, no persistence.

**What it teaches OVM**: the *expressiveness target*. If OVM can compile down to something that gives you R6-style rules — where schema structure participates in inference alongside data — then the IR is doing its job. The specific syntax doesn't matter; the semantic property does: **can a rule body reference the type of a variable?**

### The synthesis

None of the three is the answer. But together they triangulate the requirements:

1. **From TypeDB**: named roles, polymorphic subtyping, and recursive typed functions in the data model.
2. **From Datahike**: schema-as-data in the same query language; temporal immutability.
3. **From F-logic**: meta-level rules that reason over types alongside data; full non-monotonic reasoning.

The system that combines all three doesn't exist. That's what OVM is for: define the IR that preserves these properties, then compile to whatever backend gives you the ones you need for a specific query. Nemo for recursive Datalog. Clingo for non-monotonic perspective reasoning. Postgres for temporal storage. The IR is the unifying layer; no single engine spans the full space.

§4 adds a fourth perspective: rather than combining properties via an IR, a *coherent ecosystem* can cover most of the space without an abstraction layer. Datahike for Datalog and schema-as-data; Proximum for vector search; Stratum for SQL access; Yggdrasil for versioning. The ecosystem approach trades the elegance of a unified IR for operational simplicity — one JVM runtime, one storage protocol, one branching model. The cost is that the HiLog and non-monotonic gaps remain application-layer concerns regardless. The ecosystem does not eliminate the need for OVM; it changes the *default* backend from Postgres to Datahike, which is a better fit for TMS's central query patterns (recursive graph traversal, schema introspection, temporal binding queries) even if it doesn't span the full expressiveness target.

---

## Experiment Suggestion

The corrected assessment puts **TypeDB** and **Datahike** closer than originally thought. TypeDB's type variables give it read-side meta-level access that was previously attributed only to Datahike and F-logic. The choice depends on what you want to learn:

**TypeDB if the question is**: does a typed, polymorphic data model with native n-ary relations and read-side schema introspection change how TMS's three layers compose? The experiment:

1. Define the three layers with TypeDB's subtype hierarchy (the schema above).
2. Write `broader_transitive` as a recursive function.
3. Write the cross-layer meta-query: `$entity isa $type; $type sub account;` joined with column-mapping traversal — experience type variables in practice.
4. Try to derive a new classification ("this column is account-relevant") purely from functions — hit the write-side wall.
5. Compare the experience to the same thing in Postgres + application logic.

**Datahike if the question is**: does EAV-as-datoms with temporal immutability change how TMS evolves its schema over time? The experiment:

1. Model the same three layers as datoms.
2. Add a new relationship type mid-session (no DDL migration) — experience open schema.
3. Query schema facts alongside data facts (Q1/Q2 above).
4. Hit the HiLog wall on dynamic attribute binding (Q4).
5. Compare the temporal query (`as-of`) experience to Postgres `valid_from`/`valid_to`.

**Replikativ ecosystem if the question is**: does Datalog on Datahike, with Proximum for vector search and Stratum for SQL access, give TMS a better home than Postgres for everything? The experiment:

1. Model the semantic layer (concepts, bindings, taxonomy, meaning graph) as Datahike datoms.
2. Write the recursive coverage query as a Datalog rule — compare to the Postgres recursive CTE.
3. Index concept embeddings in Proximum — query via the Java API, materialize results as meaning edges in Datahike.
4. Materialize a derived table from a coverage analysis, query it via SQL through Stratum.
5. Create a Yggdrasil snapshot that pins the state of Datahike + Proximum + Stratum — compare to the current approach of separate versioning for schema and data.
6. Generate SQL from confirmed bindings, targeting a local Postgres database — confirm the polyglot query surface (Datalog for semantic, SQL for physical) works end-to-end.

Either experiment is scoped to one evening. CQ-05 as the driving question. 10–20 concepts, a few physical columns, the three-layer structure. The artifacts are reusable in the OVM spec — they become concrete examples of what the IR must handle.

The honest prior: TypeDB is likely the more revealing experiment for the *data model* question — its type system is the closest native representation of what TMS's three layers actually are. The replikativ ecosystem is likely the more revealing experiment for the *architecture* question — it tests whether Datalog for the semantic layer and SQL for the physical layer is a cleaner separation than the current Postgres-for-everything approach. Datahike alone teaches about EAV and temporal immutability; the full ecosystem tests the frame-and-body unibody, versioned vector indices, and the polyglot query surface in a single coherent stack.
