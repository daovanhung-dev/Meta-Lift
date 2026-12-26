# Đặc tả Kiểm thử — Meta Lift V1.2

**Document ID:** ML-TEST-01 · **Trạng thái:** REVIEW_REQUIRED; case chưa phải bằng chứng đã chạy

## Hồ sơ Test Case

Case thực thi đầy đủ cần có Test Case ID, Requirement ID, Use Case ID nếu xác định được, tiền điều kiện, dữ liệu test tổng hợp, actor, steps, expected result, Business Rule, priority, test type, khả năng tự động hóa, build/môi trường và observed status. Các hàng dưới đây ghi coverage mức cao; acceptance chi tiết vẫn bị chặn khi nguồn chưa quy định.

| Test Case | Requirement | Tình huống / kết quả mong đợi theo BD | Loại | Trạng thái thiết kế |
|---|---|---|---|---|
| TC-A01 | REQ-A01 | Ghi các trường tiếp nhận khách BD nêu; rule trường thiếu còn mở. | Positive/validation | PARTIAL |
| TC-B01 | REQ-B01 | Sale chăm sóc qua kênh gọi/nhắn tin đã được duyệt. | Integration | BLOCKED OI-Q02 |
| TC-B02 | REQ-B02 | Conversation evidence được lưu và dùng trong luồng đã định nghĩa. | Privacy/access | BLOCKED OI-Q02 |
| TC-B03 | REQ-B03 | Đánh giá chăm sóc có evidence hỗ trợ. | Functional/audit | BLOCKED OI-Q03 |
| TC-B04 | REQ-B04 | Phân loại tiềm năng dựa trên conversation. | AI/functional | BLOCKED OI-Q03 |
| TC-B05 | REQ-B05 | Phân tích cảm xúc, gợi ý và thông báo Sale theo ngữ cảnh conversation. | AI/notification | BLOCKED OI-Q03/OI-Q07 |
| TC-B06 | REQ-B06 | Ghi ngày dự kiến ký, xác nhận ký thật và ảnh minh chứng. | Functional/negative | BLOCKED OI-M01/OI-Q04 |
| TC-C01 | REQ-C01 | Sale hỗ trợ tạo tài khoản khách và theo dõi project. | E2E/permission | PARTIAL |
| TC-C02 | REQ-C02 | Sale gửi thông tin chủ nhà chi tiết cho Admin. | E2E/validation | PARTIAL |
| TC-C03 | REQ-C03 | Admin phân công kỹ thuật cho project đã bàn giao. | Permission/state | PARTIAL |
| TC-C04 | REQ-C04 | Kỹ thuật lên lịch khảo sát ban đầu. | E2E | PARTIAL |
| TC-C05 | REQ-C05 | Sale và chủ nhà nhận lịch khảo sát; Sale tiếp tục hỗ trợ liên hệ. | Notification/E2E | BLOCKED OI-Q06/OI-Q07 |
| TC-C06 | REQ-C06 | Khách xem/liên hệ kỹ thuật; ghi âm phụ thuộc luồng gọi trong app đã duyệt. | Privacy/integration | BLOCKED OI-Q02/OI-Q06 |
| TC-C07 | REQ-C07 | Kỹ thuật ghi số đo/hiện trạng và lên lịch làm PIT. | Functional/validation | PARTIAL |
| TC-D01 | REQ-D01 | Kỹ thuật nhận một nhắc mỗi ngày trong cửa sổ ba ngày BD nêu. | Scheduler/integration | BLOCKED OI-Q07 |
| TC-D02 | REQ-D02 | Kỹ thuật dùng vị trí/chỉ đường để nhận diện đúng công trình. | Location/negative | BLOCKED OI-Q08 |
| TC-D03 | REQ-D03 | Kỹ thuật ghi số đo/hiện trạng và lịch kiểm tra tiếp. | Functional | PARTIAL |
| TC-D04 | REQ-D04 | Khách đánh giá thái độ kỹ thuật sau mỗi buổi. | Permission/validation | BLOCKED OI-Q09 |
| TC-D05 | REQ-D05 | Chu trình khảo sát/xây dựng lặp đến OH. | E2E/state | PARTIAL |
| TC-D06 | REQ-D06 | Kỹ thuật hoàn thành báo cáo khi OH hoàn tất. | Functional | BLOCKED OI-Q10 |
| TC-E01 | REQ-E01 | Thời gian lắp đặt theo thỏa thuận được ghi nhận. | Functional | BLOCKED OI-M02/OI-Q10 |
| TC-E02 | REQ-E02 | Mốc lắp đặt không được coi hoàn thành khi chỉ mục bắt buộc chưa xong. | Negative/state | BLOCKED OI-Q10 |
| TC-E03 | REQ-E03 | Kỹ thuật chốt lắp đặt sau khi hệ thống ghi nhận hoàn tất. | E2E/state | PARTIAL |
| TC-F01 | REQ-F01 | Kỹ thuật nhận nhắc hằng ngày trước lịch dịch vụ. | Scheduler/E2E | BLOCKED OI-Q07/OI-Q11 |
| TC-G01 | REQ-G01 | AI báo Admin, hỏi khi cần và chờ chỉ thị. | AI/permission | BLOCKED OI-Q12 |
| TC-X01 | REQ-X01 | Kiểm tra role/resource/data scope sau khi có RBAC được duyệt. | Permission/security | BLOCKED; chưa có scope duyệt |
| TC-X02 | REQ-X02 | Kiểm tra trạng thái và delivery failure/retry sau khi có rule notification. | Integration/reliability | BLOCKED; chưa có state duyệt |

## Bằng chứng thực thi

Bằng chứng release phải gắn với source/build cuối cùng và môi trường. Tách static check, API/service, UI thiết bị thật, delivery qua provider ngoài và nghiệm thu production. Validator tài liệu không chạy các test case này. Task tài liệu hiện tại không chạy test ứng dụng.
