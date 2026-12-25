# Rà soát giao diện mobile với Stitch

Ngày rà soát: 25-12-2026  
Nguồn thiết kế: `mobile/docs/design_screen/stitch_meta_life`  
Phạm vi: 38 cặp `screen.png`/`code.html`, `meta_lift_design_system.md`, các route và widget Flutter tương ứng.

## Cách rà soát

- Đối chiếu cấu trúc, thứ bậc nội dung, nhóm thẻ, bộ lọc, hành động và thanh điều hướng trong từng PNG/HTML với widget/route hiện tại.
- Đã quan sát trực tiếp trên Xiaomi Android 11 các màn Admin A01 (Dự án), A03 (Nhân sự), A09 (Quản lý data khách hàng). Những màn còn lại được rà qua implementation Flutter và đối chiếu thiết kế; báo cáo không khẳng định đã chụp/điều hướng vật lý từng route.
- Không tính số liệu hoặc tên người khác dữ liệu mẫu Stitch là sai lệch giao diện. Chỉ ghi khác biệt về bố cục, điều khiển hoặc nội dung UI.

## Nhận xét chung

Màu nền sáng, bề mặt trắng, thẻ tối, màu vàng nhấn và bo góc hiện tại nhìn chung bám design system. Sai khác lớn nằm ở bố cục nghiệp vụ: nhiều màn đang dùng `RoleFeatureScreen` để in summary/record API theo key thô, trong khi Stitch mô tả card và hành động riêng cho từng vai trò. Trên A09, ví dụ quan sát được trực tiếp là các dòng `customer Name`, `phone Masked`, `sale Id`, `sale Display Name` thay vì thẻ Lead có nhãn tiếng Việt và nút phân phối như bản thiết kế.

## Các màn chưa giống thiết kế

