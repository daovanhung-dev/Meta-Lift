# Ma trận Bằng chứng RBAC — Meta Lift V1.2

**Document ID:** ML-RBAC-01 · **Trạng thái:** BLOCKED đối với quyết định authorization

Bảng này ghi nhận vai trò tham gia được BD nêu. **IN_SCOPE** chỉ có nghĩa BD gắn vai trò với hoạt động; không tự cấp technical permission. Không suy diễn data scope, ownership, phê duyệt, deny rule hoặc backend enforcement.

| Resource/hoạt động | Admin | Sale | Kỹ thuật | Khách hàng | Căn cứ / issue |
|---|---|---|---|---|---|
| Nhận dữ liệu khách | UNDEFINED | UNDEFINED | UNDEFINED | UNDEFINED | BD A ghi “nhân sự”, chưa nêu role; OI-Q01 |
| Chăm sóc và lưu hội thoại | UNDEFINED | IN_SCOPE | UNDEFINED | PARTICIPATES | BD B; channel/access còn mở, OI-Q02 |
| Xem/sửa AI care assessment | UNDEFINED | PARTICIPATES | UNDEFINED | UNDEFINED | BD B; evidence/review rights còn mở, OI-Q03 |
| Ghi nhận ký thật và ảnh | UNDEFINED | IN_SCOPE | UNDEFINED | PARTICIPATES | BD B.5; flow/approval/ảnh còn mở |
| Gửi handover chi tiết | RECEIVES | IN_SCOPE | UNDEFINED | PARTICIPATES | BD C.1; project/account ownership còn mở |
| Phân công kỹ thuật | IN_SCOPE | UNDEFINED | RECEIVES | UNDEFINED | BD C.2; scope/đổi người còn mở |
| Lên lịch và khảo sát | UNDEFINED | SUPPORTS đến khi liên hệ | IN_SCOPE | PARTICIPATES | BD C.3–C.6/D.2; GPS còn mở |
| Đánh giá buổi khảo sát | UNDEFINED | UNDEFINED | PARTICIPATES | IN_SCOPE | BD D.2; thang điểm/quyền sửa còn mở |
| Hoàn thành chỉ mục và chốt lắp đặt | UNDEFINED | UNDEFINED | IN_SCOPE | PARTICIPATES theo thỏa thuận | BD E; checklist còn mở |
| Nhận nhắc bảo trì/bảo hành | UNDEFINED | UNDEFINED | IN_SCOPE | UNDEFINED | BD F; lịch/lifecycle còn mở |
| Nhận câu hỏi AI và đưa chỉ thị | IN_SCOPE | UNDEFINED | UNDEFINED | UNDEFINED | BD G; scope/hành động sau chỉ thị còn mở |

## Quyết định authorization còn thiếu

BD hiện nêu bốn vai trò nhưng không định nghĩa allow/deny theo resource, data scope, ownership, cấp Admin, export, delete, quyền xem minh chứng/audio hoặc yêu cầu audit. Claim Q13 trong UML V1.1 không đóng được khoảng trống khi thiếu Q&A nguồn. Backend authorization cần được kiểm độc lập với việc ẩn/hiện chức năng ở frontend. Xem OI-Q02, OI-Q06, OI-Q12 và OI-Q13.
