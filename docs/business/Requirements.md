# Meta Lift — Requirements V1.2

**Document ID:** ML-REQ-01 · **Status:** REVIEW_REQUIRED  
Requirements are decomposed from [the original BD](../bd/0.bd.md). PARTIAL means the high-level business outcome is stated but its guard, exception or acceptance detail is unresolved. BLOCKED means the requirement itself depends on missing authority.

| ID | Requirement | Source | Actor | Trigger / input | Observable outcome / completion | Rule | Status |
|---|---|---|---|---|---|---|---|
| REQ-A01 | Receive customer intake data. | BD A | Personnel role not named; Sale uses the data | Customer phone, name, age, address, goal and initial potential assessment | Data is available for Sale care | BR-01 | PARTIAL |
| REQ-B01 | Sale cares for a customer by call or message. | BD B.1 | Sale | Sale receives customer data | Care contact is performed through a supported channel | BR-02 | PARTIAL |
| REQ-B02 | Preserve the care conversation. | BD B.1 | Sale/system | A call or message occurs | Conversation can support later evaluation | BR-02 | PARTIAL |
| REQ-B03 | Evaluate Sale care with details and evidence. | BD B.1, B.4 | System; Admin review scope unclear | Conversation/care record | Assessment includes supporting evidence | BR-02 | PARTIAL |
| REQ-B04 | Classify customer potential from conversation. | BD B.2 | System | Conversation/care record | A potential classification is produced | BR-03 | PARTIAL |
| REQ-B05 | Analyze customer sentiment, suggest an approach and notify Sale of status. | BD B.3 | System, Sale | Conversation/care context | Sale receives status and approach guidance | BR-03 | PARTIAL |
| REQ-B06 | Record signing date, actual signing confirmation and photo evidence. | BD B.5 | Sale; customer participates | Planned visit to sign and actual signing | Signing event has a record and photo evidence | BR-04 | PARTIAL |
| REQ-C01 | Support customer registration and project following after signing. | BD C.1 | Sale, customer | Signed contract | Customer can follow the project through the supported flow | BR-05 | PARTIAL |
| REQ-C02 | Send detailed homeowner information to Admin. | BD C.1 | Sale, Admin | Post-signing handover | Admin receives the project request and homeowner details | BR-05 | PARTIAL |
| REQ-C03 | Assign a technician to a handed-over project. | BD C.2 | Admin, technician | Admin receives a project request | Technician is assigned in the system | BR-06 | PARTIAL |
| REQ-C04 | Arrange the initial site survey. | BD C.3 | Technician | Technician receives the project | Survey appointment is arranged | BR-06/08 | PARTIAL |
| REQ-C05 | Notify Sale and homeowner about survey and retain Sale support until contact. | BD C.4 | System, Sale, customer | Survey arrangement | Both receive notice; Sale supports customer until technician contact is possible | BR-06 | PARTIAL |
| REQ-C06 | Let customer view/contact technician; app calls may be recorded. | BD C.5 | Customer, technician | Project has a technician | Customer can see and contact technician; recording only applies to an in-app call if supported | BR-07 | PARTIAL |
| REQ-C07 | Record initial survey information/condition and schedule PIT work. | BD C.6 | Technician | Initial survey | Measurements/condition are recorded and PIT work is scheduled | BR-08 | PARTIAL |
| REQ-D01 | Remind technician daily during the three-day pre-event window. | BD D.1 | System, technician | A relevant survey/build schedule exists | Technician receives one reminder each day in the stated three-day window | BR-09 | PARTIAL |
| REQ-D02 | Identify the correct site using location and directions. | BD D.2 | Technician/system | Technician attends a site appointment | Location supports identifying the scheduled site | BR-10 | PARTIAL |
| REQ-D03 | Record visit measurements/condition and arrange the next check. | BD D.2 | Technician | A site visit occurs | Current information is recorded and a follow-up is arranged | BR-10 | PARTIAL |
| REQ-D04 | Allow customer feedback on technician attitude after each visit. | BD D.2 | Customer | A technician visit occurs | Feedback can be submitted for that visit | BR-10 | PARTIAL |
| REQ-D05 | Repeat schedule, reminder, survey, update and follow-up until OH completion. | BD D.3 | Technician, system | Construction has not reached OH | Work can continue through another scheduled check until OH is complete | BR-11 | PARTIAL |
| REQ-D06 | Complete a construction report when OH is completed. | BD D.4 | Technician | OH completion | Construction completion report is recorded | BR-11 | PARTIAL |
| REQ-E01 | Track installation over the agreed duration. | BD E.1 | Technician; customer participates in agreement | Installation work is planned | Progress follows the agreed time span | BR-12 | PARTIAL |
| REQ-E02 | Require checklist/index completion before a milestone is considered complete. | BD E.2 | Technician/system | Installation milestone is active | Milestone is not considered complete before required indices are completed | BR-12 | PARTIAL |
| REQ-E03 | Close installation in the system after installation is complete. | BD E.3 | Technician | Installation completion | Completion is recorded in the system | BR-13 | PARTIAL |
| REQ-F01 | Remind technician three days before maintenance/warranty service, daily. | BD F (second D label) | System, technician | A service schedule exists | Technician receives the stated daily reminders | BR-14 | PARTIAL |
| REQ-G01 | AI reviews operational situation, notifies Admin, asks when needed and waits for instruction. | BD G | AI/system, Admin | Review condition is not specified | Admin receives a question; AI waits for instruction | BR-15 | BLOCKED |
| REQ-X01 | Define role, resource and data-scope authorization. | Not fully specified in BD; design needs review | All roles | Protected resource action | Access is allowed/denied by an approved rule | None yet | BLOCKED |
| REQ-X02 | Define notification state and failed-delivery behavior. | Not fully specified in BD | System, recipient | Notification is generated | Delivery/read/failure outcome follows an approved rule | None yet | BLOCKED |

The complete mapping to Use Case, Activity, Sequence, Class, state, API, database, UI and test references is in the [Traceability Matrix](../governance/TraceabilityMatrix.md). Detailed acceptance values and exceptions remain in [Open Issues](../governance/OpenIssues.md).