| Mã | Màn hình | Mức lệch | Khác biệt quan sát được so với Stitch |
|---|---|---|---|
| A01 | Danh sách dự án | Vừa | Bản hiện tại có chip Tất cả/Hố pit/Lắp đặt và ô tìm kiếm; thiết kế có chip trạng thái kèm số lượng, cảnh báo AI, hai bộ lọc Kỹ thuật/Sale và card dự án có tiến độ cùng CTA toàn chiều ngang. Card hiện tại thiên về mã/tên và link “Chi tiết”. |
| A02 | Chi tiết dự án | Rõ | Màn Flutter xếp thông tin dự án, nhân sự, site và nhật ký; Stitch có hero tiến độ, trạng thái bàn giao/kích hoạt, banner AI và nhóm “Hồ sơ & Bằng chứng xuyên suốt” theo từng mốc. Cấu trúc evidence không được thể hiện tương đương. |
| A03 | Danh sách nhân sự | Vừa | Đã có thẻ điểm tổng quan, tìm kiếm, lọc Sale/Kỹ thuật và thẻ nhân viên; thiếu CTA “Thêm nhân sự”, thao tác Khóa/Mở khóa và bố cục metric/ngày làm việc như thiết kế. |
| A04 | Chi tiết nhân sự | Rõ | Flutter có hero hồ sơ, summary và các phần đánh giá/cuộc gọi/feedback, nhưng không có segmented control đổi chế độ Sale/Kỹ thuật; thiếu hero KPI theo mẫu (điểm AI, chuyển đổi, số cuộc gọi/hợp đồng) và nhóm bằng chứng theo đúng bố cục Stitch. |
| A05 | Phân công kỹ thuật | Vừa | Đã có project card, lựa chọn kỹ thuật, ghi chú và chọn ngày khảo sát. Nút xác nhận nằm trong nội dung cuộn thay vì footer cố định; thiết kế nhấn mạnh trạng thái đề xuất/ranh khu vực/bận cùng khối xác nhận dưới màn. Ngày khảo sát hiện chỉ là state cục bộ và API chưa lưu. |
| A06 | Thông báo | Rõ | Thiết kế có bộ lọc theo Admin/Sale/Kỹ thuật/Khách và card loại thông báo theo dự án. UI Admin hiện chỉ có Tất cả/Chưa đọc và danh sách riêng Admin; không thể đổi vai trò trong cùng màn như bản Stitch. |
| A07 | Trợ lý AI | Vừa | Hero AI và các nhóm request/finding/history đã có, nhưng thiếu thanh lọc trạng thái (tất cả/chờ duyệt/đã duyệt/đang chạy) và card thao tác theo bộ Phê duyệt/Chỉnh sửa/Từ chối. Các state rỗng hiện khác nội dung mẫu do server chưa có kết quả AI; đây là khác dữ liệu, không tính là lỗi giao diện riêng. |
| A08 | Dashboard Admin | Vừa | Cùng có hero AI, chỉ số, shortcut và bottom nav, nhưng dashboard hiện dùng lưới số liệu vận hành chung. Thiết kế có chỉ số khách hàng/hợp đồng/chuyển đổi, thanh phân bổ giai đoạn dự án và thẻ cảnh báo Sale/Kỹ thuật; các khối đó chưa xuất hiện tương ứng. |
| A09 | Quản lý Lead Admin | Rõ | Ảnh thiết kế có “Phân phối Data”, chip chưa phân công/đang chăm sóc/tất cả, lọc nguồn/tiềm năng, CTA thêm data và nút phân công/chuyển Sale. UI hiện là cảnh báo API, ô tìm kiếm và card record với key tiếng Anh; card Lead chưa mở chi tiết. Đây là màn đã kiểm tra trực tiếp trên điện thoại. |
| A10 | Cấu hình hệ thống | Rõ | Stitch trình bày bộ chọn loại công trình, các checklist khảo sát/lắp đặt/bảo trì, chu kỳ nhắc và nút lưu. Flutter hiện chỉ đọc: banner “Chế độ chỉ đọc”, các thẻ khóa và không có form/segmented control/nút lưu. |
| C01 | Đăng nhập | Vừa | Trường đăng nhập và mật khẩu cùng hành động chính có mặt, nhưng ảnh logo hiện chiếm một banner ngang 260×159; Stitch dùng logo nhỏ dạng biểu trưng, phần trạng thái đăng nhập nằm trên cùng và form gọn hơn. Thứ tự, khoảng trống giữa logo và form cũng khác. |
| C02 | Kích hoạt tài khoản | Rõ | Stitch có hero dự án liên kết, trạng thái hợp lệ/hết hạn/sai mã/đã có tài khoản, nhập mã dự án/OTP và card chủ nhà. Flutter chỉ có tên, số điện thoại, mật khẩu, gửi/xác minh OTP và thông báo rằng chưa có API nhập mã/liên kết dự án. |
| C03 | Hồ sơ cá nhân | Rõ | Màn hiện dùng summary/record chung từ session API và nút đăng xuất; thiết kế có hero vai trò, thông tin tài khoản có nhãn, nút chỉnh sửa, đổi mật khẩu, cài thông báo, riêng tư và logout. |
| G01 | Dashboard khách hàng | Rõ | Thiết kế có hero dự án tối với stage bar, đội ngũ phụ trách, gọi/nhắn kỹ thuật và entry đánh giá. Flutter hiện render danh sách/summary API tổng quát; không có các nhóm hero và hành động theo cấu trúc mẫu. Bottom nav hiện có thêm tab Hồ sơ (5 tab thay vì 4). |
| G02 | Tiến độ dự án | Rõ | Stitch dùng progress hero và timeline thi công theo mốc với trạng thái, ngày, chỉ số. Flutter hiển thị dữ liệu dự án/events theo record chung, chưa có timeline card và phân cấp các giai đoạn như ảnh mẫu. |
| G03 | Liên hệ kỹ thuật | Rõ | Màn hiện là record dự án/kỹ thuật chung và hai nút Gọi/Nhắn ở cuối. Thiết kế có card người phụ trách, trạng thái kết nối, lịch hẹn công trình, thông tin Sale và mô tả về cuộc gọi/ghi âm; các khối này không xuất hiện. |
| G04 | Đánh giá dịch vụ | Rõ | UI hiện dùng form action chung; thiếu thẻ buổi khảo sát, 5 sao, tag lý do, ô nhận xét có bố cục riêng và lịch sử đánh giá theo buổi như Stitch. Route cũng chưa có dữ liệu khi chưa phát sinh SiteVisit. |
| G05 | Bảo trì khách hàng | Rõ | Flutter hiển thị project và cảnh báo Guest API chưa có lịch sử/đổi lịch/báo sự cố. Thiết kế có gói bảo hành tối, lịch định kỳ với xác nhận/đổi ngày và khối hỗ trợ sự cố 24/7. |
| E01 | Dashboard kỹ thuật | Rõ | Màn hiện là danh sách/summary chung; thiết kế có lịch khẩn trên hero, check-in GPS/chỉ đường, assignment mới và số lịch theo hạng mục. Bottom nav hiện là Hôm nay/Công trình/Bảo trì/Hồ sơ, khác Lịch trình/Công trình/Lắp đặt/Bảo trì trong Stitch. |
| E02 | Danh sách công trình | Rõ | Record list hiện chưa thể hiện bộ lọc Tất cả/Hố PIT & OH/Lắp đặt/Quá hạn, thanh tiến độ, mức ưu tiên và CTA chi tiết dạng card như thiết kế. |
| E03 | Chi tiết công trình | Rõ | Thiết kế có hero dự án, timeline 9 bước, nhật ký check-in/đánh giá và hai CTA cố định Check-in/Lên lịch. Flutter dùng summary/record theo API, không có timeline và footer hành động tương đương. |
| E04 | Check-in và khảo sát | Rõ | Flutter có card GPS, một trường số đo dạng nhiều dòng, hiện trạng, cảnh báo chưa upload ảnh và nút lưu. Stitch có tab giai đoạn, các input kích thước riêng theo tầng, trạng thái đạt/khắc phục, thêm ảnh, lịch kiểm tra tiếp và footer nhiều hành động; các phần đó chưa được thể hiện. |
| E05 | Lắp đặt | Rõ | Implementation có thỏa thuận, milestone và checklist thật từ API nhưng mỗi milestone thành card/checkbox chung. Thiết kế có hero phần trăm hoàn tất, danh sách checklist 8 mục dạng hàng, trạng thái/chứng cứ từng mục và thanh chốt cố định cuối màn. |
| E06 | Danh sách bảo trì kỹ thuật | Rõ | UI hiện là danh sách lịch theo record chung. Stitch có chip Hôm nay/Sắp đến hạn/Quá hạn/Đã xong và service card có chu kỳ, khách duyệt, bắt đầu bảo trì/chỉ đường/gọi. |
| E07 | Lên lịch khảo sát | Rõ | Hiện là form/record chung với ngày giờ và các trường API. Thiết kế có hero công trình, loại khảo sát, ngày/giờ/thời lượng/nội dung, reminder 3 ngày/2 ngày/1 ngày và footer xác nhận/đổi/hủy rõ ràng. |
| E08 | Báo cáo hoàn thiện OH | Rõ | Flutter hiển thị payload/report dưới dạng record chung; Stitch chia rõ A. Hố PIT, B. Các tầng, C. Điểm OH & kết luận, trạng thái đạt/khắc phục và các nút lưu/gửi/xác nhận. |
| E09 | Thực hiện bảo trì | Rõ | Màn hiện chỉ đọc lịch dịch vụ và có cảnh báo chưa có API ghi nhận. Thiết kế có check-in GPS, checklist 7 mục, kết quả/lịch tiếp theo, báo sự cố và CTA hoàn thành bị khóa theo tiến độ. |
| S01 | Dashboard Sale | Rõ | Dashboard hiện dùng summary API và shortcut chung, không có hero đề xuất AI, danh sách lịch chăm sóc hôm nay, thẻ khách quá hạn hoặc CTA “Gọi & ghi âm”/“Hồ sơ CRM” như Stitch. Bottom nav có thêm Hồ sơ so với 4 tab thiết kế. |
| S02 | Danh sách khách hàng | Rõ | Có search, danh sách và lối tạo Lead nhưng card đang render trường API chung. Thiết kế cần chip tiềm năng cao/đến lịch/quá hạn, score/nhãn trạng thái, lịch tiếp và hai action riêng trên từng khách. |
| S03 | Hợp đồng | Rõ | Đã có lọc trạng thái cơ bản và record list; thiếu card theo từng hợp đồng với giá trị, trạng thái quá hạn/đã ký, lịch ký và CTA đổi lịch/xác nhận/bàn giao như mẫu. Form lịch ký chung không có cùng bố cục. |
| S04 | Hiệu suất Sale | Rõ | Hiện là summary và danh sách record API; Stitch có hero KPI điểm AI/chuyển đổi/cuộc gọi, hai thẻ số liệu nhanh và lịch sử đánh giá/bằng chứng dạng grouped list. |
| S05 | Xác nhận ký hợp đồng | Vừa | Đã có dữ liệu hợp đồng, chọn thời điểm, chụp/tải ảnh và nút xác nhận. Khác Stitch ở segmented state trước/sau khi ký, card file ảnh/PDF có trạng thái và CTA bàn giao cố định; UI hiện render record thô và cảnh báo PDF chưa hỗ trợ. |
| S06 | Bàn giao dự án | Rõ | Hiện là danh sách request và form modal; Stitch là màn trạng thái bàn giao nhiều bước, mã kích hoạt, trạng thái chủ nhà/Admin/kỹ thuật và card hồ sơ công trình. Các màn link khách/request detail con cũng dùng record chung. |
| S07 | Tiếp nhận khách mới | Rõ | Form hiện được dựng bằng dialog action với trường xếp dọc chung. Stitch là form trang đầy đủ chia “Thông tin khách hàng” và “Nhu cầu & Công trình”, có tuổi/địa chỉ/map, select loại công trình, ngân sách/thời điểm và footer lưu/nháp. |
| S08 | Hồ sơ CRM | Rõ | Flutter hiển thị detail bằng summary fields và các nút hành động rời. Stitch có hero Lead với score, lịch hẹn, tab Tổng quan/Nhật ký/Phân tích AI/Hợp đồng, insight AI và evidence timeline trong từng tab. |
| S09 | Cuộc gọi | Rõ | Flutter có card liên hệ và một nút mở dialer native cùng cảnh báo chưa tích hợp VoIP. Stitch là giao diện cuộc gọi đang diễn ra với trạng thái, đồng hồ, consent ghi âm, mute/loa/ghi chú và nút kết thúc. |
| S10 | Chat | Rõ | Flutter trình bày cảnh báo evidence-only và form lưu hội thoại Sale; customer mode không có composer. Stitch là thread chat với incoming/outgoing bubble, file đính kèm, trạng thái gửi/lỗi, gợi ý AI và ô nhập tin cố định. |
| S11 | Phân tích hội thoại AI | Rõ | Flutter chỉ render insight API thành record và player nếu có audio. Stitch có hero điểm số, audio player, transcript gắn người nói/thời điểm, điểm thành phần, tag tiềm năng/cảm xúc và đề xuất hành động. |

