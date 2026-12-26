# Từ điển Dữ liệu Logic — Meta Lift V1.2

**Document ID:** ML-DATA-01 · **Trạng thái:** REVIEW_REQUIRED  
Tài liệu tách dữ kiện BD nêu trực tiếp khỏi object logic được nhắc trong thiết kế. Tài liệu này không định nghĩa kiểu SQL, khóa, nullability, bội số, retention hoặc migration.

| Hạng mục logic | Thông tin tối thiểu được BD nêu | Chi tiết còn mở | Truy vết |
|---|---|---|---|
| Tiếp nhận khách / Lead | SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu | Nguồn, chống trùng, ownership, validation, lifecycle | REQ-A01; OI-Q01 |
| Conversation | Cuộc gọi hoặc tin nhắn dùng trong chăm sóc và đánh giá | Kênh, transcript/audio, consent, quyền truy cập, retention | REQ-B01–B05; OI-Q02 |
| Care assessment / AI insight | Đánh giá chăm sóc Sale có bằng chứng, tiềm năng, cảm xúc và gợi ý tiếp cận | Rubric, độ tin cậy, evidence link, review và xử lý lỗi | OI-Q03 |
| Signing record | Ngày dự kiến ký, xác nhận sau khi ký thật, ảnh minh chứng | Request/approval, tiêu chí ảnh, sửa lại và audit | REQ-B06; OI-M01/OI-Q04/OI-Q05 |
| Project handover | Sale gửi thông tin chủ nhà chi tiết cho Admin | Trường bắt buộc, liên kết tài khoản, ownership và cardinality | REQ-C01/C02; OI-M02 |
| Technical assignment | Admin phân công kỹ thuật cho dự án | Phạm vi, đổi người, lịch sử và thông báo | REQ-C03; OI-Q06/OI-Q13 |
| Site và survey | Số đo, hiện trạng và lịch kiểm tra tiếp | Quan hệ Project/Site/Elevator, đơn vị và form được duyệt | REQ-C04/C07, D02/D03; OI-M02/OI-Q10 |
| Visit feedback | Khách đánh giá thái độ kỹ thuật sau mỗi buổi | Thang điểm, mỗi buổi một lần, quyền sửa và trường hợp không phản hồi | REQ-D04; OI-Q09 |
| PIT và tiến độ OH | Lịch làm PIT; chu trình khảo sát/xây dựng lặp tới OH; báo cáo hoàn thành | Số đo kỹ thuật, mẫu báo cáo OH và tiêu chí nghiệm thu | REQ-D05/D06; OI-Q10 |
| Installation plan và milestone | Thời gian thỏa thuận, chỉ mục/checklist, hoàn thành | Granularity, nguồn checklist và điều kiện hoàn tất | REQ-E01–E03; OI-M02/OI-Q10 |
| Maintenance/warranty service | Nhắc kỹ thuật trước lịch dịch vụ và mỗi ngày trong cửa sổ ba ngày | Phân biệt bảo trì/bảo hành, nguồn lịch và lifecycle | REQ-F01; OI-Q11 |
| Notification | BD yêu cầu thông báo cho vai trò liên quan ở một số luồng | Chọn người nhận, kênh, trạng thái, retry và idempotency | REQ-B05/C05/D01/F01; OI-Q07 |
| Admin instruction request | AI hỏi Admin và chờ chỉ thị | Trigger, payload, state, quyền hành động và audit | REQ-G01; OI-Q12 |

## Ánh xạ schema vật lý

DDL và migration hiện tại là bằng chứng triển khai. Không trường SQL nào được nâng thành yêu cầu nghiệp vụ từ từ điển này. Ánh xạ bảng tới đối tượng logic, constraint, ownership và trạng thái áp dụng trong môi trường còn **REVIEW_REQUIRED**. Xem [Open Issues](../governance/OpenIssues.md) và [API coverage](APICoverage.md).
