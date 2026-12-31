# Property Deal Reality Checker — MP-SDD recovery and next-phase proposal

Status: PROPOSED — Product-owner decision required
Date: 2026-12-31
Baseline: native-recovery @ 050e1dfa3bc8072dd8063dcd57229e32f8d217dc
Successful native build: https://github.com/Genius2k21/PropertyDealRealityChecker/actions/runs/53023212684

## 1. Specification lineage and method

- July 31, 2026 architectural blueprint: Property_Deal_Reality_Checker_Architectural_Blueprint.docx (Library ID libfile_1d52a1e5550c8191a5fbe78ae9bf679a). The original scope is local-first manual underwriting for 1–20 unit residential deals, deterministic Decimal math, evidence-linked verdict and confidence, scenarios, immutable snapshots and PDF/CSV exports. Automated listing/valuation data and collaboration were explicitly deferred.
- December MP-SDD discussions: expanded concept includes chain of title, foreclosure history, liens, mortgage history, comparable sales, estimated equity and investment screening. Scope reconciliation is required before these additions are represented as approved MVP requirements.
- MP-SDD process: research existing approaches, challenge assumptions, present material choices as ADRs, obtain Joseph's decisions, consolidate approved requirements, then implement dependency-ordered tickets with explicit acceptance tests. No paid service, subscription or data acquisition without explicit approval.
- This document is a proposed delta, not an approved replacement for the July blueprint or any existing ADR. Existing ADR numbering may already be occupied: identifiers below are scoped PDRC-MP so they do not overwrite existing records.

## 2. Evidence-backed gap matrix

| Requirement | Current native recovery evidence | Status / highest priority gap |
|---|---|---|
| Decoupled native iOS architecture | Package.swift declares DealCore, CalculationKit, feature modules, PersistenceKit, ExportKit, ExplanationKit, DesignSystem and separate test targets | Architectural structure exists; package declaration is not evidence of complete features |
| Real input-to-result flow | Sources/RealityCheckerApp/MainTabView.swift calls UnderwritingEngine.evaluate and presents DashboardViewModel | Implemented path; numerical and UI verification pending |
| Complete and reliable intake | Sources/FeatureDealEntry/DealEntryView{,Model}.swift expose price, closing costs, rent, taxes, insurance, principal and interest. Parsing falls back to zero, some defaults are populated, term/amortization are fixed at 360 months. No visible vacancy, repairs, reserve, identity, rehab, source or additional debt controls | P0: preserve unknown vs intentional zero; disclose all defaults; broaden inputs; validate |
| Financial dashboard | Sources/FeatureDashboard/DashboardView{,Model}.swift projects cap rate, CoC, DSCR, occupancy, waterfall and reason codes | P0: separate confidence and reason-linked thresholds, monthly cash flow and cash invested; replace hard-coded generic threshold/trend presentation |
| Scenario and sensitivity | DashboardViewModel constructs one Base/Base matrix cell; MainTabView adds one Base Case; ScenarioComparisonView renders columns | P0: real scenario mutation and recomputation; not a stress test today |
| Local portfolios and immutable snapshots | RealityCheckerRootView configures SwiftData for PersistedDeal, PersistedScenario and PersistedSnapshot; MainTabView keeps results in memory and does not save/reopen | P1: repository orchestration, navigation and historical snapshot tests |
| PDF/CSV and explanations | Package targets exist; recovery shell lacks user-facing export action | P1: inspect underlying implementation, then connect saved-snapshot exports and verify |
| Offline trust and no AI calculation | Dependency graph separation and deterministic engine call are consistent with blueprint | P0: exercise offline workflow and tests; no claim of verified privacy/security |
| Quality evidence | GitHub Actions 53023212684 compiled simulator .app; Appetize launched Property Deal Entry screen | P0: this CI uses build, not test. Golden fixture, accessibility, persistence and end-to-end tests not yet evidenced |
| Title, ownership, lien, foreclosure, loans, comps and estimated equity | Not exposed by current shell or entry UI | Proposed expansion; discovery and provenance contracts before external integrations |

