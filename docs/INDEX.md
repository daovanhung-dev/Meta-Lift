# Chỉ mục Tài liệu Meta Lift

**Bộ hiện tại:** V1.2 review candidate · **Trạng thái:** BLOCKED / REVIEW_REQUIRED  
**Điểm vào:** [Agent Reference](AgentReference.md) · [Context router](../.agents/INDEX.md) · [Project workflow](../.agents/workflows/project-workflow.md)

## Thứ tự nguồn và mức thẩm quyền

| Ưu tiên | Document ID | Tài liệu | Phiên bản/trạng thái | Phạm vi và phụ thuộc |
|---:|---|---|---|---|
| 1 | ML-BD-SRC-01 | [BD gốc](bd/0.bd.md) | Nguồn nghiệp vụ | Roadmap nghiệp vụ gốc; được giữ nguyên. |
| 2 | ML-QA-SRC-01 | Hồ sơ Q&A được xác nhận | KHÔNG CÓ trong checkout này | Cần để xác minh các claim Q01–Q13; xem OI-QA-001. |
| 3 | ML-BD-01 | [Basic Design](business/BasicDesign.md) | V1.2 REVIEW_REQUIRED | Ứng viên chuẩn hóa từ BD và decision có nguồn. |
| 4 | ML-REQ-01 | [Requirements](business/Requirements.md) | V1.2 REVIEW_REQUIRED | Phân rã BD; phụ thuộc Basic Design/Open Issues. |
| 5 | ML-BR-01 | [Business Rules](business/BusinessRules.md) | V1.2 REVIEW_REQUIRED | Rule trực tiếp từ BD; chi tiết/threshold còn mở. |
| 6 | ML-UC-01 | [Use Case](diagrams/UC/MetaLift_UseCase_v1.2.md) + [Draw.io](diagrams/UC/MetaLift_UseCase_v1.2.drawio) | V1.2 inherited candidate | Phụ thuộc Requirements và provenance; visual review bị chặn. |
| 6 | ML-AC-01 | [Activity](diagrams/AC/MetaLift_ActivityDiagram_v1.2.md) + [Draw.io](diagrams/AC/MetaLift_ActivityDiagram_v1.2.drawio) | V1.2 inherited candidate | Phụ thuộc UC/Business Rules; visual review bị chặn. |
| 6 | ML-SD-01 | [Sequence](diagrams/SD/MetaLift_SequenceDiagram_v1.2.md) + [Draw.io](diagrams/SD/MetaLift_SequenceDiagram_v1.2.drawio) | V1.2 inherited candidate | Tương tác logic, không phải API vật lý. |
| 6 | ML-CD-01 | [Class](diagrams/Class/MetaLift_ClassDiagram_v1.2.md) + [Draw.io](diagrams/Class/MetaLift_ClassDiagram_v1.2.drawio) | V1.2 inherited candidate | Mô hình logic, không phải ERD/schema. |
| 6 | ML-SM-01 / ML-STM-01 | [State overview](diagrams/State/MetaLift_StateMachine_v1.2.drawio) · [transition matrix](design/StateTransitionMatrix.md) | Chỉ mô tả pha; entity transition BLOCKED | Phụ thuộc quyết định lifecycle được duyệt. |

## Bản đồ thiết kế và kiểm thử

