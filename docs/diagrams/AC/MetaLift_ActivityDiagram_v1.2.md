# META LIFT — Đặc tả Activity Diagram

> **V1.2 là bản ứng viên rà soát.** Mô hình dưới đây kế thừa V1.1. Mọi chi tiết gắn với Q01–Q13 hoặc decision record không có trong checkout đều chưa được xác minh và không được phê duyệt bởi bản sao này. Xem [OI-QA-001](../../governance/OpenIssues.md#oi-qa-001) và [Readiness Matrix](../../governance/ReadinessMatrix.md).

**DocID:** ML-AC-01 · **Phiên bản:** 1.2 ứng viên rà soát · **Nguồn mô hình:** V1.1 inherited; provenance review pending
**Ngày cập nhật:** 2026-12-26 · **Phạm vi:** Thiết kế logic
**Nguồn BD:** [Basic Design V1.2 candidate](../../business/BasicDesign.md), dựa trên nguồn chính thức [docs/bd/0.bd.md](../../bd/0.bd.md). Không tìm thấy bd.txt.
**Biểu đồ đi kèm:** [MetaLift_ActivityDiagram_v1.2.drawio](MetaLift_ActivityDiagram_v1.2.drawio)
**Tình trạng:** Ứng viên rà soát; chưa được phê duyệt phát hành.  
**Theo dõi:** [DecisionLog](../../governance/DecisionLog.md) · [OpenIssues](../../governance/OpenIssues.md) · [ReadinessMatrix](../../governance/ReadinessMatrix.md).

## 1. Nguồn và phạm vi

- Nguồn nghiệp vụ duy nhất: [docs/bd/0.bd.md](../../bd/0.bd.md). Không tìm thấy bd.txt để so sánh.
- Use Case tham chiếu: ML-UC-01 V1.1 trong thư mục UC.
- AC mô tả luồng, trách nhiệm, quyết định và nhánh độc lập; không thay thế UC, SD, CD, ERD hoặc đặc tả kỹ thuật.

Bốn tác nhân nghiệp vụ giữ nguyên. Hệ thống/AI là swimlane nội bộ, không phải tác nhân mới.

## 2. Quy ước biểu đồ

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
| AC-01 | Tổng quan | A–G | Có dữ liệu khách; hệ thống hoạt động. | Kết thúc phạm vi mô tả từng luồng, không đồng nghĩa kết thúc bảo trì hoặc vận hành AI. |
| AC-02 | Tiếp nhận và chăm sóc | A; B.1–B.4 | dữ liệu được nhân sự cung cấp; nếu quay lại từ AC-03 thì dùng hồ sơ hiện có. | Có kế hoạch ký → AC-03; nếu chưa có, tiếp tục chăm sóc. |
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

**Đầu vào:** Có dữ liệu khách; hệ thống hoạt động.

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

**Đầu vào:** dữ liệu được nhân sự cung cấp; nếu quay lại từ AC-03 thì dùng hồ sơ hiện có.

**Luồng:** Gọi/nhắn tin và lưu bằng chứng. Sau khi lưu, đánh giá chăm sóc, phân tích khách và quyết định Sale là các nhánh độc lập. Potential và sentiment là hai đầu ra CustomerInsight; thông báo chỉ sau khi insight được ghi. Sale không phải chờ phân tích.

**Đầu ra:** Có kế hoạch ký → AC-03; nếu chưa có, tiếp tục chăm sóc.

**Lưu ý:** Hồ sơ gồm các trường BD-A. V1.1 ghi Q03 đã được duyệt nhưng nguồn xác nhận không có trong checkout; trạng thái đang chờ xác minh tại OI-Q03 theo [issue OI-Q03](../../governance/OpenIssues.md#oi-q03). Cơ chế thu thập và kiểm chứng khi vận hành thực tế theo Q02 vẫn mở.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-02.01 | Sale | Tiếp nhận dữ liệu khách hàng | A01 |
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

**Đầu vào:** Sau khi chốt khách, Sale gửi Admin yêu cầu tạo hợp đồng kèm tên, tuổi, CCCD, địa chỉ và tên dịch vụ. Sale chờ Admin duyệt; chỉ tiếp tục lập lịch ký sau khi được duyệt (Q05).

**Luồng:** Sau khi Admin duyệt yêu cầu tạo hợp đồng, Sale nhập ngày đến ký. Nếu chưa ký thực tế, quay lại AC-02. Nếu đã ký, ảnh chụp lúc ký phải được cung cấp khi xác nhận. Ảnh thiếu/không đạt làm hồ sơ ở trạng thái chưa duyệt; Sale chụp và gửi lại theo Q04. Hệ thống lưu nhật ký có ngày ký, xác nhận và ảnh hợp lệ. Chỉ sau đó sang AC-04. Cách xử lý khi yêu cầu bị từ chối hoặc cần bổ sung còn mở.

**Đầu ra:** Ký thành công + có ảnh + nhật ký được lưu → AC-04; chưa ký → AC-02.

**Lưu ý:** Nhánh chưa ký quay lại chăm sóc là diễn giải của UC V1.0; xử lý hủy/dời lịch và tiêu chí ảnh hợp lệ/số lần gửi lại còn mở. Mô hình dữ liệu yêu cầu/hợp đồng/nhật ký ký được theo dõi tại M-01. Không xác nhận khi thiếu ảnh hợp lệ.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-03.01 | Sale | Sau khi Admin duyệt yêu cầu tạo hợp đồng, nhập ngày đến ký | B03 |
| AC-03.02 | Sale | Đến ngày ký và thực hiện ký | B04 |
| AC-03.03 | Sale | Chụp/gửi ảnh khi ký; chụp và gửi lại nếu ảnh chưa đạt (Q04) | B05 |
| AC-03.04 | Sale | Xác nhận đã ký, cung cấp ảnh minh chứng | B04, B05 |
| AC-03.05 | Hệ thống Meta Lift | Lưu nhật ký hợp đồng: ngày ký, xác nhận, ảnh | B04, B05 |

**Điều kiện rẽ nhánh:**
- [Chưa]: Đã ký thực tế? → quay lại AC-02.
- [Đã ký]: Đã ký thực tế? → chụp ảnh lúc ký.

### 4.4 — AC-04: Bàn giao dự án

**Đầu vào:** Hợp đồng đã ký và xác nhận (AC-03).

**Luồng:** Sale hỗ trợ khách đăng ký; hệ thống liên kết tài khoản với dự án; Sale gửi hồ sơ chủ nhà chi tiết cho Admin; Admin phân công kỹ thuật. Kỹ thuật nhận yêu cầu đã phân công. Yêu cầu duyệt hợp đồng Q05 xảy ra trước luồng ký AC-03; không suy diễn thành bước duyệt ProjectRequest.

**Đầu ra:** Đã phân công kỹ thuật → AC-05; Sale tiếp tục hỗ trợ trong AC-06.

**Lưu ý:** Q05 đã xác nhận thông tin cơ bản và quy tắc một dự án/một hợp đồng; trường bắt buộc, trạng thái ProjectRequest và cách liên kết khách chưa khóa. Sale hỗ trợ đến khi khách liên hệ được kỹ thuật (AC-06).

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

**Luồng:** Sale tiếp tục hỗ trợ khi chưa phân công. Chỉ sau khi kỹ thuật được phân công, khách mới xem thông tin và liên hệ. Ghi âm tùy chọn khi gọi qua app và dùng tính năng này. Chỉ ghi nhận kết quả sau liên hệ thực tế.

**Đầu ra:** Khách liên hệ được kỹ thuật → kết thúc hỗ trợ bàn giao của Sale.

**Lưu ý:** Q02 xác nhận ghi âm hai chiều qua Asterisk tự quản, thông báo/đồng ý phù hợp và quyền xem/nghe. Thời hạn lưu, căn cứ pháp lý cụ thể và khả năng kết nối từng nhà cung cấp vẫn mở. Theo Q06, Kỹ thuật xác nhận khách đã liên hệ được; Admin phân công/thay đổi kỹ thuật.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-06.01 | Sale | Theo dõi và hỗ trợ khách trong bàn giao | C04 |
| AC-06.02 | Khách hàng | Xem thông tin kỹ thuật phụ trách trên app sau phân công | C07 |
| AC-06.03 | Khách hàng | Chủ động liên hệ kỹ thuật | C08 |
| AC-06.04 | Hệ thống Meta Lift | Ghi âm cuộc gọi qua app | C09 |
| AC-06.05 | Sale | Kết thúc trách nhiệm hỗ trợ bàn giao | C04 |

**Điều kiện rẽ nhánh:**
- [Đã phân công]: Khách xem thông tin và chủ động liên hệ.
- [Chưa phân công]: Sale tiếp tục hỗ trợ; khách chưa xem/liên hệ trên app.
- [Có]: Gọi qua app và dùng ghi âm? → ghi âm.
- [Không]: Bỏ qua ghi âm.
- [Chưa]: Đã liên hệ được kỹ thuật? → điểm hợp nhất / lặp lại.
- [Có]: Đã liên hệ được kỹ thuật? → kết thúc hỗ trợ bàn giao.

### 4.7 — AC-07: Khảo sát và xây dựng đến OH

**Đầu vào:** Có lịch hố pit / lịch kiểm tra đã hẹn.

**Luồng:** Một lịch có một chuỗi nhắc. SiteVisit gắn với lịch trước khi ghi nhận vị trí. Theo Q08, sai lệch ≤50 m được chấp nhận; >50 m cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin được ghi đè. Khi chưa đạt/được duyệt, buổi chưa được công nhận. Sau mỗi buổi đã ghi nhận, tách nhánh đánh giá của khách và nhánh kỹ thuật tiếp tục; không chờ đánh giá để chuyển mốc. Chưa hoàn thiện OH thì hẹn lịch tiếp theo; đã hoàn thiện thì hoàn thành báo cáo.

**Đầu ra:** OH hoàn thiện, báo cáo xây dựng hoàn thành → AC-08.

**Lưu ý:** Theo Q07, đổi/hủy lịch phải được Admin duyệt và Admin đặt lịch mới. Mốc bắt đầu chính xác, giờ/múi giờ và chống gửi trùng sau đổi lịch còn mở. Feedback gắn đúng buổi; khách đánh giá 1–5 sao, Admin xem và không sửa (Q09). GPS ngoại lệ theo Q08 nêu trên.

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

**Luồng:** AI rà soát và có thể thông báo. Chỉ tình huống cần chỉ thị mới hỏi/chờ Admin. Hành động sau chỉ thị chưa xác định; không mô tả tự thi hành, xử lý đồng thời hoặc tiếp tục quét trong lúc chờ.

**Đầu ra:** Không có điểm kết thúc vận hành được BD mô tả; lặp rà soát.

**Lưu ý:** AI là thành phần nội bộ, không phải tác nhân thứ năm. Q12 xác nhận theo dõi tình huống Sale/Kỹ thuật/Khách hàng và phản hồi nhẹ nhàng, nữ tính. Cụm “1h”, điều kiện, quyền, thời hạn chờ và hành động sau chỉ thị còn mở. Không mô tả AI tự thực thi.

| Mã hành động | Swimlane | Nội dung | UC tham chiếu |
|---|---|---|---|
| AC-10.01 | Hệ thống / AI | Rà soát và quét tình hình liên tục | G01 |
| AC-10.02 | Hệ thống / AI | Thông báo tình hình cho Admin | G01 |
| AC-10.03 | Admin | Nhận thông báo tình hình; nhận yêu cầu chỉ thị nếu có | G01 |
| AC-10.04 | Admin | Đưa chỉ thị cho trợ lý AI | G02 |
| AC-10.05 | Hệ thống / AI | Nhận chỉ thị; hành động sau đó chưa rõ | G02 |
| AC-10.06 | Hệ thống / AI | Hỏi và chờ chỉ thị khi cần | G01 |

**Điều kiện rẽ nhánh:**
- [Có tình hình]: Gửi thông báo cho Admin.
- [Không có tình hình]: Tiếp tục rà soát.
- [Không cần chỉ thị]: Admin đã nhận thông báo; tiếp tục rà soát.
- [Cần chỉ thị]: Hỏi và chờ chỉ thị Admin; hành động sau khi nhận chưa xác định.

## 5. Ma trận truy vết toàn bộ 36 UC

| UC | Tên Use Case gốc | Hành động AC chi tiết |
|---|---|---|
| UC-A01 | Tiếp nhận dữ liệu khách hàng | AC-02.01 |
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
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03, AC-10.06 |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | AC-10.04, AC-10.05 |

Trang 01 chỉ tổng quan nên không dùng để chứng minh độ phủ UC. Các UC có thể xuất hiện ở nhiều hành động hoặc nhiều swimlane khi thể hiện sự tương tác.

## 6. Ma trận đối chiếu BD và quy tắc BR

| BD | BR theo UC V1.0 | Trang AC | Nội dung đã mô hình hóa |
|---|---|---|---|
| 0 | — | 01–10 | Bốn vai trò; hệ thống/AI là thành phần nội bộ |
| A | BR-01 | 02 | dữ liệu và sáu trường thông tin |
| B.1 | BR-02 | 02 | Gọi/nhắn tin, lưu cuộc trò chuyện, đánh giá/chấm điểm |
| B.2 | BR-03 | 02 | Tự phân loại tiềm năng |
| B.3 | BR-03 | 02 | Cảm xúc, gợi ý tiếp cận, thông báo Sale |
| B.4 | BR-02 | 02 | Đánh giá có bằng chứng |
| B.5 | BR-04 | 03 | Ngày ký, xác nhận và ảnh chụp khi ký |
| C.1 | — | 04 | Liên kết khách; hồ sơ chủ nhà truy trực tiếp BD-C.1 |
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

## 7. Quyết định đã xác nhận và vấn đề còn mở

V1.1 ghi Q03–Q09 đã có câu trả lời; hồ sơ xác nhận không có trong checkout nên mọi chi tiết dựa trên các câu trả lời này vẫn chờ xác minh. Q01–Q02 và Q04–Q13 còn phần mở được liệt kê tại [OpenIssues](../../governance/OpenIssues.md). Xem [ReadinessMatrix](../../governance/ReadinessMatrix.md) trước khi dùng AC làm đầu vào DD; không lấy câu hỏi cũ trong nguồn V1.0 làm trạng thái hiện hành.

## 8. Kiểm định và giới hạn

Kết quả cấu trúc XML và truy vết: [VerificationResults.json](../../verification/VerificationResults.json), [QAReport.md](../../verification/QAReport.md). Rà soát trực quan 10 trang bị chặn; xem [RenderReview.md](../../verification/RenderReview.md).

## Trang provenance V1.2

Draw.io đi kèm mở đầu bằng trang provenance. Các trang sau giữ nội dung mô hình V1.1 để rà soát; chi tiết dựa trên Q/decision không được nâng thành yêu cầu đã duyệt.
