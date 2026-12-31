# Hướng dẫn Agent — Meta Lift

Dùng [INDEX.md](INDEX.md) làm bản đồ tài liệu. V1.2 là review candidate; trước khi xem chi tiết là đã duyệt, kiểm tra [Open Issues](governance/OpenIssues.md), [Decision Log](governance/DecisionLog.md) và [Readiness Matrix](governance/ReadinessMatrix.md).

## Bắt đầu mọi task

1. Đọc [AGENTS.md](../AGENTS.md), [project workflow](../.agents/workflows/project-workflow.md), [.agents/INDEX.md](../.agents/INDEX.md) và chỉ mục tài liệu này.
2. Giữ nguyên Git state và giới hạn task. Đọc [BD gốc](bd/0.bd.md) trước khi đưa ra nhận định nghiệp vụ.
3. Kiểm tra nguồn provenance và trạng thái issue. Câu trong UML/API/source tự nó không phải quyết định nghiệp vụ đã duyệt.

## Thứ tự đọc theo task

| Task | Thứ tự gợi ý |
|---|---|
| Phân tích nghiệp vụ | INDEX → BD gốc → Basic Design → Requirements → Business Rules → Use Case/Activity |
| Báo giá, bản vẽ, hợp đồng, thanh toán | [BD gốc](bd/0.bd.md) → [BD-02](bd/2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md) → [kế hoạch Luna](plans/PLAN_LUNA_BD02_Ho_so_thuong_mai.md) → QT-KT-01 draft nếu cần mốc kỹ thuật → API/schema/source hiện tại → test |
| Coding | Requirement → Business Rules → Use Case → Activity → Sequence → Class/state → API → Data Dictionary → UI → source liên quan |
| Fix bug | Expected behavior/trạng thái quyết định → Business Rules → State Transition Matrix → API contract → source → Test Specification |
| Testing | Use Case → acceptance criteria → Business Rules → RBAC → Test Specification → E2E |
| Security | RBAC → data scope → Architecture → NFR → auth/error API contract → source |
| Database | Logical Data Dictionary → Class/ERD → DDL/migration hiện tại; tách thiết kế candidate khỏi schema đã áp dụng |
| Chỉ nạp context Agent | [.agents/INDEX.md](../.agents/INDEX.md) → architecture/rule/workflow đúng task; tránh đọc module không liên quan |

## Xử lý xung đột và bằng chứng

Ưu tiên nguồn nghiệp vụ đã duyệt, tiếp theo là decision record có thẩm quyền, rồi tới thiết kế và đặc tả chi tiết. Hồ sơ Q&A được V1.1 trích dẫn không có trong checkout này; xem OI-QA-001. Không diễn giải việc thiếu file thành bằng chứng rằng chưa từng có quyết định.

Nếu mâu thuẫn chưa giải quyết được, ghi BLOCKED cùng tài liệu bị ảnh hưởng và bằng chứng cần bổ sung. Tách riêng kiểm tra cấu trúc, visual review, business approval, source mapping, health môi trường deploy và nghiệm thu thiết bị/runtime. Không tuyên bố APPROVED hoặc PRODUCTION_READY khi chưa có đủ bằng chứng và phê duyệt đúng thẩm quyền.
