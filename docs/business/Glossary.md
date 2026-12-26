# Meta Lift — Glossary V1.2

**Document ID:** ML-GLO-01 · **Status:** REVIEW_REQUIRED

| Thuật ngữ | Nghĩa dùng trong bộ tài liệu | Trạng thái |
|---|---|---|
| Lead | Hồ sơ khách tiềm năng trước hoặc trong quá trình Sale chăm sóc. BD nêu trường hồ sơ nhưng chưa định nghĩa vòng đời/tài khoản. | Định nghĩa làm việc |
| Customer / Khách hàng | Người/chủ nhà theo dõi dự án và làm việc với kỹ thuật. | Theo BD |
| Sale | Vai trò tiếp nhận/chăm sóc khách, ghi nhận ký và hỗ trợ bàn giao. | Theo BD |
| Admin | Vai trò nhận yêu cầu dự án, phân công kỹ thuật và nhận thông tin điều hành. | Theo BD |
| Technician / Kỹ thuật | Vai trò khảo sát, cập nhật công trình, lắp đặt và nhận nhắc dịch vụ. | Theo BD |
| Contract / Hợp đồng | Hợp đồng đã ký giữa Sale và khách; BD không định nghĩa mô hình dữ liệu hay quy trình duyệt. | Cần chi tiết |
| Project / Dự án | Hồ sơ dự án Meta Lift sau khi hợp đồng được ký và chuyển bàn giao; cardinality chưa chốt. | Cần chi tiết |
| Site / Công trình | Địa điểm kỹ thuật được khảo sát; quan hệ Project/Elevator cần xác minh. | Cần chi tiết |
| Elevator / Thang máy | Thiết bị được lắp đặt; BD nhắc thang/công trình nhưng không xác định mô hình lớp. | Cần chi tiết |
| Survey / Khảo sát | Hoạt động quan sát, đo đạc và cập nhật hiện trạng công trình. | Theo BD |
| PIT / Hố PIT | Mốc xây dựng được lên lịch sau khảo sát ban đầu. | Theo BD |
| OH / Điểm gác máy | Mốc chốt hoàn thiện phần xây dựng, cần báo cáo kỹ thuật. | Theo BD |
| Installation / Lắp đặt | Giai đoạn theo dõi tiến độ, hoàn thành checklist/mốc rồi chốt. | Theo BD |
| Maintenance / Bảo trì | Dịch vụ hậu mãi được BD yêu cầu nhắc; phân biệt với bảo hành còn cần xác nhận. | Cần chi tiết |
| Warranty / Bảo hành | Nghĩa vụ bảo hành; mốc bắt đầu, thời hạn và quan hệ với bảo trì chưa rõ. | Cần chi tiết |
| Notification / Thông báo | Tin hệ thống gửi cho vai trò liên quan; trạng thái, kênh và retry chưa chốt. | Cần chi tiết |
| Reminder / Nhắc lịch | Thông báo trước sự kiện/dịch vụ theo BD; chính sách thời gian chính xác còn mở. | Cần chi tiết |
| Q&A decision | Câu hỏi và câu trả lời có nguồn xác nhận. Bản UML V1.1 dẫn tới file Q&A không có trong checkout. | Provenance required |
| DIRECT | Mệnh đề được nêu trực tiếp trong BD gốc. | Phân loại nguồn |
| DERIVED | Cách diễn giải để nối tài liệu; chưa là nghiệp vụ được duyệt. | Không dùng làm contract |
