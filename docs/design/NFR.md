# Danh mục Yêu cầu Phi chức năng — Meta Lift V1.2

**Document ID:** ML-NFR-01 · **Trạng thái:** BLOCKED đối với target đã duyệt

BD hiện tại không đưa ra target định lượng về hiệu năng, availability, recovery, retention hoặc scale. Danh mục này nêu các nhóm cần quyết định; không đặt SLA và không biến lựa chọn triển khai thành yêu cầu đã duyệt.

| Nhóm | Bằng chứng nguồn hiện có | Trạng thái | Quyết định cần có |
|---|---|---|---|
| Security và authorization | BD nêu bốn role; scope quyền chi tiết chưa có | BLOCKED | Resource/action/scope, cấp Admin, ownership và audit; OI-Q13 |
| Privacy và conversation evidence | Có gọi/nhắn tin và khả năng ghi âm gọi qua app | BLOCKED | Consent, tối thiểu hóa dữ liệu, access, retention, xóa và bên xử lý; OI-Q02 |
| AI reliability/explainability | Có phân tích, evidence, gợi ý và luồng chỉ thị Admin | BLOCKED | Scope dữ liệu, confidence, xử lý lỗi, human review, autonomy; OI-Q03/OI-Q12 |
| Notification | Có yêu cầu báo trạng thái và nhắc lịch | BLOCKED | Delivery target, retry, chống trùng, timezone và lịch cũ; OI-Q07 |
| Availability/recovery | BD chưa có target | OPEN | SLO, backup, restore và recovery objective do owner duyệt |
| Performance/scale | BD chưa có số liệu đo | OPEN | Workload, percentile, concurrency và giả định tăng trưởng |
| Maintainability/observability | Không được định nghĩa thành rule BD | OPEN | Logging, metrics, alert ownership và mô hình hỗ trợ |
| Data retention | Không có kỳ hạn trong BD | BLOCKED | Retention theo loại dữ liệu, cơ sở pháp lý/nghiệp vụ và quy trình xóa |

Không dùng số liệu chưa được duyệt làm ngưỡng acceptance. Khi có quyết định nguồn, đồng bộ API, database, UI, test và tài liệu vận hành.
