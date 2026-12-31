# Readiness Matrix — Meta Lift V1.2

**Document ID:** ML-READY-01 · **Status:** BLOCKED / REVIEW_REQUIRED

| Hạng mục | Trạng thái | Bằng chứng hiện tại | Điều kiện tiếp theo |
|---|---|---|---|
| Original BD and lifecycle | PARTIAL | docs/bd/0.bd.md; candidate BasicDesign | Confirm missing process details and approve the controlled design. |
| Requirement decomposition | REVIEW_REQUIRED | 27 requirement rows derived from BD/supporting gaps | Business owner reviews wording, actors, outcomes and exceptions. |
| Requirement trace and case records | STRUCTURAL PASS | Validator reports all 27 IDs in trace and test specification | Review behavior and acceptance criteria; rows do not prove executable coverage. |
| Q01–Q13 provenance | BLOCKED | V1.1 claims remain; Q&A decision sources absent in this checkout | Restore authoritative Q&A/approval records and reconcile each claim. |
| Contract and project model | BLOCKED | OI-M01, OI-M02, OI-Q05 | Approve lifecycles, relationships, cardinalities and ownership. |
| Entity state transitions | BLOCKED | ML-STM-01 only maps macro BD phases; entity states/guards are undefined | Approve state/event/actor/guard/side-effect semantics. |
| RBAC and security | BLOCKED | BD names four roles; resource scope and Admin tiers absent | Approve allow/deny, ownership, scope, evidence access and audit. |
| API mapping | REVIEW_REQUIRED | Five role catalogs and two detailed Admin packages are indexed | Map each requirement to exact contracts and separately verify source/runtime. |
| Database mapping | REVIEW_REQUIRED | Logical dictionary exists; migration source is not an approved logical model | Reconcile entities, constraints, ownership and applied environment schema. |
| UI mapping | PARTIAL | Existing mobile map reports 38 source-level screens and known gaps | Reconcile every requirement to screen/action/API, then inspect device behavior. |
| Test specification | DESIGN_ONLY | 27 high-level case records and lifecycle scenario | Close decisions, expand preconditions/steps/expected values and execute on final build. |
| Local document links | STRUCTURAL PASS | Current validator reports zero missing local targets/anchors | Keep validator in the documentation change workflow. |
| Draw.io XML and pair inventory | STRUCTURAL PASS | 13 current Draw.io files parse; four V1.2 pairs preserve V1.1 code/page inventories | Perform page-by-page visual review. |
| Draw.io visual QA | BLOCKED | 46/46 candidate pages in RenderReview are BLOCKED | Render and record reviewer/version/outcome for each page. |
| Privacy and retention | BLOCKED | OI-Q02/OI-Q13; no approved retention values | Approve data handling by category and role. |
| Business approval | NOT RECORDED | No approval evidence for V1.2 | Authorized owner reviews candidate and records scope/version approval. |
| Production readiness | NOT READY | P0 issues, render block, no business approval and no E2E run | Resolve required gates and separately verify the final deployed build. |

## Current release state

**BLOCKED — V1.2 review candidate.** Structural documentation checks can pass while business authority, visual QA, runtime behavior and release approval remain unverified. This set is not an approved Single Source of Truth.
