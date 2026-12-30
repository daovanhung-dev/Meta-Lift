# Project Owner actions required

Updated: 2026-12-29 09:48 Asia/Ho_Chi_Minh. These items remain outside ML-SUP-006's QA execution scope or require owner/business decisions.

| Item | Current status | Owner action |
| --- | --- | --- |
| Android device restore / E2E | `ANDROID-001: HUMAN_REQUIRED` | Review `SESSION_006_ANDROID_HANDOFF.md` and decide whether to install the fresh QA-only package. The device previously blocked install and app-private data state is unknown. Handle any physical authorization prompt; do not claim prior data is preserved. |
| dev3 credential exposure | `SECURITY-SESSION006-SSH-OUTPUT: REVIEW_REQUIRED` | A dev3 SSH credential was echoed in the initial authentication probe output in this conversation. Do not put the value in chat or docs. ML-SUP-006 prohibits production credential rotation without separate approval. Review the exposure and authorize coordinated rotation or record a no-rotation decision before the credential is reused. |
| dev3 / public production reachability | `INFRA-002: RECOVERED; PREFLIGHT PARTIAL` | SSH/sudo, Docker/Nginx, internal readiness, and public live/ready now pass. Read-only preflight evidence is in `evidence/SESSION_006_DEV3_PREFLIGHT.md`. No source deploy or service operation was performed. |
| Synthetic contract payment UI path | `QA-PAYMENT-001: BLOCKED` | The signed QA contract belongs to synthetic Sale `QA-S004 Sale E2E`, but an approved credential for that account is not available in the local secret store. A scoped search found no Admin password-reset UI/API. Confirm whether the next QA run should provision a new synthetic Sale and create a separate project, or provide an approved recovery path for the existing synthetic account. Do not send passwords in chat; use the authorized local secret store. This is needed to record and confirm the deposit through Sale and Accounting UI roles, not direct SQL. |
| Credential incident disposition | `SEC-001: UNVERIFIED` | Review the incident/rotation evidence and name the accountable owner for closure. Do not place credential values in this document. |
| QA Firebase pairing and credentials | `FCM-001: BLOCKED` | Provide or approve an isolated QA Firebase project/client pairing and service configuration before delivery tests. A notification-created record is not proof of FCM delivery. |
| Business decisions | `BD P0/Q01–Q13: DECISION_REQUIRED` | Restore or approve authoritative decision records for lifecycle, RBAC, privacy, AI, scheduling, GPS and technical acceptance where applicable. |
| QT-KT-01 approval | `PENDING` | Obtain business/technical approval of Draft 2 dated 2026-12-26 before treating every draft rule as accepted production behavior. |
| Asterisk/call-center scope | `PENDING` | Decide whether call-center integration is required for release and identify its accepted provider/runtime evidence. |
| Draw.io review | `PENDING` | Assign a reviewer and approve/render the 46 candidate pages with tool/version and page-level results. |
| Full RBAC acceptance | `PARTIAL` | Review the complete role/action matrix and authorize any remaining product decisions after QA evidence is available. |
| Release artifact and rollout | `PENDING` | After technical/business gates pass, approve the release artifact, production rollout and rollback plan. |

Local QA work under ML-SUP-006 can continue independently; dev3 access must wait for the Supervisor/Owner decision above.
