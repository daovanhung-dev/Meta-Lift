# Business simulation — MetaLift

Baseline từ BD 25/12/2026, mục bảo trì ghi D lần hai, ở đây gọi F để không trùng. Đọc lại BD repo trước khi chạy. Các mục mở rộng (import, tìm kiếm, hủy lịch, v.v.) phải đối chiếu UI/thiết kế thực tế; không biến đề xuất thành nghiệp vụ bắt buộc nếu BD không quy định.

## Dữ liệu, vai trò, liên tục

Tạo run ID, dùng hồ sơ test dễ nhận diện, thông tin giả lập không thuộc khách hàng thật; số điện thoại/tài khoản dùng fixture đã được cấp quyền, không gửi ra ngoài. Dự án A nhà nhiều tầng là luồng chính; dự án B là ca phân quyền/song song và khách chưa ký. Dùng cùng lead, hợp đồng, project ID xuyên suốt A–F; G kiểm tra sau các mốc. Chuyển tài khoản qua UI, xác minh danh tính, quyền, dữ liệu của người nhận, cache sau logout và thông báo đúng người. Không dùng dữ liệu seed để thay thế bước nghiệp vụ. Có thể chuẩn bị tài khoản test và file Excel đầu vào trước khi chạy. Mọi kết quả phải quan sát trên thiết bị; kết quả AI phải đến từ dịch vụ thực (không đòi câu chữ giống hệt, kiểm tra nội dung phù hợp bằng chứng hội thoại).

## A — Tiếp nhận lead

- Admin/nhân sự có quyền đăng nhập, tạo lead theo UI, import Excel template thật nếu được hỗ trợ. Dùng tệp hợp lệ và tệp lỗi, xác minh từng dòng, lỗi styles nếu tái hiện được, không nhập trùng trái business rules.
- Kiểm tra SĐT, họ tên, tuổi, địa chỉ, mục tiêu và đánh giá tiềm năng ban đầu. Xác minh validation và quyền; phân công nếu quy trình thiết kế yêu cầu.
- Logout, Sale A login, tìm đúng lead được giao, xác minh trường dữ liệu, nhận và mở hồ sơ; Sale B không thấy dữ liệu nếu quy định giới hạn quyền.
- Gate: Sale có lead thật để chăm sóc; không tạo lại lead ở bước B.

## B — Chăm sóc và hợp đồng

- Sale mở lead A, nhắn qua kênh test được hỗ trợ, lưu hội thoại. Thực hiện vài lần chăm sóc với nội dung có tình huống quan tâm, thắc mắc, đồng ý; kiểm tra lịch sử, bằng chứng, đánh giá chất lượng Sale, điểm, tiềm năng, cảm xúc và gợi ý tiếp cận của AI.
- Kiểm tra thông báo trạng thái khách, đặt lịch chăm sóc nếu hỗ trợ, dịch thời gian theo reference. Admin login kiểm tra đánh giá và bằng chứng, quay lại Sale.
- Sale đặt ngày ký hợp đồng; tới ngày bằng clock test; thực hiện xác nhận ký và chụp ảnh test qua camera/upload UI. Không ký hợp đồng pháp lý thật. Xác minh ngày, ảnh, xác nhận, nhật ký trên Sale và Admin.
- Với lead B, chưa ký hoặc từ chối theo trạng thái hệ thống cho phép, xác minh tiếp tục chăm sóc và không chuyển giao trái điều kiện.
- Tổng đài giám sát riêng là ngoại lệ mặc định; kiểm tra nhắn tin và các phần AI còn lại; không dùng số thật để test gọi.
- Gate: hợp đồng A có nhật ký đúng và đủ điều kiện chuyển giao.

## C — Sau ký, chuyển giao

- Sale hỗ trợ đăng ký/tạo/liên kết tài khoản khách hàng qua chức năng hợp lệ; Customer A login và xác minh dự án mình được phép theo dõi. Sale nhập đầy đủ thông tin chủ nhà, địa chỉ công trình, xác nhận và gửi Admin.
- Admin login, nhận đúng hồ sơ, xem thông tin, phân công Engineer A. Engineer login, nhận dự án, đọc thông tin và đặt lịch khảo sát; Sale và Customer lần lượt đăng nhập kiểm tra lịch, thông báo, thông tin kỹ thuật.
- Kỹ thuật nhắn Customer qua chat nội bộ; Customer nhận và trả lời, kỹ thuật nhận lại; Customer chủ động liên hệ kỹ thuật; kiểm tra cuộc gọi/ghi âm trong app nếu được đặc tả, có kênh test an toàn và đủ quyền. Xác minh Sale vẫn hỗ trợ đến khi khách liên hệ được kỹ thuật.
- Dịch thời gian đến ngày khảo sát, Engineer mở lịch, kiểm tra địa chỉ, đo đạc, cập nhật thông tin/hiện trạng, lên lịch hố PIT.
- Gate: đúng kỹ thuật, đúng khách, đúng dự án, liên hệ được, lịch PIT có thật.

## D — Khảo sát và xây dựng

