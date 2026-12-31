# Nhật ký Thay đổi Tài liệu — Meta Lift

## Baseline trước khi chỉnh sửa

| Chỉ số | Baseline checkout ban đầu |
|---|---:|
| Markdown trong docs | 41 |
| Draw.io | 8 |
| JSON trong docs | 0 |
| Cặp UML V1.0/V1.1 | 4 cặp |
| Use Case được V1.1 nêu | 36 |
| Business Rule được V1.1 nêu | 15 |
| Activity chi tiết / tổng quan | 56 / 7 |
| Sequence Message / fragment | 88 / 24 |
| Class / relation | 35 / 64 |
| Lượt link nội bộ tới đích thiếu trong lần quét ban đầu | 50 |
| Hồ sơ Q&A/governance/verification có trong checkout | Không có |

Số lượng UML là thống kê baseline của V1.1; chúng không chứng minh tính đúng nghiệp vụ. Link baseline là kết quả quét read-only trước khi tạo tài liệu candidate.

## 2026-12-26 — V1.2 review candidate

- Giữ nguyên docs/bd/0.bd.md và nội dung lịch sử UML V1.0/V1.1.
- Bổ sung lớp tài liệu business/design/test V1.2, traceability và ma trận trạng thái bị chặn.
- Tạo bốn cặp UML V1.2 kế thừa nội dung V1.1, kèm trang provenance; Q claims vẫn chưa được xác minh.
- Sửa liên kết tài liệu cũ và thay liên kết Q&A/template vắng mặt bằng issue tracking.
- Thay giả định validator theo hash/path/page count cố định bằng inventory hiện tại.
- Visual review vẫn BLOCKED vì chưa có bằng chứng render; chưa có business approval.
- Không sửa source nghiệp vụ, source mobile/backend hoặc database runtime.
