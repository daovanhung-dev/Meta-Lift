# META LIFT — Đặc tả Activity Diagram (AC)

**Phiên bản:** 1.0 · **Ngày:** 03/12/2026  
**Tệp biểu đồ:** `MetaLift_ActivityDiagram_v1.0.drawio`  
**Trạng thái:** Bản thiết kế nghiệp vụ để rà soát, chưa được khách hàng phê duyệt.

## 1. Nguồn và phạm vi

- `bd.txt`: Roadmap gốc, các mục A–G (mục Bảo trì đánh chữ D lần 2, chuẩn hóa thành F như UC).
- `MetaLift_UseCase_v1.0(1).drawio`: 9 trang biểu đồ UC; đã đọc cấu trúc XML, tác nhân, UC và quan hệ.
- `MetaLift_UseCase_v1.0(1).md`: đặc tả 36 UC, 15 quy tắc BR và ma trận truy vết BD.

BD là nguồn nghiệp vụ chính; UC là cơ sở truy vết. Yêu cầu “đọc kỹ BD, Biểu đồ AC” được hiểu là đọc BD và bộ **UC** đính kèm để thiết kế **AC (Activity Diagram)** mới, vì hai file gửi là Use Case V1.0. Không có AC cũ trong các tệp đính kèm.

AC mô tả luồng công việc, trách nhiệm, quyết định, vòng lặp và luồng độc lập; không thay thế UC, Sequence Diagram, ERD hoặc đặc tả kỹ thuật. Bốn tác nhân nghiệp vụ giữ nguyên: Sale, Admin, Kỹ thuật, Khách hàng. Hệ thống/AI là swimlane xử lý nội bộ, không phải tác nhân mới.

## 2. Cách đọc và mở biểu đồ

