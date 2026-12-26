# Requirement Traceability Matrix — Meta Lift V1.2

**Document ID:** ML-TRACE-01 · **Status:** REVIEW_REQUIRED

Coverage đánh giá hành vi thực tế, không phải chỉ việc mã được nhắc trong biểu đồ. PARTIAL nghĩa là ánh xạ có nhưng thiếu quyết định/chi tiết/runtime evidence. BLOCKED nghĩa là chưa thể chốt vì thiếu nguồn.

| Requirement | BR | UC | AC | SD | Class | State | API | DB | UI | Test | Coverage |
|---|---|---|---|---|---|---|---|---|---|---|---|
| REQ-A01 | BR-01 | UC-A01 | AC-02.01 | SD-01 | CL-02 | ML-STM-01 (entity states BLOCKED) | Sale/Admin catalogs | Candidate schema | A09/S07 | TC-A01 | PARTIAL |
| REQ-B01 | BR-02 | UC-B01 | AC-02.02 | SD-01 | CL-05 | ML-STM-01 (entity states BLOCKED) | Sale catalog | Conversation TBD | S02/S08/S09/S10 | TC-B01 | PARTIAL |
| REQ-B02 | BR-02 | UC-B02 | AC-02.03 | SD-01/SD-02 | CL-05 | ML-STM-01 (entity states BLOCKED) | Sale catalog | Content storage TBD | S08/S10 | TC-B02 | PARTIAL |
| REQ-B03 | BR-02 | UC-B06 | AC-02.04 | SD-02 | CL-06/CL-08 | ML-STM-01 (entity states BLOCKED) | Sale/Admin catalogs | Logical candidate | S04/S08/S11 | TC-B03 | BLOCKED |
| REQ-B04 | BR-03 | UC-B07 | AC-02.05 | SD-02 | CL-07/08 | ML-STM-01 (entity states BLOCKED) | Sale catalog | Logical candidate | S02/S08/S11 | TC-B04 | BLOCKED |
| REQ-B05 | BR-03 | UC-B08/UC-B09 | AC-02.06/AC-02.07/AC-02.08 | SD-02 | CL-07/29/30 | ML-STM-01 (entity states BLOCKED) | Sale catalog | Logical candidate | S01/S08/S11 | TC-B05 | BLOCKED |
| REQ-B06 | BR-04 | UC-B03/UC-B04/UC-B05 | AC-03 | SD-03 | CL-03/CL-04 | ML-STM-01 (entity states BLOCKED) | Admin/Sale catalogs | Contract TBD | S03/S05 | TC-B06 | BLOCKED |
| REQ-C01 | BR-05 | UC-C01 | AC-04.01–.03 | SD-04 | CL-09/CL-11 | ML-STM-01 (entity states BLOCKED) | Sale/Guest catalogs | Link TBD | S06/G02 | TC-C01 | PARTIAL |
| REQ-C02 | BR-05 | UC-C02 | AC-04.04 | SD-04 | CL-10 | ML-STM-01 (entity states BLOCKED) | Sale/Admin catalogs | Request TBD | S06/A01 | TC-C02 | PARTIAL |
| REQ-C03 | BR-06 | UC-C03 | AC-04.05–.06 | SD-04 | CL-12 | ML-STM-01 (entity states BLOCKED) | Admin/Engineer catalogs | Assignment TBD | A05/E02 | TC-C03 | PARTIAL |
| REQ-C04 | BR-06/BR-08 | UC-C05 | AC-05.01 | SD-05 | CL-16 | ML-STM-01 (entity states BLOCKED) | Engineer/Admin catalogs | Schedule TBD | E01/E07 | TC-C04 | PARTIAL |
| REQ-C05 | BR-06 | UC-C04/UC-C06 | AC-05/AC-06 | SD-05/SD-06 | CL-13/CL-29 | ML-STM-01 (entity states BLOCKED) | Role catalogs | Notification TBD | A06/S06/G01 | TC-C05 | PARTIAL |
| REQ-C06 | BR-07 | UC-C07/UC-C08/UC-C09 | AC-06 | SD-06 | CL-14 | ML-STM-01 (entity states BLOCKED) | Sale/Guest catalogs | Media TBD | G03/S09 | TC-C06 | BLOCKED |
| REQ-C07 | BR-08 | UC-C10/UC-C11 | AC-05.05–.07 | SD-05 | CL-15/CL-16/CL-17/CL-18/CL-19 | ML-STM-01 (entity states BLOCKED) | Engineer catalog | Site/visit TBD | E04/E07 | TC-C07 | PARTIAL |
| REQ-D01 | BR-09 | UC-D01 | AC-07.01–.03 | SD-07 | CL-28/31 | ML-STM-01 (entity states BLOCKED) | Engineer/Admin catalogs | Scheduler TBD | E07/A06 | TC-D01 | BLOCKED |
| REQ-D02 | BR-10 | UC-D02/UC-D03/UC-D05 | AC-07.04/AC-07.05/AC-07.06 | SD-08 | CL-15/CL-17/CL-18/CL-22 | ML-STM-01 (entity states BLOCKED) | Engineer/Admin catalogs | GPS TBD | E04 | TC-D02 | BLOCKED |
| REQ-D03 | BR-10 | UC-D04/UC-D06 | AC-07.07/AC-07.09 | SD-08 | CL-16/CL-17/CL-19 | ML-STM-01 (entity states BLOCKED) | Engineer catalog | Measurements TBD | E04/E07 | TC-D03 | PARTIAL |
| REQ-D04 | BR-10 | UC-D07 | AC-07.08 | SD-08 | CL-20 | ML-STM-01 (entity states BLOCKED) | Guest/Admin catalogs | Feedback TBD | G04/A04 | TC-D04 | PARTIAL |
| REQ-D05 | BR-11 | UC-D02/D06 | AC-07.09 | SD-07/SD-08 | CL-16/CL-28 | ML-STM-01 (entity states BLOCKED) | Engineer/Admin catalogs | Lineage TBD | E04/E07 | TC-D05 | PARTIAL |
| REQ-D06 | BR-11 | UC-D08 | AC-07.10 | SD-08 | CL-21 | ML-STM-01 (entity states BLOCKED) | Engineer catalog | Report TBD | E08 | TC-D06 | PARTIAL |
| REQ-E01 | BR-12 | UC-E01 | AC-08.01/AC-08.02/AC-08.03 | SD-09 | CL-23/CL-26 | ML-STM-01 (entity states BLOCKED) | Engineer catalog | Plan granularity TBD | E05 | TC-E01 | BLOCKED |
| REQ-E02 | BR-12 | UC-E02/UC-E03 | AC-08.04/AC-08.05 | SD-09 | CL-24/CL-25 | ML-STM-01 (entity states BLOCKED) | Checklist TBD | Dictionary TBD | E05 | TC-E02 | PARTIAL |
| REQ-E03 | BR-13 | UC-E04 | AC-08.06 | SD-09 | CL-23/CL-24 | ML-STM-01 (entity states BLOCKED) | Engineer catalog | Completion TBD | E05 | TC-E03 | PARTIAL |
| REQ-F01 | BR-14 | UC-F01 | AC-09 | SD-10 | CL-27/CL-28/CL-31 | ML-STM-01 (entity states BLOCKED) | Engineer/Guest catalogs | Service TBD | E06/E09/G05 | TC-F01 | BLOCKED |
| REQ-G01 | BR-15 | UC-G01/UC-G02 | AC-10 | SD-11 | CL-32/CL-33/CL-34/CL-35 | ML-STM-01 (entity states BLOCKED) | Admin catalog | AI persistence TBD | A07 | TC-G01 | BLOCKED |
| REQ-X01 | — | Security UCs TBD | TBD | TBD | CL-01 | ML-STM-01 (entity states BLOCKED) | Auth/Admin catalogs | User schema candidate | C01/C03 | TC-X01 | BLOCKED |
| REQ-X02 | — | Supporting UCs TBD | AC-05/AC-07/AC-09 | SD-05/SD-07/SD-10/SD-11 | CL-28/CL-29/CL-30/CL-31 | ML-STM-01 (entity states BLOCKED) | Core/role catalogs | Outbox/scheduler TBD | Notifications | TC-X02 | BLOCKED |

API catalog, SQL và screen map là evidence thiết kế/source, không tự xác nhận runtime. BLOCKED rows tham chiếu Open Issues.