Source paths are relative to the baseline commit. No full-repository test pass or exhaustive audit claimed. The recovery branch and Appetize deployment are maintained as the baseline; this proposal branch does not modify them.

## 3. Existing approaches and feasibility research

- DealCheck demonstrates the market baseline of configurable rental assumptions, financing, underwriting metrics, comparable properties, comparisons and export. Benchmark the functional jobs, not its interface or proprietary assets. https://dealcheck.io/features/ and https://dealcheck.io/features/rental-property-calculator/
- Georgia Superior Court Clerks' Cooperative Authority indexes land instruments from county dockets: deed index coverage at least from 1999, lien index at least from 2004; optional property search has county-specific coverage dates and some features require premium access. Official indexes: https://www.gsccca.org/learn/search-systems/real-estate-index ; https://www.gsccca.org/learn/search-systems/lien-index ; https://search.gsccca.org/RealEstate/propertysearch.asp . An index search is not a conclusive title examination. No programmatic access or redistribution right assumed.
- ATTOM advertises normalized US property data including tax, sale, owner, loan, foreclosure, comps and estimated values, with API key, tiered pricing and a trial. https://www.attomdata.com/solutions/delivery/property-data-api/ ; https://api.developer.attomdata.com/dlpv2docs . Coverage, rights, cost and accuracy must be evaluated before selecting a provider. No signup or key created.
- FEMA's Map Service Center is the official flood hazard source: https://msc.fema.gov/ . A hazard data adapter is optional, not a prerequisite for core MVP.
- Research date 2026-12-31. No paid service authorized or purchased. Manual sources and synthetic fixtures are the safe no-cost development path.

## 4. Proposed architecture decision records

### PDRC-MP-001 — Product release boundary (approval required)
A. Complete original offline underwriting MVP first, add research/evidence module in the next increment (recommended).
B. Deliver underwriting plus manual property intelligence in one MVP; larger scope and test burden.
C. Prioritize nationwide automated property intelligence; requires provider/licensing/backend discovery and cost approval; higher dependency risk.
Decision rationale: an incomplete underwriting engine can mislead even with excellent property data; baseline correctness and source provenance are prerequisites. A permits a useful local-first release and positions the expansion without redesigning the core.

### PDRC-MP-002 — Evidence acquisition and geography (approval required)
A. User-confirmed records and source links with synthetic fixtures; pilot Georgia workflows (recommended); no credential or subscription, actual records retrieved by user under applicable access terms. 
B. Licensed nationwide property data provider via adapter after budget, rights, coverage and security review; faster lookup, recurring cost and service dependency.
C. Hybrid A plus selected licensed provider after pilot.
Decision rationale: do not automate restricted access, scrape authenticated sources or imply completeness. Model Unknown, Reported, Verified record and Conflicting evidence separately. A missing search hit never proves lien absence. Provider credentials stay server-side if introduced later.

### PDRC-MP-003 — User experience and navigation (approval required)
A. Blueprint four tabs (Deals / New Check / Insights / Settings); progressive guided entry; when expansion approved, embed Research in deal detail (recommended). 
B. Retain Entry / Dashboard / Scenarios and add local save/export controls; smaller iteration but weaker saved-deal workflow.
C. Five tabs (Deals / Research / New Check / Insights / Settings); research-centric but more navigation and scope.
Preserve original independently designed visual system; no copy of competitor interface. Proposed detail flow: identity → acquisition → operations → debt layers → assumptions/validation → decision → sensitivity → save/export. Research is an evidence panel, not a substitute for underwriting.

### PDRC-MP-004 — Decision and confidence model (approval required)
A. Preserve rule-based economic verdict (Strong / Workable / Marginal / High Risk / Incomplete), show independent input confidence and evidence status; do not combine them into opaque composite score (recommended).
B. Add separate transparent score with published weights after rule validation and user testing; retains verdict and confidence.
C. Single combined score (not recommended; obscures uncertainty and can imply title/valuation assurance).
No title clearance, loan approval, appraisal or guarantee. Equity is an estimate only, based on a dated value scenario minus separately sourced debt balance estimates; recorded original loan amount is not current balance. Unknown liens and unknown balances stay unknown. Never conflate a foreclosure record with an active foreclosure determination.