## Route chưa có thiết kế Stitch riêng

Các màn/nhánh sau không có cặp `screen.png` và `code.html` riêng để đối chiếu chính xác; chúng hiện dùng chung mã thiết kế cha hoặc chưa có reference: `/bootstrap`, hộp thư `/shared/notifications` cho Sale/Kỹ thuật/Khách, chi tiết lịch khảo sát E07, `/sale/handover/link`, `/sale/handover/request/:requestId`, danh sách/chi tiết hội thoại Sale, đánh giá chăm sóc Sale, tạo yêu cầu hợp đồng, `/sale/contracts/records` và chi tiết/lên lịch yêu cầu hợp đồng. Nên bổ sung Stitch riêng hoặc ghi rõ chúng dùng biến thể của màn cha.

## Thứ tự khắc phục đề xuất

1. Thay renderer API tổng quát bằng widget nghiệp vụ cho các màn S01–S08, G01–G05, E01–E09 và A09; ưu tiên nhãn tiếng Việt, metric có ý nghĩa và CTA đúng vai trò.
2. Hoàn thiện những màn Admin đang chỉ đọc A09/A10 và các trạng thái thiếu ở C02/G04/E09/S09/S10/S11 sau khi API nền có hỗ trợ.
3. Đồng bộ bottom navigation với Stitch: Sale và Customer bỏ tab Hồ sơ khỏi thanh chính; Engineer đổi thành Lịch trình/Công trình/Lắp đặt/Bảo trì; giữ hồ sơ ở menu/profile riêng.
4. Chỉnh các màn đã gần thiết kế A01/A03/A05/A07/A08/S05 theo đúng bộ lọc, CTA, card trạng thái và footer cố định trong PNG.
5. Tạo thiết kế riêng cho các route con ở mục trên, sau đó kiểm thử lại trên viewport Android 360dp và viewport thiết kế 390px để xác nhận responsive.