| Document ID | Tài liệu | Phiên bản/trạng thái | Phạm vi và phụ thuộc |
|---|---|---|---|
| ML-GLO-01 | [Glossary](business/Glossary.md) | V1.2 REVIEW_REQUIRED | Thuật ngữ làm việc; mục chưa rõ được đánh dấu. |
| ML-ARCH-01 | [Architecture context](design/Architecture.md) | V1.2 REVIEW_REQUIRED | Bằng chứng component hiện có; link tới architecture/source dự án. |
| ML-DATA-01 | [Logical Data Dictionary](design/DataDictionary.md) | V1.2 REVIEW_REQUIRED | Đối tượng logic; physical schema được đối chiếu riêng. |
| ML-API-MAP-01 | [API coverage](design/APICoverage.md) | V1.2 REVIEW_REQUIRED | Role catalog và detailed API package; không chứng nhận runtime. |
| ML-UI-MAP-01 | [UI evidence map](design/UISpecification.md) | V1.2 REVIEW_REQUIRED | Phụ thuộc mobile screen map và kiểm tra từng màn hình. |
| ML-RBAC-01 | [RBAC evidence matrix](design/RBAC.md) | BLOCKED | Chỉ ghi vai trò tham gia; allow/deny kỹ thuật còn mở. |
| ML-NFR-01 | [NFR register](design/NFR.md) | BLOCKED | Không tự đặt target định lượng khi chưa có nguồn duyệt. |
| ML-TEST-01 | [Test Specification](testing/TestSpecification.md) | DESIGN_ONLY | Mỗi requirement có case record; chưa phải bằng chứng đã chạy. |
| ML-E2E-01 | [End-to-End scenarios](testing/EndToEnd.md) | DESIGN_ONLY | Vòng đời A–F và G xuyên suốt; gate được ghi rõ. |

## Governance và kiểm định

| Tài liệu | Trạng thái | Mục đích |
|---|---|---|
| [Decision Log](governance/DecisionLog.md) | Chỉ quyết định phạm vi task | Không phê duyệt nghiệp vụ mới. |
| [Open Issues](governance/OpenIssues.md) | Còn issue OPEN | Khoảng trống nguồn quyết định/tài liệu. |
| [Readiness Matrix](governance/ReadinessMatrix.md) | BLOCKED | Mức sẵn sàng theo bằng chứng. |
| [Requirement Traceability](governance/TraceabilityMatrix.md) | REVIEW_REQUIRED | Requirement → rule/UML/state/API/data/UI/test. |
| [Documentation Change Log](governance/DocumentChangeLog.md) | Baseline và thay đổi hiện tại | Ghi nhận lần chỉnh tài liệu này. |
| [Verification Results](verification/VerificationResults.json) | Generated | Chỉ kiểm định link/cấu trúc/trace IDs. |
| [Render Review](verification/RenderReview.md) | BLOCKED | Cần review trực quan từng trang. |
| [QA Report](verification/QAReport.md) | Generated | Tóm tắt kiểm định và giới hạn. |
| [Baseline Manifest](verification/BaselineManifest.json) | Review candidate | Inventory/hash, không có chữ ký phê duyệt. |

## Catalog và hồ sơ lịch sử

- API theo role: [Admin](lists/apis/admin.md), [Auth](lists/apis/auth.md), [Engineer](lists/apis/engineer.md), [Guest](lists/apis/guest.md), [Sale](lists/apis/sale.md).
- Core API contract: [requests](lists/core/requests.md), [responses](lists/core/responses.md), [business codes](lists/core/business_codes.md).
- Detailed API package: [AD01](dd/api/AD01_lay_phien_va_quyen_admin_hien_tai/00_Cover.md), [AD02](dd/api/AD02_lay_so_lieu_tong_quan_admin/00_Cover.md), [package index](dd/api/README.md).
- UML lịch sử và cặp file hiện tại: [diagram index](diagrams/README.md); V1.0/V1.1 được giữ lịch sử.
- Mobile screen map: [coverage](../mobile/docs/mobile_screen_coverage.md) và [Stitch materials](../mobile/docs/design_screen/stitch_meta_life/).
- Dữ liệu demo nội bộ hạn chế: [docs/accounts/account.md](accounts/account.md). Không sao chép ID/tên tài khoản hoặc SĐT vào thiết kế/test.

Các file Q&A, approval và verification được UML V1.1 tham chiếu không có trong checkout này. Điều đó không chứng minh quyết định chưa từng tồn tại; V1.2 giữ các nội dung ấy ở trạng thái chưa xác minh cho tới khi có hồ sơ nguồn.