- Từ lịch PIT tạo qua UI, kiểm tra nhắc lịch trong 3 ngày, mỗi ngày một lần (mốc giờ theo cấu hình/đặc tả). Với lịch ngày T, kiểm tra T−3, T−2, T−1 và T; không gửi trùng khi chạy lại scheduler; kiểm tra đối tượng nhận, trạng thái app và deep link.
- Đến lịch, Engineer xem vị trí công trình, chỉ đường, xác minh đúng/sai vị trí nếu có kiểm tra GPS. Dùng địa điểm test được phép hoặc mock location có ghi nhận; mock chỉ chứng minh logic, không chứng minh khảo sát thực địa. Nếu thực địa bắt buộc, HUMAN_REQUIRED.
- Engineer nhập số đo PIT, hiện trạng, các trường/thông số theo form thật, ảnh test, lưu. Customer login, kiểm tra kết quả/tiến độ và đánh giá mức độ hài lòng sau mỗi lượt; Admin xem tiến độ nếu có màn tương ứng.
- Engineer hẹn lượt tiếp theo khi chưa hoàn thiện OH; lặp đầy đủ đặt lịch → nhắc lịch → đến ngày → đo đạc → lưu → khách đánh giá. Thực hiện nhiều lượt, gồm ít nhất một lượt chưa hoàn thiện OH và một lượt hoàn thiện OH, kiểm tra các tầng theo form thực tế. Không chuyển thẳng trạng thái bằng API/DB.
- Khi hoàn thiện OH, Engineer hoàn thành báo cáo xây dựng; xác minh dữ liệu và tiến độ từ các vai trò liên quan.
- Gate: có lịch sử các lượt, nhận xét, thông số và báo cáo xây dựng, trạng thái phù hợp BD.

## E — Lắp đặt

- Engineer thiết lập thời gian theo thỏa thuận (dữ liệu test) và theo dõi dự án. Kiểm tra checklist/mốc theo loại công trình thực tế; không tự bịa danh sách checklist chưa đặc tả.
- Thử xác nhận mốc khi checklist còn thiếu; kiểm tra ràng buộc. Hoàn thành các mục qua UI, cập nhật tiến độ và ảnh nếu hỗ trợ. Customer/Admin kiểm tra dữ liệu, Engineer xác nhận hoàn thành lắp đặt khi đủ điều kiện; xác minh trạng thái cuối từ các vai trò.
- Gate: hệ thống ghi nhận hoàn thiện lắp đặt đúng điều kiện, không còn đường đi tắt.

## F — Bảo trì/bảo hành

- Xác định nguồn tạo lịch theo BD và tài liệu repo. Nếu có luồng hợp lệ, tạo lịch qua UI hoặc để hệ thống tự tạo sau lắp đặt theo thiết kế, không tạo trực tiếp bằng DB. Nếu chưa quy định nguồn lịch, ghi INCOMPLETE cần xác nhận nếu ảnh hưởng phạm vi.
- Engineer login, xem lịch; dịch tới T−3, T−2, T−1, T; xác minh notification mỗi ngày trong phạm vi BD, đúng kỹ thuật, không trùng. Thực hiện nghiệp vụ ngày bảo trì nếu đã đặc tả.
- BD baseline không xác định trạng thái kết thúc dịch vụ; không tự thêm điều kiện nghiệm thu bảo trì chưa được duyệt.

## G — Quản lý và trợ lý AI (xuyên suốt)

- Admin xem trạng thái thực của lead/dự án, đánh giá Sale, cảnh báo tiến độ theo chức năng đã đặc tả. Tạo tình huống test hợp lệ (ví dụ lịch sắp tới hoặc dữ liệu dự án bất thường theo rules), để AI tự rà soát; xác minh thông báo, nội dung gắn dữ liệu, đề xuất/hỏi Admin.
- Admin đưa chỉ thị qua UI; xác minh hệ thống tiếp nhận và chờ/tiếp tục đúng thiết kế. BD baseline chưa mô tả hành động sau chỉ thị: không tự suy diễn quyền thi hành hoặc chấp nhận thao tác ngoài đặc tả.

## Ca phụ và hồi quy

- Hai dự án song song với Sale A/B, Engineer A/B, Customer A/B. Kiểm tra phân quyền đúng ma trận thực tế; không rò cache, hồ sơ, ảnh, chat, notification sau đổi tài khoản; logout, token hết hạn, đăng nhập sai, back navigation.
- Validation: bỏ trống, sai định dạng, import lỗi/trùng, bấm gửi liên tục, mạng chậm/mất mạng khi gửi hoặc upload, retry, reopen/restart; không mất dữ liệu hoặc phát sinh bản ghi trùng ngoài quy tắc. Kiểm tra lỗi AI/backend có trạng thái phục hồi phù hợp.
- Lịch: đổi/hủy nếu hỗ trợ, nhắc đúng mốc, múi giờ, app foreground/background/đóng bình thường; force-stop là trạng thái OS khác, không coi lỗi nếu OS chặn thông báo hợp lệ. Kiểm tra foreground, background, lock screen và deep link theo khả năng thiết bị/quyền.
- UI: bàn phím tiếng Việt, nút bị che, scroll, overflow, loading, lỗi rõ ràng, quyền ảnh/camera/GPS/notification và trường hợp từ chối. Kiểm tra sau đổi tài khoản và khởi động lại.
- Sau mọi sửa chữa: chạy lại case lỗi và chức năng phụ thuộc. Sau sửa cuối: dự án mới đi A–F và G xuyên suốt trên cùng bản build cuối; kiểm tra lại ca phụ quan trọng.