## 5. Proposed version-controlled backlog (draft; activate after ADR approval)

| ID | Priority | Dependencies | Acceptance evidence |
|---|---|---|---|
| PDRC-01 Baseline test harness | P0 | Approved release boundary | CI builds AND executes unit tests; run contains pass/fail results and fixtures; preserve known working simulator artifact |
| PDRC-02 Canonical intake & validation | P0 | PDRC-01 | Blank, invalid and intentionally-zero inputs distinguished; required fields cannot silently zero; assumptions display source/default and confirmation; price, rent, vacancy, expense categories, rehab/closing and reserves covered; test positive/negative/missing cases |
| PDRC-03 Financing structures | P0 | PDRC-02 | Cash, amortizing, interest-only, maturity balloon and multiple debt layers enterable; payment and balloon fixtures independently checked; unsupported deferred interest explicit |
| PDRC-04 Decision dashboard | P0 | PDRC-02,03 | Monthly cash flow, cash required, verdict and confidence prominent; every reason shows trigger/evidence; incomplete data withholds unreliable verdict; metric-specific status and methodology; golden tests |
| PDRC-05 Scenario engine and UX | P0 | PDRC-03,04 | Base/conservative/optimistic plus duplicate editable; change inputs and recompute; price/vacancy matrix >1 cell, thresholds and shocks visible; no invented values |
| PDRC-06 Deal navigation and SwiftData | P1 | PDRC-02,04; navigation ADR | Create, save, reopen, compare, archive; immutable snapshot with input hash/formula/rule version, atomic save; migration and offline tests; no network account required |
| PDRC-07 Reports and methodology | P1 | PDRC-04,05,06 | PDF/CSV from same saved snapshot; definitions, timestamp, assumptions, warnings and limitations shown; reconcile exported figures; share only on user action |
| PDRC-08 Evidence records/pilot | P1, expansion conditional | Evidence and release ADRs; PDRC-06 | Parcel identity, record type, recording reference, date, source URL, coverage window and confidence; conflicting events retained; synthetic deed/lien/foreclosure fixtures; no conclusion of clear title |
| PDRC-09 Comparable properties and equity | P1, expansion conditional | PDRC-08 | Manual comparables with observed dates, relevant differences and provenance; transparent value range and debt-balance assumptions; unknowns shown; formulas tested; no appraisal representation |
| PDRC-10 Licensed data adapter discovery | P2, expansion conditional | PDRC-08,09; provider decision/budget | Document lawful integration, data rights, rate limits, county coverage, secrets plan, price and sample quality; explicit owner authorization before provider signup; tests use mock adapter |
| PDRC-11 Native usability and regression | P0 gate for launch | PDRC-01–07; expansion as approved | Golden path on supported iPhone; accessibility, validation, persistence, exports and actual scenarios pass; no severe defects; initial intake usability target <= 5 minutes; no real private data in cloud preview |

First implementation slice after decisions: PDRC-01 and PDRC-02. Incrementally implement and deploy using the same native Swift source; retain the current preview until replacement passes CI and a simulator smoke test. Test data must be synthetic in hosted simulators.

## 6. Release gates and non-goals

- Gate 0: approval of the four scoped ADRs and written scope. Incorporate amendments and mark decisions accepted only after recorded product-owner response.
- Gate 1: complete golden test fixtures (cash, amortizing, interest-only, balloon, missing/invalid, negative cash flow, vacancy stress, multiple debt layers); independently reviewed calculation results; real launch and input-to-dashboard UI smoke test.
- Gate 2: local-only MVP usable end-to-end, scenarios, immutable snapshots, export consistency, accessibility and disclosure per original blueprint. No false precision or opaque score.
- Gate 3: conditional evidence intelligence with source provenance and uncertainty, preliminary research only; no title opinion or definitive lien/foreclosure clearance. External integrations, premium providers, nationwide coverage, cloud account/sync and advanced BRRRR modeling remain separately approved work.
- Current state: preview deployed; source inspected; no new product features committed in this proposal branch. Pending: user decisions, independent arithmetic verification, actual test execution, evidence model implementation.
