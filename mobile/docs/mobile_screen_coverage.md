# Meta Lift mobile screen coverage

This is a source-level coverage snapshot for the Flutter implementation. All 38
official screen IDs have a native Flutter implementation and an app route or
nested route. `API status` records the current contract boundary; it does not
claim backend or production verification. Visual comparison on a device has not
been run because no Android or iOS device/emulator is available in this
environment.

## Screen mapping

| ID | Screen | Flutter implementation | Route | API status |
|---|---|---|---|---|
| C01 | Login | `modules/auth/login/screen.dart` | `/login` | Existing authentication API integrated; role redirect uses returned session. |
| C02 | Account activation | `modules/common/account_activation/screen.dart` | `/common/activate` | Registration, OTP verification and resend integrated; project linking is a separate Sale handover flow. |
| C03 | Profile | `modules/common/profile/screen.dart` | `/sale/profile`, `/engineer/profile`, `/customer/profile`, `/admin/profile` | Session identity is shown; profile update API is unavailable. |
| S09 | Voice call | `modules/shared/voice_call/screen.dart` | `/shared/call` | Native `tel:` handoff; no in-app VoIP, call-state or recording service. |
| S10 | Chat | `modules/shared/chat/screen.dart` | `/shared/chat` | Sale conversation evidence can be submitted; no live chat transport. Customer chat shows the API gap. |
| S11 | AI conversation analysis | `modules/shared/conversation_analysis/screen.dart` | `/shared/analysis/:leadId` | Sale insight API integrated for authorized lead context; no call recording is created by the app. |
| A01 | Project list | `modules/admin/projects/screen.dart` | `/admin/projects` | Admin project/request list API integrated. |
| A02 | Project detail | `modules/admin/projects/detail_screen.dart` | `/admin/projects/:projectId` | Project detail and timeline APIs integrated. |
| A03 | Employee list | `modules/admin/employees/screen.dart` | `/admin/employees` | Admin employee list API integrated. |
| A04 | Employee detail | `modules/admin/employees/detail_screen.dart` | `/admin/employees/:employeeId` | Employee, care evaluation, communication and visit feedback reads integrated. |
| A05 | Engineer assignment | `modules/admin/assignment/screen.dart` | `/admin/projects/assignment/:requestId` | Current assignment and candidate reads plus assignment API; one active technician, reassignment requires a reason. |
| A06 | Notifications | `modules/admin/notifications/screen.dart` | `/admin/notifications` | Admin notification read and mark-read APIs integrated. |
| A07 | AI assistant | `modules/admin/ai/screen.dart` | `/admin/ai` | Findings and instruction requests integrated; approve/reject/edit flows use the documented instruction API. |
| A08 | Admin dashboard | `modules/admin/dashboard/screen.dart` | `/admin` | Admin overview API integrated. |
| A09 | Lead management | `modules/admin/lead_management/screen.dart` | `/admin/leads` | Read-only; distribution/transfer API is not defined. |
| A10 | System configuration | `modules/admin/system_configuration/screen.dart` | `/admin/settings` | Read-only unavailable-state UI; configuration API is not defined. |
| S01 | Sale dashboard | `modules/sale/dashboard/screen.dart` | `/sale` | Sale overview API integrated. |
| S02 | Customer list | `modules/sale/customers/screen.dart` | `/sale/customers` | Lead list/detail APIs integrated. |
| S03 | Contracts | `modules/sale/contracts/screen.dart` | `/sale/contracts` | Contract requests and signing records integrated; schedule change/cancel API is unavailable. |
| S04 | Sale performance | `modules/sale/performance/screen.dart` | `/sale/performance` | Sale overview/insight data integrated where returned by the API. |
| S05 | Contract confirmation | `modules/sale/contract_confirmation/screen.dart` | `/sale/contracts/signing/:recordId` | Signing photo and confirmation APIs integrated; general document upload is unavailable. |
| S06 | Project handover | `modules/sale/project_handover/screen.dart` | `/sale/handover` | Customer link and project request APIs integrated; customer connection confirmation is unavailable. |
| S07 | Create lead | `modules/sale/lead_intake/screen.dart` | `/sale/customers/new` | Lead create API integrated; source/follow-up/duplicate-check endpoints are unavailable (server handles duplicate phone validation). |
| S08 | Customer CRM detail | `modules/sale/crm_detail/screen.dart` | `/sale/customers/:leadId` | Lead, conversations, care evaluations and contract request APIs integrated; no live chat transport. |
| E01 | Engineer dashboard | `modules/engineer/dashboard/screen.dart` | `/engineer` | Engineer overview API integrated. |
| E02 | Project list | `modules/engineer/projects/screen.dart` | `/engineer/projects` | Assigned project list API integrated. |
| E03 | Project detail | `modules/engineer/projects/screen.dart` | `/engineer/projects/:projectId` | Assigned project detail and timeline reads integrated. |
| E04 | Survey check-in | `modules/engineer/survey_checkin/screen.dart` | `/engineer/survey/:scheduleId` | Schedule detail, GPS/location check, site visit and condition APIs integrated; photo upload is unavailable. |
| E05 | Installation | `modules/engineer/installation/screen.dart` | `/engineer/installation/:projectId` | Agreement, progress, checklist, milestone and plan completion APIs integrated; media upload is unavailable. |
| E06 | Maintenance list | `modules/engineer/maintenance_list/screen.dart` | `/engineer/maintenance` | Service schedule read API integrated. |
| E07 | Survey schedule | `modules/engineer/survey_schedule/screen.dart` | `/engineer/schedule/:projectId` | Schedule read and change/cancel request APIs integrated. |
| E08 | OH completion report | `modules/engineer/construction_report/screen.dart` | `/engineer/oh/:siteVisitId` | Construction report API integrated; no hardcoded measurement thresholds. |
| E09 | Maintenance execution | `modules/engineer/maintenance_execution/screen.dart` | `/engineer/maintenance/:scheduleId` | Read-only service schedule; maintenance execution/checklist mutation API is unavailable. |
| G01 | Customer dashboard | `modules/customer/dashboard/screen.dart` | `/customer` | Guest overview API integrated. |
| G02 | Project progress | `modules/customer/project_progress/screen.dart` | `/customer/progress/:projectId` | Guest project and progress APIs integrated. |
| G03 | Engineer contact | `modules/customer/engineer_contact/screen.dart` | `/customer/engineer/:projectId` | Assigned engineer read and native call handoff; connection confirmation, failed-contact report and Sale support APIs are unavailable. |
| G04 | Service feedback | `modules/customer/service_feedback/screen.dart` | `/customer/feedback/:projectId/:siteVisitId` | Feedback submit API integrated and linked to the site visit. |
| G05 | Maintenance | `modules/customer/maintenance/screen.dart` | `/customer/maintenance/:projectId` | Schedule/history reads where available; customer maintenance mutations are unavailable. |