Mở [diagrams.net](https://app.diagrams.net/) → File → Open From → Device → chọn file `.drawio`. Có 10 tab, toàn bộ hình và đường nối chỉnh sửa được. Các đường rẽ nhánh mang điều kiện trong ngoặc vuông.

| Ký hiệu | Ý nghĩa |
|---|---|
| ● | Initial node — bắt đầu phạm vi luồng |
| ◎ | Activity final — kết thúc phạm vi hoạt động đang mô tả |
| × trong vòng tròn | Flow final — kết thúc một nhánh, không hủy các nhánh khác |
| Hình chữ nhật bo góc | Action — hành động, ghi mã AC và UC tương ứng |
| Hình thoi có câu hỏi | Decision — chọn một nhánh theo điều kiện |
| Hình thoi nhỏ trống | Merge — hợp nhất luồng thay thế, không đồng bộ |
| Thanh đen | Fork — tách thành các luồng độc lập có thể chạy đồng thời |
| Hộp nét đứt | Mốc phạm vi hoặc tham chiếu trang khác (không phải action UML chuẩn) |
| Swimlane | Vai trò/thành phần chịu trách nhiệm; màu nhất quán theo vai trò |

Các mã `AC-xx.yy` định danh hành động trên trang xx; mã `B01` trong biểu đồ là `UC-B01` trong UC gốc. Trang 01 là tổng quan phân cấp, không phải chuỗi bắt buộc duy nhất của toàn hệ thống. Các điểm kết thúc trên trang là kết thúc phạm vi mô tả, không đồng nghĩa xóa/đóng dự án.

## 3. Danh mục biểu đồ

| Trang | Tên | Phạm vi BD | Điều kiện đầu vào | Kết quả / chuyển tiếp |
|---|---|---|---|---|
| AC-01 | Tổng quan | A–G | Có data khách; hệ thống hoạt động. | Kết thúc phạm vi mô tả từng luồng, không đồng nghĩa kết thúc bảo trì hoặc vận hành AI. |
| AC-02 | Tiếp nhận và chăm sóc | A; B.1–B.4 | Data được nhân sự cung cấp; nếu quay lại từ AC-03 thì dùng hồ sơ hiện có. | Có kế hoạch ký → AC-03; nếu chưa có, tiếp tục chăm sóc. |
| AC-03 | Ký hợp đồng | B.5 | Có kế hoạch ký từ AC-02. | Ký thành công + có ảnh + nhật ký được lưu → AC-04; chưa ký → AC-02. |
| AC-04 | Bàn giao dự án | C.1–C.2; C.4 | Hợp đồng đã ký và xác nhận (AC-03). | Đã phân công kỹ thuật → AC-05; Sale tiếp tục hỗ trợ trong AC-06. |
| AC-05 | Khảo sát ban đầu | C.3; C.4; C.6 | Dự án đã được Admin phân công (AC-04). | Lịch làm hố pit được ghi nhận → AC-07. |
| AC-06 | Kết nối khách với kỹ thuật | C.4–C.5 | Đã chuyển yêu cầu; thông tin kỹ thuật xuất hiện khi được phân công. | Khách liên hệ được kỹ thuật → kết thúc hỗ trợ bàn giao của Sale. |
| AC-07 | Khảo sát và xây dựng đến OH | D.1–D.4 | Có lịch hố pit / lịch kiểm tra đã hẹn. | OH hoàn thiện, báo cáo xây dựng hoàn thành → AC-08. |
| AC-08 | Lắp đặt | E.1–E.3 | Đã hoàn thiện xây dựng đến OH. | Trạng thái hoàn thành lắp đặt được ghi nhận. |
| AC-09 | Bảo trì và bảo hành | D lần 2 (Bảo trì) | Có lịch bảo trì/bảo hành; nguồn lịch chưa xác định. | Kết thúc chuỗi nhắc, không phải xác nhận đã bảo hành. |
| AC-10 | Điều hành với trợ lý AI | G | Hệ thống đang hoạt động. | Không có điểm kết thúc vận hành được BD mô tả; lặp rà soát. |

## 4. Đặc tả từng Activity Diagram

### 4.1 — AC-01: Tổng quan

**Đầu vào:** Có data khách; hệ thống hoạt động.

**Luồng:** Luồng dự án: tiếp nhận/chăm sóc → ký; chưa ký quay về chăm sóc; đã ký thì bàn giao, khảo sát, xây dựng, lắp đặt. Bảo trì chỉ kích hoạt khi có lịch. AI điều hành độc lập với vòng đời một dự án. AC-06 là luồng hỗ trợ trong thời gian bàn giao, không tạo điều kiện bắt buộc để khảo sát.

**Đầu ra:** Kết thúc phạm vi mô tả từng luồng, không đồng nghĩa kết thúc bảo trì hoặc vận hành AI.

**Lưu ý:** AC-06 chạy trong giai đoạn bàn giao; AC-10 độc lập, không chờ dự án hoàn thành. AC-09 chỉ kích hoạt khi có lịch bảo trì/bảo hành, không hàm ý lịch tự sinh sau lắp đặt.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-01.01 | Vòng đời dự án | AC-02 · Tiếp nhận và chăm sóc Đến khi có kế hoạch ký | A01, B01–B09 |
| AC-01.02 | Vòng đời dự án | AC-03 · Ký hợp đồng | B03–B05 |
| AC-01.03 | Vòng đời dự án | AC-04 / 05 · Bàn giao, khảo sát ban đầu | C01–C11 |
| AC-01.04 | Vòng đời dự án | AC-07 · Xây dựng đến OH | D01–D08 |
| AC-01.05 | Vòng đời dự án | AC-08 · Lắp đặt | E01–E04 |
| AC-01.06 | Điều hành AI | AC-10 · AI rà soát và chờ chỉ thị Admin | G01–G02 |
| AC-01.07 | Nhắc lịch dịch vụ | AC-09 · Nhắc lịch dịch vụ | F01 |

**Điều kiện rẽ nhánh:**
- [Có]: Đã ký và xác nhận? → bàn giao và khảo sát.
- [Chưa ký]: Đã ký và xác nhận? → điểm hợp nhất / lặp lại.

### 4.2 — AC-02: Tiếp nhận và chăm sóc

**Đầu vào:** Data được nhân sự cung cấp; nếu quay lại từ AC-03 thì dùng hồ sơ hiện có.

**Luồng:** Tiếp nhận hồ sơ mới, hoặc dùng hồ sơ hiện có nếu quay lại từ AC-03; gọi/nhắn tin → lưu bằng chứng → đánh giá chăm sóc → phân loại tiềm năng → phân tích cảm xúc/gợi ý → thông báo Sale. Nếu chưa có kế hoạch ký, quay về chăm sóc; nếu có, sang AC-03. Không quy định xử lý AI phải chạy tuần tự hoặc đồng bộ.

**Đầu ra:** Có kế hoạch ký → AC-03; nếu chưa có, tiếp tục chăm sóc.

**Lưu ý:** Hồ sơ: SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu. Ba phân tích có thể xử lý sau khi lưu, thứ tự vẽ chỉ để dễ đọc; cơ chế thu thập/chấm điểm chưa chốt.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-02.01 | Sale | Tiếp nhận data khách hàng | A01 |
| AC-02.02 | Sale | Gọi điện hoặc nhắn tin chăm sóc khách hàng | B01 |
| AC-02.03 | Hệ thống / AI | Lưu cuộc trò chuyện làm bằng chứng | B02 |
| AC-02.04 | Hệ thống / AI | Đánh giá chăm sóc, chấm điểm có minh chứng | B06 |
| AC-02.05 | Hệ thống / AI | Tự phân loại tiềm năng khách hàng | B07 |
| AC-02.06 | Hệ thống / AI | Phân tích cảm xúc và đề xuất cách tiếp cận | B08 |
| AC-02.07 | Hệ thống / AI | Thông báo tình trạng khách và gợi ý tiếp cận | B09 |
| AC-02.08 | Sale | Nhận thông báo và gợi ý chăm sóc | B09 |

**Điều kiện rẽ nhánh:**
- [Có → AC-03]: Có kế hoạch ký? → kết thúc phạm vi luồng.
- [Chưa]: Có kế hoạch ký? → điểm hợp nhất / lặp lại.

### 4.3 — AC-03: Ký hợp đồng

**Đầu vào:** Có kế hoạch ký từ AC-02.

**Luồng:** Sale nhập ngày đến ký. Nếu chưa ký thực tế, quay lại AC-02 (cách diễn giải từ UC). Nếu đã ký, ảnh chụp lúc ký phải được cung cấp khi xác nhận. Hệ thống lưu nhật ký có ngày ký, xác nhận và ảnh. Chỉ sau đó sang AC-04.

**Đầu ra:** Ký thành công + có ảnh + nhật ký được lưu → AC-04; chưa ký → AC-02.

**Lưu ý:** Nhánh chưa ký quay lại chăm sóc là diễn giải của UC V1.0; BD chưa quy định hủy, dời lịch hay ký thất bại. Ảnh phải chụp lúc ký; không xác nhận khi thiếu ảnh.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-03.01 | Sale | Nhập ngày đến ký hợp đồng | B03 |
| AC-03.02 | Sale | Đến ngày ký và thực hiện ký | B04 |
| AC-03.03 | Sale | Chụp ảnh khi ký làm minh chứng | B05 |
| AC-03.04 | Sale | Xác nhận đã ký, cung cấp ảnh minh chứng | B04, B05 |
| AC-03.05 | Hệ thống Meta Lift | Lưu nhật ký hợp đồng: ngày ký, xác nhận, ảnh | B04, B05 |

**Điều kiện rẽ nhánh:**
- [Chưa]: Đã ký thực tế? → quay lại AC-02.
- [Đã ký]: Đã ký thực tế? → chụp ảnh lúc ký.

### 4.4 — AC-04: Bàn giao dự án

**Đầu vào:** Hợp đồng đã ký và xác nhận (AC-03).

**Luồng:** Sale hỗ trợ khách đăng ký; hệ thống liên kết tài khoản với dự án; Sale gửi hồ sơ chủ nhà chi tiết cho Admin; Admin phân công kỹ thuật. Kỹ thuật nhận yêu cầu đã phân công. Không có bước duyệt riêng trong BD.

**Đầu ra:** Đã phân công kỹ thuật → AC-05; Sale tiếp tục hỗ trợ trong AC-06.

**Lưu ý:** BD chưa quy định người tạo hồ sơ dự án, bước duyệt độc lập hay danh sách trường bắt buộc của chủ nhà. Sale phải hỗ trợ cho đến khi khách liên hệ được kỹ thuật (AC-06).

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-04.01 | Sale | Hỗ trợ tải app, đăng ký nhận dự án | C01 |
| AC-04.02 | Khách hàng | Đăng ký tài khoản nhận dự án | C01 |
| AC-04.03 | Hệ thống Meta Lift | Liên kết tài khoản khách với dự án | C01 |
| AC-04.04 | Sale | Điền thông tin chi tiết chủ nhà và gửi yêu cầu cho Admin | C02 |
| AC-04.05 | Admin | Nhận yêu cầu và phân công kỹ thuật | C03 |
| AC-04.06 | Hệ thống Meta Lift | Chuyển yêu cầu dự án đã phân công cho kỹ thuật | C03, C05 |

**Điều kiện rẽ nhánh:**
- Không có quyết định rẽ nhánh trong phạm vi này.

### 4.5 — AC-05: Khảo sát ban đầu

**Đầu vào:** Dự án đã được Admin phân công (AC-04).

**Luồng:** Kỹ thuật lên lịch khảo sát; hệ thống thông báo Sale và chủ nhà. Sau gửi, ba nhánh tách độc lập: Sale nhận thông báo, khách nhận thông báo, kỹ thuật đến khảo sát theo lịch rồi đo đạc, cập nhật và lập lịch hố pit. Hai nhánh nhận thông báo không chặn khảo sát; flow final kết thúc từng nhánh.

**Đầu ra:** Lịch làm hố pit được ghi nhận → AC-07.

**Lưu ý:** Hai bên nhận thông báo độc lập; kỹ thuật không phải đợi Sale/khách xác nhận đã đọc mới khảo sát. AC-06 kết nối khách với kỹ thuật diễn ra trong giai đoạn bàn giao, không phải cổng chặn khảo sát.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-05.01 | Kỹ thuật | Nhận dự án và lên lịch khảo sát | C05 |
| AC-05.02 | Hệ thống Meta Lift | Gửi thông báo khảo sát cho Sale và chủ nhà | C06 |
| AC-05.03 | Sale | Nhận thông báo khảo sát | C06 |
| AC-05.04 | Khách hàng | Nhận thông báo khảo sát | C06 |
| AC-05.05 | Kỹ thuật | Đến ngày: khảo sát và đo đạc công trình | C10 |
| AC-05.06 | Kỹ thuật | Cập nhật thông tin và khai báo hiện trạng | C10 |
| AC-05.07 | Kỹ thuật | Lên lịch làm hố pit | C11 |

**Điều kiện rẽ nhánh:**
- Không có quyết định rẽ nhánh trong phạm vi này.

### 4.6 — AC-06: Kết nối khách với kỹ thuật

**Đầu vào:** Đã chuyển yêu cầu; thông tin kỹ thuật xuất hiện khi được phân công.

**Luồng:** Sale theo dõi hỗ trợ; khi thông tin kỹ thuật có trên app, khách xem và chủ động liên hệ. Nếu gọi qua app và sử dụng tính năng ghi âm, hệ thống ghi âm; nếu không, bỏ qua. Hai nhánh hợp nhất trước khi xét liên hệ thành công. Nếu chưa liên hệ được, Sale tiếp tục hỗ trợ. Nếu đã liên hệ được, kết thúc hỗ trợ bàn giao. Không buộc khách liên hệ trước ngày khảo sát.

**Đầu ra:** Khách liên hệ được kỹ thuật → kết thúc hỗ trợ bàn giao của Sale.

**Lưu ý:** Ghi âm là khả năng khi gọi qua app và sử dụng tính năng này; cơ chế đồng ý, lưu trữ và pháp lý chưa chốt. Cách xác nhận liên hệ thành công chưa được BD quy định. Không chặn AC-05/07.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-06.01 | Sale | Theo dõi và hỗ trợ khách trong bàn giao | C04 |
| AC-06.02 | Khách hàng | Xem thông tin kỹ thuật phụ trách trên app | C07 |
| AC-06.03 | Khách hàng | Chủ động liên hệ kỹ thuật | C08 |
| AC-06.04 | Hệ thống Meta Lift | Ghi âm cuộc gọi qua app | C09 |
| AC-06.05 | Sale | Kết thúc trách nhiệm hỗ trợ bàn giao | C04 |

**Điều kiện rẽ nhánh:**
- [Có]: Gọi qua app và sử dụng ghi âm? → ghi âm hoặc tiếp nhận chỉ thị (tùy trang).
- [Không]: Gọi qua app và sử dụng ghi âm? → hợp nhất nhánh.
- [Chưa]: Đã liên hệ được kỹ thuật? → điểm hợp nhất / lặp lại.
- [Có]: Đã liên hệ được kỹ thuật? → kết thúc hỗ trợ bàn giao.

### 4.7 — AC-07: Khảo sát và xây dựng đến OH

**Đầu vào:** Có lịch hố pit / lịch kiểm tra đã hẹn.

**Luồng:** Có lịch → nhắc 3 ngày, mỗi ngày một lần → đến lịch kiểm tra → vị trí/chỉ đường → xác minh GPS → khảo sát, đo đạc và cập nhật. Sau mỗi buổi, tách nhánh khách đánh giá và nhánh kỹ thuật tiếp tục; không chờ đánh giá để chuyển mốc. Chưa hoàn thiện OH: kỹ thuật hẹn lịch tiếp theo và lặp lại từ chuỗi nhắc. Đã hoàn thiện OH: hoàn thành báo cáo xây dựng. Nhánh đánh giá kết thúc bằng flow final; luồng kỹ thuật kết thúc độc lập.

**Đầu ra:** OH hoàn thiện, báo cáo xây dựng hoàn thành → AC-08.

**Lưu ý:** Nhắc 3 ngày, 1 lần/ngày; BD chưa xác định mốc bắt đầu. Đánh giá khách là luồng sau từng buổi, không làm điều kiện chặn tiến độ. Xử lý GPS sai/mất tín hiệu chưa chốt.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-07.01 | Hệ thống Meta Lift | Chờ đến ngày nhắc trong chuỗi 3 ngày | D01 |
| AC-07.02 | Hệ thống Meta Lift | Gửi một thông báo nhắc lịch trong ngày | D01 |
| AC-07.03 | Kỹ thuật | Nhận nhắc lịch kiểm tra | D01 |
| AC-07.04 | Kỹ thuật | Đến lịch: xem vị trí, chỉ đường tới công trình | D05 |
| AC-07.05 | Hệ thống Meta Lift | Xác minh vị trí đến đúng công trình | D03 |
| AC-07.06 | Kỹ thuật | Khảo sát và đo đạc công trình | D02 |
| AC-07.07 | Kỹ thuật | Cập nhật số đo và hiện trạng | D04 |
| AC-07.08 | Khách hàng | Nhận xét thái độ làm việc theo mức độ hài lòng | D07 |
| AC-07.09 | Kỹ thuật | Hẹn ngày kiểm tra tiếp theo | D06 |
| AC-07.10 | Kỹ thuật | Hoàn thành báo cáo quá trình xây dựng tại OH | D08 |

**Điều kiện rẽ nhánh:**
- [Còn]: Còn ngày nhắc? → điểm hợp nhất / lặp lại.
- [Hết chuỗi]: Còn ngày nhắc? → đến lịch kiểm tra.
- [Chưa]: Đã hoàn thiện OH? → hẹn lần kiểm tra tiếp.
- [Đã hoàn thiện]: Đã hoàn thiện OH? → hoàn thành báo cáo OH.

### 4.8 — AC-08: Lắp đặt

**Đầu vào:** Đã hoàn thiện xây dựng đến OH.

**Luồng:** Kỹ thuật và khách thỏa thuận thời gian. Kỹ thuật theo dõi dự án và hoàn thành checklist mốc. Nếu chưa đủ checklist, tiếp tục hoàn thành; đủ thì xác nhận mốc. Nếu chưa hoàn thiện lắp đặt thực tế, tiếp tục theo dõi/mốc kế tiếp; nếu đã hoàn thiện, kỹ thuật chốt vào hệ thống. Bước kiểm tra đủ checklist là điều kiện nghiệp vụ nội bộ, không phải tiêu chí chi tiết mới.

**Đầu ra:** Trạng thái hoàn thành lắp đặt được ghi nhận.

**Lưu ý:** Thời gian lắp đặt theo thỏa thuận kỹ thuật–khách hàng. Checklist hố xây, hố kính… chưa có danh mục chi tiết; không tự bổ sung điều kiện nghiệm thu hay chữ ký khách.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-08.01 | Kỹ thuật | Thống nhất thời gian lắp đặt với khách | E01 |
| AC-08.02 | Khách hàng | Thỏa thuận thời gian lắp đặt với kỹ thuật | E01 |
| AC-08.03 | Kỹ thuật | Theo dõi sát tiến độ lắp đặt dự án | E01 |
| AC-08.04 | Kỹ thuật | Hoàn thành các chỉ mục checklist của mốc | E03 |
| AC-08.05 | Kỹ thuật | Xác nhận hoàn thành mốc | E02 |
| AC-08.06 | Kỹ thuật | Chốt hoàn thành lắp đặt vào hệ thống | E04 |

**Điều kiện rẽ nhánh:**
- [Chưa]: Đủ checklist? → hợp nhất trước khi hoàn thành checklist.
- [Đủ]: Đủ checklist? → xác nhận mốc.
- [Chưa]: Lắp đặt đã hoàn thiện? → điểm hợp nhất / lặp lại.
- [Đã hoàn thiện]: Lắp đặt đã hoàn thiện? → chốt lắp đặt.

### 4.9 — AC-09: Bảo trì và bảo hành

**Đầu vào:** Có lịch bảo trì/bảo hành; nguồn lịch chưa xác định.

**Luồng:** Với lịch dịch vụ ngày D đã tồn tại, hệ thống chờ ngày nhắc, gửi một thông báo, kỹ thuật nhận. Nếu còn ngày trong chuỗi, lặp lại; khi hết, kết thúc chuỗi nhắc. D−3 đến D−1 là cách biểu diễn đề xuất; chưa khẳng định việc gửi thêm ngày D.

**Đầu ra:** Kết thúc chuỗi nhắc, không phải xác nhận đã bảo hành.

**Lưu ý:** Mô hình minh họa 3 lần nhắc D−3, D−2, D−1 (D là ngày dịch vụ). BD chưa quy định giờ gửi, có nhắc ngày D hay không, hoặc quy trình thực hiện/hoàn tất dịch vụ.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-09.01 | Hệ thống Meta Lift | Chờ đến ngày nhắc trước lịch dịch vụ | F01 |
| AC-09.02 | Hệ thống Meta Lift | Gửi thông báo nhắc bảo trì/bảo hành | F01 |
| AC-09.03 | Kỹ thuật | Nhận nhắc lịch dịch vụ | F01 |

**Điều kiện rẽ nhánh:**
- [Còn]: Còn ngày nhắc? → điểm hợp nhất / lặp lại.
- [Hết]: Còn ngày nhắc? → kết thúc phạm vi luồng.

### 4.10 — AC-10: Điều hành với trợ lý AI

**Đầu vào:** Hệ thống đang hoạt động.

**Luồng:** AI rà soát liên tục. Nếu chưa có tình hình cần chỉ thị, tiếp tục rà soát. Nếu cần, gửi thông báo/yêu cầu và chờ Admin; Admin đưa chỉ thị. Hệ thống nhận chỉ thị; hành động tiếp theo chưa được BD xác định. Mũi tên quay về rà soát thể hiện hoạt động liên tục, không ngụ ý AI tự thực hiện chỉ thị.

**Đầu ra:** Không có điểm kết thúc vận hành được BD mô tả; lặp rà soát.

**Lưu ý:** AI là thành phần nội bộ, không phải tác nhân thứ năm. Việc xử lý sau chỉ thị, quyền hạn, thời hạn chờ và tần suất rà soát chưa được BD xác định. Không mô tả AI tự thực thi hành động.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-10.01 | Hệ thống / AI | Rà soát và quét tình hình liên tục | G01 |
| AC-10.02 | Hệ thống / AI | Thông báo, hỏi và chờ chỉ thị Admin | G01 |
| AC-10.03 | Admin | Nhận thông báo và yêu cầu chỉ thị | G01 |
| AC-10.04 | Admin | Đưa chỉ thị cho trợ lý AI | G02 |
| AC-10.05 | Hệ thống / AI | Nhận chỉ thị; xử lý sau đó chưa được BD xác định | G02 |

**Điều kiện rẽ nhánh:**
- [Không]: Cần chỉ thị Admin? → điểm hợp nhất / lặp lại.
- [Có]: Cần chỉ thị Admin? → thông báo và hỏi chỉ thị.
- [Tiếp tục rà soát]: record → điểm hợp nhất / lặp lại.

## 5. Ma trận truy vết toàn bộ 36 UC

| UC | Tên Use Case gốc | Hành động AC chi tiết |
|---|---|---|
| UC-A01 | Tiếp nhận data khách hàng | AC-02.01 |
| UC-B01 | Chăm sóc khách hàng | AC-02.02 |
| UC-B02 | Lưu cuộc trò chuyện | AC-02.03 |
| UC-B03 | Lập lịch ký hợp đồng | AC-03.01 |
| UC-B04 | Xác nhận đã ký hợp đồng | AC-03.02, AC-03.04, AC-03.05 |
| UC-B05 | Lưu ảnh minh chứng ký | AC-03.03, AC-03.04, AC-03.05 |
| UC-B06 | Đánh giá chăm sóc và chấm điểm | AC-02.04 |
| UC-B07 | Phân loại tiềm năng khách hàng | AC-02.05 |
| UC-B08 | Phân tích cảm xúc và đề xuất tiếp cận | AC-02.06 |
| UC-B09 | Nhận thông báo và gợi ý chăm sóc | AC-02.07, AC-02.08 |
| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | AC-04.01, AC-04.02, AC-04.03 |
| UC-C02 | Gửi yêu cầu dự án cho Admin | AC-04.04 |
| UC-C03 | Phân công kỹ thuật | AC-04.05, AC-04.06 |
| UC-C04 | Theo dõi và hỗ trợ bàn giao | AC-06.01, AC-06.05 |
| UC-C05 | Nhận dự án và lên lịch khảo sát | AC-04.06, AC-05.01 |
| UC-C06 | Nhận thông báo khảo sát | AC-05.02, AC-05.03, AC-05.04 |
| UC-C07 | Xem thông tin kỹ thuật | AC-06.02 |
| UC-C08 | Liên hệ kỹ thuật | AC-06.03 |
| UC-C09 | Ghi âm cuộc gọi qua app | AC-06.04 |
| UC-C10 | Ghi nhận khảo sát ban đầu | AC-05.05, AC-05.06 |
| UC-C11 | Lên lịch làm hố pit | AC-05.07 |
| UC-D01 | Nhận nhắc lịch kiểm tra | AC-07.01, AC-07.02, AC-07.03 |
| UC-D02 | Kiểm tra công trình | AC-07.06 |
| UC-D03 | Xác minh vị trí tại công trình | AC-07.05 |
| UC-D04 | Cập nhật số đo và hiện trạng | AC-07.07 |
| UC-D05 | Xem vị trí và chỉ đường | AC-07.04 |
| UC-D06 | Hẹn lịch kiểm tra tiếp theo | AC-07.09 |
| UC-D07 | Đánh giá buổi làm việc của kỹ thuật | AC-07.08 |
| UC-D08 | Hoàn thành báo cáo xây dựng tại OH | AC-07.10 |
| UC-E01 | Theo dõi tiến độ lắp đặt | AC-08.01, AC-08.02, AC-08.03 |
| UC-E02 | Xác nhận hoàn thành mốc lắp đặt | AC-08.05 |
| UC-E03 | Hoàn thành checklist kỹ thuật | AC-08.04 |
| UC-E04 | Chốt hoàn thành lắp đặt | AC-08.06 |
| UC-F01 | Nhận nhắc lịch bảo trì/bảo hành | AC-09.01, AC-09.02, AC-09.03 |
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03 |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | AC-10.04, AC-10.05 |

Trang 01 chỉ tổng quan nên không dùng để chứng minh độ phủ UC. Các UC có thể xuất hiện ở nhiều hành động hoặc nhiều swimlane khi thể hiện sự tương tác.

## 6. Ma trận đối chiếu BD và quy tắc BR

| BD | BR theo UC V1.0 | Trang AC | Nội dung đã mô hình hóa |
|---|---|---|---|
| 0 | — | 01–10 | Bốn vai trò; hệ thống/AI là thành phần nội bộ |
| A | BR-01 | 02 | Data và sáu trường thông tin |
| B.1 | BR-02 | 02 | Gọi/nhắn tin, lưu cuộc trò chuyện, đánh giá/chấm điểm |
| B.2 | BR-03 | 02 | Tự phân loại tiềm năng |
| B.3 | BR-03 | 02 | Cảm xúc, gợi ý tiếp cận, thông báo Sale |
| B.4 | BR-02 | 02 | Đánh giá có bằng chứng |
| B.5 | BR-04 | 03 | Ngày ký, xác nhận và ảnh chụp khi ký |
| C.1 | BR-05 | 04 | Đăng ký nhận dự án, hồ sơ chủ nhà |
| C.2 | BR-05 | 04 | Admin phân công kỹ thuật |
| C.3 | BR-06 | 05 | Nhận dự án, lên lịch |
| C.4 | BR-06 | 04–06 | Thông báo hai bên, Sale hỗ trợ đến khi liên hệ được |
| C.5 | BR-07 | 06 | Xem thông tin, liên hệ, ghi âm có điều kiện |
| C.6 | — | 05 | Đo đạc, cập nhật, hiện trạng và lịch hố pit |
| D.1 | BR-08 | 07 | Nhắc 3 ngày, mỗi ngày một lần |
| D.2 | BR-09, BR-10 | 07 | Chỉ đường, định vị, đo đạc, đánh giá và hẹn lịch |
| D.3 | BR-11 | 07 | Vòng lặp đến OH |
| D.4 | BR-11 | 07 | Báo cáo OH |
| E.1 | BR-12 | 08 | Thỏa thuận thời gian, theo dõi tiến độ |
| E.2 | BR-12 | 08 | Checklist bắt buộc theo mốc |
| E.3 | BR-13 | 08 | Chốt hoàn thành lắp đặt |
| D lần 2 (F) | BR-14 | 09 | Nhắc bảo trì/bảo hành trước 3 ngày |
| G | BR-15 | 10 | Rà soát liên tục, thông báo, hỏi và chờ chỉ thị |

## 7. Các quyết định mô hình hóa và điểm cần xác nhận

| Mã | Điểm cần xác nhận | Cách thể hiện trong AC |
|---|---|---|
| Q01 | Nhân sự nào nhập data, nguồn data và quyền giao Sale? | Bắt đầu từ data đã được cung cấp, không thêm vai trò ngoài BD. |
| Q02 | Cơ chế thu thập điện thoại, Zalo, tin nhắn; thông báo/đồng ý và lưu trữ? | Chỉ mô tả hành vi nghiệp vụ; không khẳng định khả thi kỹ thuật hoặc mặc định ghi âm. |
| Q03 | Thang điểm, mức tiềm năng, cảm xúc, ngưỡng đánh giá? | Dùng hành động phân tích tổng quát, không tự đặt ngưỡng. Thứ tự các phân tích chỉ là cách trình bày. |
| Q04 | Ký thất bại, hủy hoặc đổi lịch? | Quay về chăm sóc khi chưa ký theo UC V1.0; chưa có luồng hủy/dời lịch. |
| Q05 | Tạo hồ sơ dự án, điều kiện liên kết tài khoản và trường bắt buộc của chủ nhà? | Mô tả liên kết và gửi hồ sơ theo BD, không thêm bước phê duyệt. |
| Q06 | Cơ chế xác nhận khách liên hệ được kỹ thuật? | Quyết định nghiệp vụ, không giả định tự động phát hiện. |
| Q07 | Mốc bắt đầu chuỗi nhắc khảo sát, giờ gửi và xử lý đổi lịch? | Vòng lặp 3 ngày một lần/ngày, không ấn định ngày tương đối. |
| Q08 | GPS không hợp lệ/mất tín hiệu, xử lý ngoại lệ? | Xác minh vị trí trên luồng chính; chưa có nhánh lỗi được duyệt. |
| Q09 | Thang hài lòng và việc khách không đánh giá? | Nhánh phản hồi độc lập; không buộc đánh giá mới được tiếp tục xây dựng. |
| Q10 | Checklist chi tiết, mẫu báo cáo OH và nghiệm thu? | Chỉ dùng yêu cầu đủ checklist và hoàn thành OH; chưa thêm tiêu chí. |
| Q11 | Bảo trì hay bảo hành, nguồn lịch, chu kỳ và nhắc ngày D? | Đề xuất D−3, D−2, D−1; chưa đặc tả việc hoàn thành dịch vụ. |
| Q12 | Tần suất AI, phân loại tình huống, quyền và hành động sau chỉ thị? | AI hỏi và chờ; không mô tả tự động thực thi. Tiếp tục vòng rà soát chỉ là diễn giải hoạt động liên tục. |
| Q13 | Xử lý lỗi, hủy quy trình, timeout, RBAC, bảo mật? | Chưa được BD mô tả; để đặc tả sau. |

## 8. Kiểm tra bàn giao

- Đọc BD, đặc tả Markdown và XML UC đính kèm; đối chiếu 36 UC duy nhất.
- Kiểm tra đủ 10 trang và liên kết giữa các nút trong XML.
- Kiểm tra ma trận truy vết từ các mã UC trên hành động chi tiết (không tính trang tổng quan).
- Kiểm tra hình/nút không chồng lấn và phạm vi trang bằng tọa độ; file chưa được mở thử bằng ứng dụng diagrams.net.
- Bản AC không thay đổi BD hoặc UC nguồn. Các quyết định mô hình hóa và phần chưa xác định cần khách hàng xác nhận trước khi triển khai.
