# Ma trận Chuyển trạng thái — Meta Lift V1.2

**Document ID:** ML-STM-01 · **Trạng thái:** BLOCKED đối với contract trạng thái entity  
[state overview](../diagrams/State/MetaLift_StateMachine_v1.2.drawio) chỉ biểu diễn pha nghiệp vụ có thứ tự trực tiếp trong BD. Đây không phải danh sách enum lưu trữ.

| Object cần xem xét | Trạng thái hiện tại | Event | Actor | Guard | Trạng thái kế | Side effect | Trạng thái / issue |
|---|---|---|---|---|---|---|---|
| Lead | UNDEFINED | Tiếp nhận/chăm sóc/chuyển sang hợp đồng | Actor tiếp nhận/Sale chưa rõ đầy đủ | UNDEFINED | UNDEFINED | Conversation/AI evidence còn mở | BLOCKED; OI-Q01/OI-Q03 |
| ContractRequest | UNDEFINED | Gửi/duyệt/đổi/hủy | Claim Sale/Admin cần provenance | UNDEFINED | UNDEFINED | Approval/audit chưa rõ | BLOCKED; OI-M01/OI-Q05 |
| Contract | UNDEFINED | Ký thực tế | Sale/khách cùng tham gia | UNDEFINED | UNDEFINED | Liên kết Project chưa rõ | BLOCKED; OI-M01/OI-Q05 |
| SigningRecord | UNDEFINED | Xác nhận/chụp ảnh/gửi lại | Sale | UNDEFINED | UNDEFINED | Tiêu chí evidence/lịch sử còn mở | BLOCKED; OI-Q04 |
| Project | UNDEFINED | Bàn giao/phân công/đổi kỹ thuật | Sale/Admin/Kỹ thuật | UNDEFINED | UNDEFINED | Ownership Site/Elevator chưa rõ | BLOCKED; OI-M02/OI-Q06/OI-Q13 |
| SurveySchedule | UNDEFINED | Tạo/đổi/hủy/đến khảo sát | Quyền Kỹ thuật/Admin chưa rõ | UNDEFINED | UNDEFINED | Reminder/lịch cũ còn mở | BLOCKED; OI-Q07 |
| InstallationPlan | UNDEFINED | Thỏa thuận/bắt đầu/tiến độ/chốt | Kỹ thuật | UNDEFINED | UNDEFINED | Phạm vi entity chưa rõ | BLOCKED; OI-M02/OI-Q10 |
| InstallationMilestone | UNDEFINED | Hoàn thành checklist/chốt mốc | Kỹ thuật | Checklist chưa đặc tả | UNDEFINED | Chỉ mục bắt buộc còn mở | BLOCKED; OI-Q10 |
| ServiceSchedule | UNDEFINED | Tạo/nhắc/thực hiện/lịch tiếp | Kỹ thuật/hệ thống | Nguồn lịch chưa rõ | UNDEFINED | Lifecycle bảo trì/bảo hành còn mở | BLOCKED; OI-Q11 |
| Notification | UNDEFINED | Queue/gửi/đọc/lỗi/retry | Hệ thống/người nhận | Delivery policy chưa rõ | UNDEFINED | Chống trùng/retry còn mở | BLOCKED; OI-Q07/OI-Q13 |
| AIInstructionRequest | UNDEFINED | AI hỏi/Admin chỉ thị | AI/Admin | Scope và quyền hành động chưa rõ | UNDEFINED | Audit/post-instruction chưa rõ | BLOCKED; OI-Q12 |

Không sao chép tên trạng thái/transition của UML V1.1 vào API hoặc database enum cho đến khi nguồn quyết định được khôi phục và duyệt.