## Shared implementation and validation

- Design tokens and reusable UI states are in `lib/core/constants/meta_lift_design_tokens.dart` and `lib/modules/shared/meta_lift_components.dart`.
- Role-aware routing and session redirects are in `lib/main.dart`; role API wrappers and contract-key registration are in `lib/services/metalift_backend/role_workflow_api.dart`.
- The endpoint allowlists across feature controllers declare 73 key occurrences; all are registered in `RoleWorkflowApi`. The registry currently contains 67 unique keys.
- Automated validation on this checkout: `flutter analyze` PASS, `flutter test` PASS (13 tests), `flutter build apk --debug` PASS, and `git diff --check` PASS.
- All 36 feature folders with screens contain `screen.dart`, `controller.dart`, and `model.dart`; all 38 coverage implementation paths exist.
- Visual comparison, Android/iOS runtime smoke testing, and full role-by-role navigation regression are NOT RUN. `flutter devices` found Linux and Chrome only, with no Android/iOS device or emulator connected.

## Remaining integration work

Implement the missing backend contracts listed above before treating those
flows as business-complete. Live telephony, chat transport, general media and
document upload, customer profile/maintenance actions, Admin lead distribution,
and Admin system configuration are currently outside the available API
contracts. This screen map does not mark those actions as production-complete.
