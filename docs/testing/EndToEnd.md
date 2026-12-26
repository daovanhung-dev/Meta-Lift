# Kịch bản End-to-End — Meta Lift V1.2

**Document ID:** ML-E2E-01 · **Trạng thái:** DESIGN_ONLY

Các pha theo thứ tự dưới đây lấy từ roadmap BD. Bước cần quyết định còn mở là gate, không phải chức năng mặc định. Dùng dữ liệu tổng hợp trong môi trường test được phép. Không seed trạng thái nghiệp vụ để bỏ qua luồng người dùng.

## Vòng đời chính

| Pha | Actor và thao tác | Kết quả cần quan sát | Gate |
|---|---|---|---|
| A — Tiếp nhận | Actor tiếp nhận được phép ghi lead với các trường BD nêu. | Sale nhận dữ liệu để chăm sóc. | Actor, deduplication và validation: OI-Q01 |
| B — Chăm sóc/ký | Sale chăm sóc qua kênh đã duyệt, lưu evidence, rồi ghi ngày dự kiến và xác nhận ký thật kèm ảnh. | Lịch sử chăm sóc và evidence ký hiển thị đúng vai trò. | Channel/privacy/AI và contract model: OI-Q02/OI-Q03/OI-M01/OI-Q04/OI-Q05 |
| C — Bàn giao | Sale hỗ trợ đăng ký, gửi hồ sơ chủ nhà/project; Admin phân công kỹ thuật; kỹ thuật lên lịch survey. | Khách, Sale và kỹ thuật thấy dữ liệu bàn giao đúng quyền. | Ownership, assignment, contact confirmation: OI-M02/OI-Q06/OI-Q13 |
| D — Khảo sát/xây dựng | Kỹ thuật đến lịch, ghi số đo/hiện trạng, hẹn PIT/lần sau và lặp tới OH; khách đánh giá từng lượt. | Lịch sử buổi và báo cáo OH được ghi; thông báo tới người nhận được xác định. | GPS, form, feedback, notification time, OH acceptance: OI-Q07/OI-Q08/OI-Q09/OI-Q10 |
| E — Lắp đặt | Kỹ thuật theo dõi thời gian thỏa thuận, hoàn thành chỉ mục rồi chốt lắp đặt. | Điều kiện hoàn tất mốc dựa trên checklist được duyệt. | Checklist, entity scope, completion guard: OI-M02/OI-Q10 |
| F — Bảo trì/bảo hành | Kỹ thuật nhận chuỗi nhắc ba ngày và thực hiện nghiệp vụ dịch vụ đã định nghĩa. | Đúng kỹ thuật nhận nhắc và ghi nhận kết quả theo rule đã duyệt. | Nguồn lịch, phân biệt dịch vụ, completion: OI-Q07/OI-Q11 |
| G — Admin/AI | AI rà soát dữ liệu được phép, báo Admin, hỏi khi cần và chờ chỉ thị. | Admin nhận yêu cầu; xử lý sau chỉ thị theo rule được duyệt. | Scope, cadence, concurrency, post-instruction: OI-Q12/OI-Q13 |

## Kiểm tra xuyên vai trò

Mỗi pha dùng đúng actor. Đăng xuất trước khi đổi tài khoản, rồi kiểm tra người nhận chỉ thấy project/customer theo phạm vi được duyệt. Thử thao tác bị từ chối ở backend, không chỉ ẩn nút trên UI. Đọc lại sau khi khởi động để phát hiện cache chéo tài khoản. Không tự đặt cấp Admin hoặc ownership trước khi OI-Q13 được giải quyết.

## Kiểm tra thời gian và delivery

Trước khi nghiệm thu reminder, xác định clock/scheduler chạy ở đâu, timezone, cách đổi/hủy lịch, retry và chống trùng. Đổi giờ điện thoại không chứng minh server scheduler đã chạy. Kiểm tra riêng job, kênh gửi, thiết bị nhận, notification và deep link. Task tài liệu hiện tại không chạy E2E ứng dụng.
