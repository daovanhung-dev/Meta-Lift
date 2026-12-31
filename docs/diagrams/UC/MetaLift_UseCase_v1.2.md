# META LIFT — Đặc tả Use Case Diagram

> **V1.2 là bản ứng viên rà soát.** Mô hình dưới đây kế thừa V1.1. Mọi chi tiết gắn với Q01–Q13 hoặc decision record không có trong checkout đều chưa được xác minh và không được phê duyệt bởi bản sao này. Xem [OI-QA-001](../../governance/OpenIssues.md#oi-qa-001) và [Readiness Matrix](../../governance/ReadinessMatrix.md).

**DocID:** ML-UC-01 · **Phiên bản:** 1.2 ứng viên rà soát · **Nguồn mô hình:** V1.1 inherited; provenance review pending
**Ngày cập nhật:** 2026-12-26 · **Phạm vi:** Thiết kế logic
**Nguồn BD:** [Basic Design V1.2 candidate](../../business/BasicDesign.md), dựa trên nguồn chính thức [docs/bd/0.bd.md](../../bd/0.bd.md). Không tìm thấy bd.txt.
**Biểu đồ đi kèm:** [MetaLift_UseCase_v1.2.drawio](MetaLift_UseCase_v1.2.drawio)
**Tình trạng:** Ứng viên rà soát; chưa được phê duyệt phát hành.  
**Theo dõi:** [DecisionLog](../../governance/DecisionLog.md) · [OpenIssues](../../governance/OpenIssues.md) · [ReadinessMatrix](../../governance/ReadinessMatrix.md).

## 1. Mục đích và phạm vi

Mô tả những mục tiêu nghiệp vụ mà bốn tác nhân đạt được thông qua hệ thống Meta Lift, từ tiếp nhận dữ liệu khách hàng đến chăm sóc, ký hợp đồng, bàn giao, khảo sát, xây dựng, lắp đặt, bảo trì/bảo hành và điều hành với AI. Biểu đồ UC mô tả **ai tương tác với chức năng gì**, không phải sơ đồ tuần tự, kiến trúc kỹ thuật hay thiết kế cơ sở dữ liệu.

Toàn bộ nội dung được xây dựng dựa trên BD. Tên UC, cách phân rã, mã định danh và quan hệ UML là quyết định mô hình hóa; không tự bổ sung phân hệ ngoài BD. Nhóm bảo trì được đánh mã **F** để phân biệt với mục D (khảo sát và xây dựng), vì BD đánh chữ D lần thứ hai ở phần bảo trì. Cách chuẩn hóa này không thay đổi nội dung nguồn.

## 2. Tác nhân và ranh giới hệ thống

| Mã | Tác nhân | Phạm vi trách nhiệm theo BD |
|---|---|---|
| ACT-01 | Sale | Nhận dữ liệu; chăm sóc, liên hệ, nhận thông báo/gợi ý; lập lịch và xác nhận ký; hỗ trợ khách đăng ký, gửi yêu cầu và theo dõi bàn giao. |
| ACT-02 | Admin | Duyệt yêu cầu tạo hợp đồng và đổi/hủy lịch; đặt lịch mới; nhận yêu cầu dự án; phân công/thay đổi kỹ thuật; nhận thông báo, trả lời yêu cầu chỉ thị của AI. Admin Sale quản lý Sale cấp dưới trong phạm vi được giao (Q01); Admin có phân cấp (Q13). |
| ACT-03 | Kỹ thuật | Nhận dự án; khảo sát, đo đạc, lên lịch, cập nhật hiện trạng; báo cáo OH; theo dõi và chốt lắp đặt; nhận nhắc bảo trì/bảo hành. |
| ACT-04 | Khách hàng | Đăng ký nhận dự án với sự hỗ trợ của Sale; nhận thông báo, xem thông tin và liên hệ kỹ thuật; đánh giá thái độ làm việc sau mỗi buổi. |

**AI không phải tác nhân thứ năm**: BD chỉ xác định bốn vai trò và mô tả AI là chức năng hệ thống. Các chức năng tự động xuất hiện dưới dạng UC hỗ trợ hoặc quy tắc nghiệp vụ. Nhân sự cung cấp dữ liệu ở mục A chưa được xác định là vai trò nào, nên không tự thêm tác nhân. Nhà cung cấp điện thoại/Zalo, định vị và bộ lập lịch không được BD định danh là hệ thống bên ngoài, nên không đưa vào sơ đồ.

## 3. Quy ước đọc biểu đồ

Theo BD E.1, Kỹ thuật và Khách hàng thỏa thuận thời gian ngoài app. BD không xác nhận Khách hàng thao tác app; ACT-04 không nối UC-E01.

- Hình người: tác nhân ở ngoài ranh giới Meta Lift.
- Hình ellipse: UC, mã duy nhất `UC-[nhóm][số]` (trang 01 sử dụng số nhóm tổng quan).
- Nét liền không mũi tên: quan hệ tham gia, kể cả tác nhân nhận thông báo.
- `«include»`: UC cơ sở chứa hành vi bắt buộc của UC được dùng; mũi tên hướng đến UC được dùng. Không ngụ ý chạy đồng bộ hoặc thứ tự thời gian.
- `«extend»`: UC bổ sung có điều kiện; mũi tên hướng đến UC cơ sở.
- Ellipse xanh nhạt: UC hỗ trợ/nội bộ; ghi chú vàng: điều kiện và quy tắc nghiệp vụ, không phải UC.
- Không dùng quan hệ kế thừa vì BD không xác định vai trò hoặc UC chuyên biệt hóa.

### 3.1. Danh mục trang

| Trang | Biểu đồ | Phạm vi BD |
| 01 | Tổng quan | A–G |
| 02 | Tiếp nhận và chăm sóc | A; B.1, B.5 |
| 03 | Đánh giá chăm sóc và AI | B.1–B.4 |
| 04 | Bàn giao sau ký hợp đồng | C.1–C.2, C.4 |
| 05 | Khảo sát ban đầu và kết nối | C.3–C.6 |
| 06 | Khảo sát và xây dựng đến OH | D.1–D.4 (xây dựng) |
| 07 | Lắp đặt | E.1–E.3 |
| 08 | Bảo trì và bảo hành | D lần 2 (Bảo trì) |
| 09 | Quản lý và trợ lý AI | G |

Trang 01 là mức tổng quan theo nhóm nghiệp vụ; không cộng 7 nhóm vào số UC chi tiết. UC-B01 được lặp lại ở trang 03 để thể hiện các chức năng đánh giá, nhưng chỉ được tính một lần.

## 4. Danh mục và mô tả 36 UC chi tiết

### 4.1. Tiếp nhận dữ liệu

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-A01 | Tiếp nhận dữ liệu khách hàng | Sale | A; B mở đầu |

**UC-A01 — Tiếp nhận dữ liệu khách hàng**

- Nội dung: Tiếp nhận hồ sơ do nhân sự cung cấp: SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu. BD không xác định người nhập.
- Kết quả: Sale có dữ liệu để chăm sóc.

### 4.2. Chăm sóc khách hàng, đánh giá và hợp đồng

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-B01 | Chăm sóc khách hàng | Sale | B.1–B.4 |
| UC-B02 | Lưu cuộc trò chuyện | Nội bộ (B01) | B.1 |
| UC-B03 | Yêu cầu tạo hợp đồng và lập lịch ký | Sale; Admin (duyệt yêu cầu) | Q05; B.5 |
| UC-B04 | Xác nhận đã ký hợp đồng | Sale | B.5 |
| UC-B05 | Lưu ảnh minh chứng ký | Nội bộ (B04) | B.5 |
| UC-B06 | Đánh giá chăm sóc và chấm điểm | Nội bộ (B01) | B.1; B.4 |
| UC-B07 | Phân loại tiềm năng khách hàng | Nội bộ (B01) | B.2 |
| UC-B08 | Phân tích cảm xúc và đề xuất tiếp cận | Nội bộ (B01) | B.3 |
| UC-B09 | Nhận thông báo và gợi ý chăm sóc | Sale | B.3 |

**UC-B01 — Chăm sóc khách hàng**

- Nội dung: Gọi điện hoặc nhắn tin thường xuyên; theo dõi và xếp loại khách hàng. Hệ thống lưu và xử lý cuộc trò chuyện phục vụ giám sát.
- Kết quả: Lịch sử chăm sóc và dữ liệu đánh giá được hình thành.

**UC-B02 — Lưu cuộc trò chuyện**

- Nội dung: Lưu cuộc gọi/tin nhắn qua điện thoại, SMS hoặc Zalo theo Q02. Ứng dụng iOS/Android là kênh chăm sóc; tổng đài Asterisk tự quản ghi âm hai chiều và lưu trên máy chủ. Khả năng tích hợp từng nhà cung cấp, cơ chế đồng ý và thời hạn lưu chi tiết còn mở.
- Kết quả: Cuộc trò chuyện được lưu làm bằng chứng.

**UC-B03 — Yêu cầu tạo hợp đồng và lập lịch ký**

- Nội dung: Sau khi chốt khách, Sale gửi Admin yêu cầu tạo hợp đồng gồm thông tin cơ bản: tên, tuổi, CCCD, địa chỉ và tên dịch vụ. Sale chờ Admin duyệt; chỉ sau khi được duyệt mới nhập ngày đến ký khi có kế hoạch ký (Q05).
- Kết quả: Yêu cầu được duyệt và ngày ký dự kiến được ghi nhận. Tiêu chí duyệt và cách xử lý khi từ chối/yêu cầu bổ sung còn mở.

**UC-B04 — Xác nhận đã ký hợp đồng**

- Nội dung: Sau khi ký thực tế, xác nhận và ghi nhật ký hợp đồng; cung cấp ảnh lúc ký. Nếu thiếu/không đạt ảnh, giữ hồ sơ chưa duyệt và Sale chụp/gửi lại (Q04).
- Kết quả: Nhật ký hợp đồng có xác nhận và ảnh minh chứng.

**UC-B05 — Lưu ảnh minh chứng ký**

- Nội dung: Ghi nhận ảnh chụp khi ký hợp đồng.
- Kết quả: Ảnh được lưu cùng nhật ký ký hợp đồng.

**UC-B06 — Đánh giá chăm sóc và chấm điểm**

- Nội dung: Áp dụng tiêu chí, trọng số, ngưỡng và quyền trong [ML-CAF-01 Q03](../../governance/OpenIssues.md#oi-q03): 10 tiêu chí Sale/100 điểm, minh chứng theo từng tiêu chí, điều kiện đạt từ 80 điểm cùng các ngoại lệ được nêu trong đặc tả.
- Kết quả: Kết quả đánh giá có minh chứng.

**UC-B07 — Phân loại tiềm năng khách hàng**

- Nội dung: Phân loại theo các mức HOT, WARM, COOL, COLD, UNKNOWN hoặc NOT_INTERESTED theo ML-CAF-01 Q03; không suy diễn khi thiếu thông tin.
- Kết quả: Mức tiềm năng được xác định/cập nhật.

**UC-B08 — Phân tích cảm xúc và đề xuất tiếp cận**

- Nội dung: Phân tích cảm xúc và đề xuất tiếp cận theo ML-CAF-01 Q03; kết quả là hỗ trợ nghiệp vụ và cần minh chứng, không phải kết luận chắc chắn về tâm lý khách.
- Kết quả: Kết quả phân tích và gợi ý tiếp cận.

**UC-B09 — Nhận thông báo và gợi ý chăm sóc**

- Nội dung: Nhận thông báo về tình trạng hiện tại của khách, cùng gợi ý tiếp cận.
- Kết quả: Sale biết tình trạng và hướng chăm sóc tiếp theo.

### 4.3. Bàn giao và khảo sát ban đầu

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | Sale; Khách hàng | C.1 |
| UC-C02 | Gửi yêu cầu dự án cho Admin | Sale | C.1 |
| UC-C03 | Phân công kỹ thuật | Admin | C.2 |
| UC-C04 | Theo dõi và hỗ trợ bàn giao | Sale | C.4 |
| UC-C05 | Nhận dự án và lên lịch khảo sát | Kỹ thuật | C.3 |
| UC-C06 | Nhận thông báo khảo sát | Sale; Khách hàng | C.4 |
| UC-C07 | Xem thông tin kỹ thuật | Khách hàng | C.5 |
| UC-C08 | Liên hệ kỹ thuật | Khách hàng | C.5 |
| UC-C09 | Ghi âm cuộc gọi qua app | Nội bộ (C08) | C.5 |
| UC-C10 | Ghi nhận khảo sát ban đầu | Kỹ thuật | C.6 |
| UC-C11 | Lên lịch làm hố pit | Kỹ thuật | C.6 |

**UC-C01 — Hỗ trợ đăng ký và liên kết dự án**

- Nội dung: Sale hỗ trợ khách tải app, đăng ký nhận dự án và liên kết tài khoản khách với dự án để theo dõi. Theo Q05, một dự án tương ứng một hợp đồng và có thể gồm nhiều thang/công trình.
- Kết quả: Tài khoản khách được liên kết với dự án.

**UC-C02 — Gửi yêu cầu dự án cho Admin**

- Nội dung: Gửi yêu cầu kèm thông tin chi tiết của chủ nhà để Admin phân công phù hợp.
- Kết quả: Admin nhận yêu cầu và hồ sơ chủ nhà.

**UC-C03 — Phân công kỹ thuật**

- Nội dung: Sau khi nhận yêu cầu, phân công kỹ thuật đảm nhận dự án.
- Kết quả: Dự án có kỹ thuật phụ trách.

**UC-C04 — Theo dõi và hỗ trợ bàn giao**

- Nội dung: Tiếp tục theo dõi, hỗ trợ khách cho tới khi khách liên hệ được kỹ thuật.
- Kết quả: Khách kết nối được với kỹ thuật; Sale hoàn thành trách nhiệm chuyển giao theo BD.

**UC-C05 — Nhận dự án và lên lịch khảo sát**

- Nội dung: Nhận yêu cầu dự án đã phân công và lên lịch quan sát, đo đạc.
- Kết quả: Lịch khảo sát ban đầu được xác lập.

**UC-C06 — Nhận thông báo khảo sát**

- Nội dung: Hệ thống gửi thông báo về lịch khảo sát cho Sale và chủ nhà.
- Kết quả: Hai bên nhận thông tin khảo sát.

**UC-C07 — Xem thông tin kỹ thuật**

- Nội dung: Xem thông tin thợ/kỹ thuật phụ trách trên app.
- Kết quả: Khách biết người phụ trách.

**UC-C08 — Liên hệ kỹ thuật**

- Nội dung: Chủ động liên hệ kỹ thuật qua thông tin trên app.
- Kết quả: Khách có thể kết nối với kỹ thuật.

**UC-C09 — Ghi âm cuộc gọi qua app**

- Nội dung: Có thể ghi âm khi khách gọi qua app; không bắt buộc cho mọi hình thức liên hệ.
- Kết quả: Bản ghi được lưu nếu chức năng ghi âm được sử dụng.

**UC-C10 — Ghi nhận khảo sát ban đầu**

- Nội dung: Đến công trình, đo đạc, cập nhật thông tin và khai báo hiện trạng công trình.
- Kết quả: Thông tin và hiện trạng khảo sát ban đầu được cập nhật.

**UC-C11 — Lên lịch làm hố pit**

- Nội dung: Lập lịch làm hố pit sau khảo sát ban đầu.
- Kết quả: Lịch hố pit được ghi nhận.

### 4.4. Khảo sát và xây dựng công trình

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-D01 | Nhận nhắc lịch kiểm tra | Kỹ thuật | D.1; D.3 |
| UC-D02 | Kiểm tra công trình | Kỹ thuật | D.2; D.3 |
| UC-D03 | Xác minh vị trí tại công trình | Nội bộ (D02) | D.2 |
| UC-D04 | Cập nhật số đo và hiện trạng | Nội bộ (D02) | D.2; D.3 |
| UC-D05 | Xem vị trí và chỉ đường | Kỹ thuật | D.2 |
| UC-D06 | Hẹn lịch kiểm tra tiếp theo | Kỹ thuật | D.2; D.3 |
| UC-D07 | Đánh giá buổi làm việc của kỹ thuật | Khách hàng | D.2 |
| UC-D08 | Hoàn thành báo cáo xây dựng tại OH | Kỹ thuật | D.4 |

**UC-D01 — Nhận nhắc lịch kiểm tra**

- Nội dung: Nhận nhắc lịch trong ba ngày trước sự kiện, mỗi ngày một lần. Đổi/hủy lịch phải được Admin duyệt; Admin đặt lịch mới. Mốc bắt đầu chính xác, giờ gửi và múi giờ còn mở.
- Kết quả: Kỹ thuật nhận thông báo nhắc lịch.

**UC-D02 — Kiểm tra công trình**

- Nội dung: Đến công trình, kiểm tra và đo đạc theo lịch; ghi nhận vị trí và hiện trạng.
- Kết quả: Kết quả kiểm tra từng lần được ghi nhận.

**UC-D03 — Xác minh vị trí tại công trình**

- Nội dung: Dùng định vị để xác minh nhân sự đến đúng địa chỉ công trình.
- Kết quả: Thông tin vị trí phục vụ xác minh được ghi nhận.

**UC-D04 — Cập nhật số đo và hiện trạng**

- Nội dung: Cập nhật kết quả đo đạc và hiện trạng sau mỗi lần kiểm tra.
- Kết quả: Hệ thống có thông tin hiện trạng mới.

**UC-D05 — Xem vị trí và chỉ đường**

- Nội dung: Xem định vị công trình và chỉ đường đến công trình.
- Kết quả: Kỹ thuật có thông tin vị trí và đường đi.

**UC-D06 — Hẹn lịch kiểm tra tiếp theo**

- Nội dung: Hẹn lần kiểm tra tiếp theo khi công trình chưa hoàn thiện OH.
- Kết quả: Lịch tiếp theo được ghi nhận.

**UC-D07 — Đánh giá buổi làm việc của kỹ thuật**

- Nội dung: Sau mỗi buổi kỹ thuật đến, nhận xét thái độ làm việc theo mức độ hài lòng.
- Kết quả: Có đánh giá của khách hàng theo từng buổi.

**UC-D08 — Hoàn thành báo cáo xây dựng tại OH**

- Nội dung: Vào ngày chốt hoàn thiện điểm gác máy (OH), hoàn thành báo cáo quá trình xây dựng.
- Kết quả: Báo cáo hoàn thiện xây dựng được ghi nhận.

### 4.5. Lắp đặt

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-E01 | Theo dõi tiến độ lắp đặt | Kỹ thuật | E.1 |
| UC-E02 | Xác nhận hoàn thành mốc lắp đặt | Kỹ thuật | E.2 |
| UC-E03 | Hoàn thành checklist kỹ thuật | Nội bộ (E02) | E.2 |
| UC-E04 | Chốt hoàn thành lắp đặt | Kỹ thuật | E.3 |

**UC-E01 — Theo dõi tiến độ lắp đặt**

- Nội dung: Theo dõi sát sao dự án trong quá trình lắp đặt; thời gian theo thỏa thuận giữa kỹ thuật và khách.
- Kết quả: Tiến độ lắp đặt được theo dõi theo thời gian thỏa thuận.

**UC-E02 — Xác nhận hoàn thành mốc lắp đặt**

- Nội dung: Xác nhận mốc hoàn thành khi đã hoàn thành các chỉ mục yêu cầu của mốc đó.
- Kết quả: Mốc chỉ được coi là hoàn thành khi đủ checklist.

**UC-E03 — Hoàn thành checklist kỹ thuật**

- Nội dung: Hoàn thành các chỉ mục trong hệ thống tương ứng với hố xây, hố kính và các mốc khác. Danh mục chi tiết sẽ xác định sau.
- Kết quả: Checklist mốc đáp ứng yêu cầu.

**UC-E04 — Chốt hoàn thành lắp đặt**

- Nội dung: Sau khi hoàn thiện lắp đặt thực tế, chốt vào hệ thống.
- Kết quả: Trạng thái hoàn thành lắp đặt được ghi nhận.

### 4.6. Bảo trì/bảo hành

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-F01 | Nhận nhắc lịch bảo trì/bảo hành | Kỹ thuật | D (Bảo trì) |

**UC-F01 — Nhận nhắc lịch bảo trì/bảo hành**

- Nội dung: BD nêu nhắc trước ngày bảo hành 3 ngày và nhắc liên tục mỗi ngày. Q11 xác nhận bảo trì là hỗ trợ sau bảo hành; cụm “đến lượt bảo hành”, chu kỳ, mốc bắt đầu và nguồn lịch chưa rõ nên chưa xác định được lịch dịch vụ chi tiết.
- Kết quả: Kỹ thuật nhận thông báo theo lịch dịch vụ.

### 4.7. Quản lý và trợ lý AI

| Mã UC | Tên UC | Tác nhân/thành phần | Tham chiếu BD |
|---|---|---|---|
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | Admin | G |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | Admin | G |

**UC-G01 — Nhận thông báo và yêu cầu chỉ thị AI**

- Nội dung: Nhận thông báo từ hệ thống; AI rà soát, quét tình hình liên tục và hỏi Admin khi cần chỉ thị.
- Kết quả: Admin nhận thông tin cần xem xét và yêu cầu chỉ thị.

**UC-G02 — Đưa chỉ thị cho trợ lý AI**

- Nội dung: Admin đưa ra chỉ thị sau khi AI hỏi và chờ. BD chưa xác định phạm vi hành động sau chỉ thị.
- Kết quả: Chỉ thị của Admin được ghi nhận theo phạm vi thiết kế.

## 5. Quan hệ UML chi tiết

| Quan hệ | UC nguồn | UC đích | Ý nghĩa / điều kiện |
|---|---|---|---|---|
| include | B01 | B02 | Lưu cuộc trò chuyện trong quá trình chăm sóc qua gọi/nhắn tin. |
| include | B04 | B05 | Xác nhận đã ký cần ảnh chụp khi ký. |
| include | B01 | B06 | Đánh giá chăm sóc và chấm điểm dựa trên dữ liệu đã lưu. |
| include | B01 | B07 | Hệ thống tự phân loại tiềm năng khách từ cuộc trò chuyện. |
| include | B01 | B08 | Hệ thống phân tích cảm xúc và đưa gợi ý tiếp cận từ cuộc trò chuyện. |
| extend | C09 | C08 | Chỉ khi gọi qua app và sử dụng khả năng ghi âm. |
| include | D02 | D03 | Xác minh đến đúng công trình bằng định vị. |
| include | D02 | D04 | Cập nhật số đo và hiện trạng sau kiểm tra. |
| include | E02 | E03 | Chỉ được coi là hoàn thành mốc khi hoàn thành chỉ mục. |

Các quan hệ include ở B06–B08 biểu diễn phạm vi hành vi bắt buộc của chức năng chăm sóc dựa trên cuộc trò chuyện đã lưu, có thể thực hiện sau tương tác. Không khẳng định các phân tích diễn ra đồng thời với cuộc gọi. Nhắc lịch, bàn giao, chốt OH và các bước kế tiếp được mô tả bằng quy tắc/điều kiện chứ không gán include/extend chỉ vì diễn ra trước hoặc sau nhau.

## 6. Điều kiện và luồng nghiệp vụ đối chiếu BD

| Nhóm | Điều kiện bắt đầu | Luồng nghiệp vụ chính | Điểm kết thúc/chuyển giao |
|---|---|---|---|
| A | Có dữ liệu từ nhân sự | Tiếp nhận đủ các trường BD yêu cầu | Sale có hồ sơ khách để chăm sóc |
| B | Có hồ sơ khách | Gọi/nhắn tin → lưu → đánh giá chăm sóc, tiềm năng, cảm xúc → thông báo/gợi ý; nếu tiến tới ký: nhập ngày ký → ký thực tế → xác nhận có ảnh | Nhật ký hợp đồng khi ký thành công; nếu chưa ký tiếp tục chăm sóc |
| C | Hợp đồng đã ký | Hỗ trợ khách đăng ký nhận dự án → gửi yêu cầu có thông tin chủ nhà → Admin phân công → kỹ thuật lên lịch khảo sát → thông báo Sale/chủ nhà → khảo sát, cập nhật, lập lịch hố pit | Khách liên hệ được kỹ thuật (kết thúc trách nhiệm hỗ trợ chuyển giao của Sale); lịch hố pit được xác lập |
| D | Có lịch kiểm tra công trình | Nhắc lịch → đến đúng địa chỉ, đo đạc → cập nhật → khách đánh giá → hẹn lần kế tiếp khi chưa tới OH | Chốt OH và hoàn thành báo cáo xây dựng |
| E | Bước lắp đặt theo roadmap | Theo dõi theo thời gian đã thỏa thuận → hoàn thành checklist từng mốc → chốt hoàn thành | Hệ thống ghi nhận đã hoàn thiện lắp đặt |
| F | Có lịch bảo trì/bảo hành (nguồn chưa xác định) | Gửi nhắc trước 3 ngày, liên tục mỗi ngày | Kỹ thuật nhận nhắc; BD chưa nêu bước kết thúc dịch vụ |
| G | Hệ thống đang hoạt động | AI rà soát liên tục → thông báo/hỏi → chờ chỉ thị Admin | Admin đưa chỉ thị; xử lý tiếp theo chưa được BD mô tả |

Các mũi tên trong bảng này chỉ diễn giải luồng nghiệp vụ, không phải quan hệ UML. Các điều kiện không được ghi trực tiếp trong BD nhưng cần để diễn giải luồng (ví dụ có lịch để nhắc) không được xem là yêu cầu đã duyệt.

### 6.1. Quy tắc nghiệp vụ trọng yếu

| Mã | Quy tắc | UC |
|---|---|---|
| BR-01 | Hồ sơ dữ liệu có SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu. | A01 |
| BR-02 | Chăm sóc phải có dữ liệu cuộc trò chuyện, kết quả đánh giá chi tiết và bằng chứng. | B01, B02, B06 |
| BR-03 | Hệ thống tự đánh giá tiềm năng, phân tích cảm xúc và đề xuất tiếp cận. | B07, B08, B09 |
| BR-04 | Nhật ký ký hợp đồng có ngày ký, xác nhận sau ký và ảnh lúc ký. | B03, B04, B05 |
| BR-05 | Yêu cầu bàn giao phải có thông tin chi tiết chủ nhà; Admin phân công kỹ thuật. | C02, C03 |
| BR-06 | Sale hỗ trợ cho đến khi khách liên hệ được kỹ thuật; Sale và chủ nhà nhận thông báo khảo sát. | C04, C05, C06, C08 |
| BR-07 | Có thể ghi âm cuộc gọi qua app; không khẳng định ghi âm cuộc gọi ngoài app. | C08, C09 |
| BR-08 | Nhắc lịch kiểm tra trong 3 ngày, mỗi ngày 1 lần (BD chưa ghi rõ mốc bắt đầu). | D01 |
| BR-09 | Kỹ thuật đến đúng địa chỉ có định vị xác minh; có vị trí và chỉ đường tới công trình. | D02, D03, D05 |
| BR-10 | Sau mỗi lần kỹ thuật đến, khách nhận xét thái độ theo mức độ hài lòng. | D07 |
| BR-11 | Lặp lịch–nhắc–đo đạc–cập nhật–hẹn lịch đến OH; hoàn thành báo cáo khi chốt OH. | D01, D02, D04, D06, D08 |
| BR-12 | Số ngày lắp đặt dựa vào thỏa thuận; mốc chỉ hoàn thành khi đủ checklist. | E01, E02, E03 |
| BR-13 | Sau khi hoàn thiện lắp đặt thì chốt vào hệ thống. | E04 |
| BR-14 | Nhắc kỹ thuật trước ngày bảo hành 3 ngày và liên tục mỗi ngày. | F01 |
| BR-15 | AI rà soát/quét liên tục, thông báo, hỏi và chờ chỉ thị Admin. | G01, G02 |

## 7. Ma trận truy vết yêu cầu

| Vị trí BD | Nội dung trọng tâm | UC | Trang |
|---|---|---|---|
| 0 (dòng 2–3) | 4 vai trò | ACT-01–04 | 01 |
| A (5–6) | dữ liệu khách và trường dữ liệu | A01 | 02 |
| B.1 (8) | Chăm sóc, lưu cuộc trò chuyện, chấm điểm | B01, B02, B06 | 02, 03 |
| B.2 (9) | Tự đánh giá và phân loại tiềm năng | B07 | 03 |
| B.3 (10) | Thông báo, cảm xúc, đề xuất tiếp cận | B08, B09 | 03 |
| B.4 (11) | Đánh giá chăm sóc có bằng chứng | B02, B06 | 02, 03 |
| B.5 (12) | Ngày ký, nhật ký, xác nhận, ảnh | B03, B04, B05 | 02 |
| C.1 (15) | Hỗ trợ đăng ký và gửi hồ sơ chủ nhà | C01, C02 | 04 |
| C.2 (16) | Admin phân công kỹ thuật | C03 | 04 |
| C.3 (17) | Kỹ thuật nhận yêu cầu và lên lịch | C05 | 05 |
| C.4 (18) | Thông báo và trách nhiệm Sale | C06, C04 | 04, 05 |
| C.5 (19) | Xem, liên hệ thợ, có thể ghi âm | C07, C08, C09 | 05 |
| C.6 (20) | Khảo sát, khai báo, lập lịch hố pit | C10, C11 | 05 |
| D.1 (23) | Nhắc lịch 3 ngày, 1 lần/ngày | D01 | 06 |
| D.2 (24–27) | Định vị, chỉ đường, cập nhật, hẹn, đánh giá | D02–D07 | 06 |
| D.3 (28) | Lặp đến OH | D01, D02, D04, D06 | 06 |
| D.4 (29) | Báo cáo hoàn thiện xây dựng | D08 | 06 |
| E.1 (32) | Theo dõi và thời gian thỏa thuận | E01 | 07 |
| E.2 (33) | Checklist theo mốc | E02, E03 | 07 |
| E.3 (34) | Chốt hoàn thành | E04 | 07 |
| D lần 2 (36–37) | Nhắc bảo hành | F01 | 08 |
| G (39–40) | AI và Admin | G01, G02 | 09 |

## 8. Trạng thái quyết định và vấn đề mở

Phiếu Q&A đã được chuẩn hóa tại [Open Issues](../../governance/OpenIssues.md). V1.1 ghi Q03 đã được duyệt nhưng nguồn xác nhận không có trong checkout; trạng thái đang chờ xác minh tại OI-Q03; Q04–Q09 có quyết định đã ghi; Q10 có từ điển dữ liệu tham khảo. Các phần còn thiếu, gồm mô hình hợp đồng (M-01) và đơn vị kế hoạch lắp đặt (M-02), được liệt kê tại [OpenIssues](../../governance/OpenIssues.md) và [issue OI-QA-001](../../governance/OpenIssues.md#oi-qa-001); phạm vi thiết kế được phép nằm trong [ReadinessMatrix](../../governance/ReadinessMatrix.md). Không lấy câu hỏi trong bản V1.0 làm trạng thái hiện hành.

## 9. Kiểm định và giới hạn

Kiểm tra cấu trúc tại [VerificationResults.json](../../verification/VerificationResults.json). Render 9 trang BLOCKED; xem [RenderReview.md](../../verification/RenderReview.md) và [QAReport.md](../../verification/QAReport.md).

## Trang provenance V1.2

Draw.io đi kèm mở đầu bằng trang provenance. Các trang sau giữ nội dung mô hình V1.1 để rà soát; chi tiết dựa trên Q/decision không được nâng thành yêu cầu đã duyệt.
