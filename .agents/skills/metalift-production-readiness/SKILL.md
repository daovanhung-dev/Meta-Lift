---
name: metalift-production-readiness
description: Vận hành MetaLift từ đầu đến cuối theo BD trên điện thoại thật bằng nhiều tài khoản Admin, Sale, Kỹ thuật, Khách hàng; kiểm thử lịch và thông báo bằng dịch chuyển thời gian, tự sửa lỗi hoặc bổ sung chức năng thiếu, build lại, kiểm thử hồi quy và đánh giá điều kiện phát hành production. Dùng khi được yêu cầu test E2E, mô phỏng vận hành, sửa lỗi hoặc hoàn thiện MetaLift trước khi release.
---

# MetaLift Production Readiness

## 1. Mục tiêu và ranh giới

Đầu ra chính là source code và bản build thực sự hoạt động, không phải tài liệu QA. Chủ động thực thi, không dừng sau khi lập kế hoạch, đọc code hoặc phát hiện lỗi. Khi lỗi hoặc thiếu chức năng có đặc tả rõ ràng, sửa trong phạm vi được phép, kiểm thử lại trên thiết bị thật và tiếp tục. Ưu tiên luồng nghiệp vụ xuyên suốt hơn kiểm thử các màn hình rời rạc.

Tôn trọng yêu cầu người dùng, AGENTS.md theo phạm vi thư mục, quy tắc repository, quyền công cụ và môi trường. Không tự ý đẩy code, deploy production, đổi đồng hồ production, gọi điện/nhắn tin khách thật, ký hợp đồng thật, phát sinh chi phí hoặc xóa dữ liệu. Mặc định dùng staging/test cô lập có dịch vụ thực tương đương production. Không vô hiệu hóa authentication, TLS, authorization hoặc validation để test. Không yêu cầu người dùng can thiệp nếu có phương án hợp lệ khác. Nếu cần quyền/phê duyệt ngoài phạm vi, ghi nhận và tiếp tục phần độc lập.

## 2. Tài liệu cần đọc

- Đọc `references/business-simulation.md` để có kịch bản A–G, kiểm thử đa tài khoản và tình huống phụ.
- Đọc `references/device-and-time.md` trước khi điều khiển điện thoại hoặc kiểm thử lịch.
- Đọc `references/repair-and-release.md` trước khi sửa, build, kiểm thử lại và nghiệm thu.
- Tìm bản BD mới nhất trong repository, đọc toàn bộ; đọc tài liệu thiết kế/Use Case, API, schema, business rules, UI tại `mobile/docs/design_screen` nếu có và quy ước dự án. Bản BD trong repo là nguồn nghiệp vụ; tài liệu kèm skill chỉ là baseline dựa trên BD ngày 25/12/2026. Không tự suy ra các quyền hoặc trạng thái chưa được đặc tả. Nếu thiếu BD hoặc mâu thuẫn ảnh hưởng kết quả, ghi rõ mục cần xác nhận, không tuyên bố hoàn thiện mục đó.

## 3. Quy trình bắt buộc

