# Meta Lift — Business Rules V1.2

**Document ID:** ML-BR-01 · **Status:** REVIEW_REQUIRED  
Rules marked DIRECT express the cited BD statement. They do not approve design details or exceptions absent from that source.

| Rule ID | Applies when | Required behavior | Must not infer | Open exception/detail | Source / UC | Status |
|---|---|---|---|---|---|---|
| BR-01 | Customer intake | Record phone, name, age, address, goal and initial potential assessment. | Intake actor, field format or duplicate rule. | Source and allocation policy. | BD A / UC-A01 | DIRECT; details open |
| BR-02 | Sale care occurs | Care by call/message; preserve conversation and evaluate care with evidence. | Provider, recording, retention, scoring rubric or access rights. | Channel/privacy and evidence rules. | BD B.1/B.4 / UC-B01/B02/B06 | DIRECT; details open |
| BR-03 | Conversation is available to analysis | Classify potential, analyze sentiment, suggest approach and notify Sale of customer status. | Numeric threshold, accuracy, cadence or autonomous action. | Criteria, review and failure behavior. | BD B.2/B.3 / UC-B07–B09 | DIRECT; details open |
| BR-04 | A contract is signed | Record planned signing date, confirm actual signing and capture a signing photo. | Request approval, image acceptance or contract/project cardinality. | M-01, Q04 and Q05 provenance. | BD B.5 / UC-B03–B05 | DIRECT; details open |
| BR-05 | Post-sign handover starts | Sale supports customer registration/project follow and sends homeowner details to Admin. | Account linking, project ownership or required detail list. | Handover data and ownership. | BD C.1 / UC-C01/C02 | DIRECT; details open |
| BR-06 | Admin receives handover | Admin assigns technician; Sale continues to support until customer can contact technician. | Reassignment rules, access scope or closure event. | Contact confirmation and assignment history. | BD C.2/C.4 / UC-C03/C04/C06 | DIRECT; details open |
| BR-07 | Customer follows project | Customer can see/contact technician; recording may exist for in-app calls. | That external phone handoff records audio. | Channel, consent, retention and access. | BD C.5 / UC-C07–C09 | DIRECT; details open |
| BR-08 | Initial survey completes | Technician records measurements/site condition and schedules PIT work. | Survey form, unit, threshold or completion criteria. | Approved technical form. | BD C.3/C.6 / UC-C05/C10/C11 | DIRECT; details open |
| BR-09 | Relevant survey/build schedule exists | Remind technician for three days, once each day. | Exact sending hour, timezone, event-change and retry semantics. | Calendar/notification policy. | BD D.1 / UC-D01 | DIRECT; details open |
| BR-10 | Technician visits site | Support site identification/directions, update measurements/condition, and let customer rate attitude after each visit. | GPS distance threshold or rating scale. | GPS, feedback and exceptions. | BD D.2 / UC-D02–D07 | DIRECT; details open |
| BR-11 | Construction is before OH completion | Continue the schedule/survey/update/follow-up loop; complete a construction report at OH. | OH measurement criteria or report template. | Qualified technical acceptance source. | BD D.3/D.4 / UC-D06/D08 | DIRECT; details open |
| BR-12 | Installation is in progress | Track agreed duration; required checklist indices precede milestone completion. | Checklist contents or engineering safety thresholds. | Approved checklist and entity scope. | BD E.1/E.2 / UC-E01–E03 | DIRECT; details open |
| BR-13 | Installation is complete | Technician closes completion in the system. | Meaning of final acceptance or warranty start. | Completion criteria and service handoff. | BD E.3 / UC-E04 | DIRECT; details open |
| BR-14 | Maintenance/warranty service is scheduled | Remind technician three days before the date, daily. | Schedule origin, service distinction or end state. | Maintenance/warranty lifecycle. | BD F / UC-F01 | DIRECT; details open |
| BR-15 | Admin AI review applies | AI reviews situation, notifies Admin, asks and waits for instruction. | AI autonomy or what happens after instruction. | Scope, cadence, action rights and audit. | BD G / UC-G01/G02 | DIRECT; details open |

V1.1 contains additional Q-derived rules. Their source records are absent in this checkout; see [Open Issues](../governance/OpenIssues.md#oi-qa-001). Do not treat those details as approved until provenance is restored.