1. Xác định git root, kiểm tra git status/diff, không ghi đè thay đổi sẵn có. Xác định Mobile, Backend, DB, Storage, AI, Scheduler, Notification và các lệnh build/deploy/test thực tế. Xác minh môi trường test và tài khoản test; không in bí mật.
2. Kiểm tra thiết bị thật bằng `scripts/device-check.sh` (Android), chọn serial rõ ràng. Với iOS hoặc thiết bị khác dùng công cụ thực tế được hỗ trợ và được phép. Nếu thiết bị thật không truy cập được, thực hiện các phần độc lập nhưng không thay thế bằng emulator để kết luận PASS thiết bị thật.
3. Ánh xạ từng yêu cầu BD vào thao tác UI, vai trò, kết quả mong đợi, bên nhận và trạng thái. Có thể bổ sung ca phụ dựa trên source/design. Duy trì checkpoint nhỏ tại thư mục tạm ngoài git (hoặc thư mục gitignored đã xác nhận); không tạo bộ báo cáo. Không lưu mật khẩu/token/dữ liệu cá nhân thật. Chỉ lưu trạng thái, mã dữ liệu test, phiên bản build, lỗi và bước tiếp theo.
4. Build bản test từ source hiện tại, cài lên điện thoại thật, xác minh endpoint test. Sử dụng các tài khoản test do hệ thống cung cấp hoặc tạo bằng luồng quản trị hợp lệ. Mục tiêu tối thiểu một Admin, hai Sale, hai Kỹ thuật, hai Khách hàng (khách có thể được tạo trong luồng chính). Không dùng quyền Admin thay thế vai trò khác. Không tự tạo quyền truy cập ngoài quyền được cấp.
5. Tạo một dự án chính qua UI, từ lead đến bảo trì. Thực hiện A–G theo thứ tự phụ thuộc thực tế; G chạy xuyên suốt. Sau mỗi lần chuyển giao phải đăng xuất, đăng nhập đúng vai trò nhận, mở đúng hồ sơ và xác minh dữ liệu, thông báo và trạng thái do vai trò gửi tạo. Không seed trạng thái nghiệp vụ để nhảy bước. Dùng dự án thứ hai để xác minh cách ly dữ liệu và các nhánh thất bại. Nếu một bước bị chặn, thử các phần độc lập và ghi nhận phần phụ thuộc.
6. Mọi thao tác nghiệp vụ chính phải thông qua UI điện thoại thật: nhập liệu, bấm, vuốt, upload Excel, chụp ảnh, chat, lịch, thông báo, điều hướng, đổi tài khoản. Ưu tiên UI automation theo semantics/accessibility, hoặc điều khiển bằng ADB và quan sát screenshot/UI dump. API/DB/log chỉ để chẩn đoán, kiểm tra chéo và test kỹ thuật, không thay thế hành vi người dùng.
7. Với mỗi lịch, xác định nguồn clock, tạo lịch qua UI, kiểm thử các mốc phù hợp bằng cơ chế thời gian an toàn trong reference; chứng minh thông báo thực sự do logic hệ thống tạo, nhận đúng tài khoản trên thiết bị và bấm mở đúng hồ sơ. Không giả lập bản ghi thông báo để PASS. Khôi phục đồng hồ và cấu hình sau phiên làm việc, kể cả khi lỗi.
8. Mỗi khi phát hiện lỗi: tái hiện → checkpoint → log → nguyên nhân gốc → sửa nhỏ nhất đúng BD → test kỹ thuật → build/deploy staging nếu cần → cài lại nếu cần → đăng nhập vai trò → tái hiện qua UI → kiểm thử bên nhận và hồi quy. Bổ sung chức năng còn thiếu nếu yêu cầu rõ và trong phạm vi. Nếu không khả thi sau các nỗ lực có căn cứ, ghi INCOMPLETE hoặc HUMAN_REQUIRED; không lặp vô hạn một cách mù quáng.
9. Sau sửa cuối cùng, chạy lại luồng chính bằng một dự án mới từ đầu trên bản build cuối; chạy nhánh phụ, xác minh các lỗi đã sửa, quyền truy cập, lưu dữ liệu, lịch, thông báo, AI, build và điều kiện release. Nếu lại phát hiện lỗi, quay về bước 8. Không dùng kết quả phiên bản cũ thay thế phiên bản cuối.
10. Kết thúc bằng tóm tắt ngắn theo chức năng, không xuất các file báo cáo. `COMPLETED`: đã xác minh thực tế trên bản cuối; `HUMAN_REQUIRED`: chỉ còn thao tác bắt buộc của người dùng, ghi cụ thể thao tác và ảnh hưởng; `INCOMPLETE`: chưa thực thi, thiếu đặc tả, còn lỗi hoặc bị chặn vì nguyên nhân khác; `OUT_OF_SCOPE`: ngoại lệ đã được chấp thuận, nêu ảnh hưởng. Các trạng thái không được trộn lẫn. Nêu `PRODUCTION_READY` chỉ khi mọi điều kiện phát hành được xác minh, nếu không dùng `NOT_READY` hoặc `READY_PENDING_HUMAN_ACTION` (vẫn chưa được phát hành). Không tự phát hành production nếu chưa có yêu cầu và quyền.

## 4. Ngoại lệ mặc định của phiên MetaLift

Theo phạm vi đã thống nhất, không yêu cầu tích hợp tổng đài riêng để giám sát cuộc gọi Sale trong đợt này. Vẫn test chăm sóc bằng nhắn tin, lưu hội thoại, AI phân tích và các tính năng còn lại. Không mặc nhiên loại bỏ chức năng gọi trong app nếu BD/thiết kế yêu cầu; dùng số/tài khoản test và kiểm tra an toàn, hoặc ghi trạng thái thật. Nếu tổng đài là yêu cầu bắt buộc của bản release, không được tuyên bố release toàn bộ đạt yêu cầu. Phạm vi người dùng mới chỉ định được ưu tiên.
