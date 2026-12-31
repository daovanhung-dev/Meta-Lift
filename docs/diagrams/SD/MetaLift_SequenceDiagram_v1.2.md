# META LIFT — Đặc tả Sequence Diagram

> **V1.2 là bản ứng viên rà soát.** Mô hình dưới đây kế thừa V1.1. Mọi chi tiết gắn với Q01–Q13 hoặc decision record không có trong checkout đều chưa được xác minh và không được phê duyệt bởi bản sao này. Xem [OI-QA-001](../../governance/OpenIssues.md#oi-qa-001) và [Readiness Matrix](../../governance/ReadinessMatrix.md).

**DocID:** ML-SD-01 · **Phiên bản:** 1.2 ứng viên rà soát · **Nguồn mô hình:** V1.1 inherited; provenance review pending
**Ngày cập nhật:** 2026-12-26 · **Phạm vi:** Thiết kế logic
**Nguồn BD:** [Basic Design V1.2 candidate](../../business/BasicDesign.md), dựa trên nguồn chính thức [docs/bd/0.bd.md](../../bd/0.bd.md). Không tìm thấy bd.txt.
**Biểu đồ đi kèm:** [MetaLift_SequenceDiagram_v1.2.drawio](MetaLift_SequenceDiagram_v1.2.drawio)
**Tình trạng:** Ứng viên rà soát; chưa được phê duyệt phát hành.  
**Theo dõi:** [DecisionLog](../../governance/DecisionLog.md) · [OpenIssues](../../governance/OpenIssues.md) · [ReadinessMatrix](../../governance/ReadinessMatrix.md).

## 1. Phạm vi và căn cứ nghiệp vụ

Sequence Diagram mô tả sự tương tác theo thời gian giữa các tác nhân và thành phần logic của Meta Lift, từ tiếp nhận dữ liệu, chăm sóc, ký hợp đồng, bàn giao, khảo sát, xây dựng đến OH, lắp đặt, nhắc bảo trì/bảo hành và điều hành bằng AI. BD là căn cứ nghiệp vụ chính; UC xác định chức năng, AC xác định luồng và CD xác định lớp/hành vi logic. Mục bảo trì (D lần thứ hai trong BD) được định danh F nhất quán với UC/AC/CD.

### 1.1. Tài liệu tham chiếu

| Nguồn | Tệp | Phạm vi |
|---|---|---|
| BD | [ML-BD-01 V1.2 candidate](../../business/BasicDesign.md), nguồn [bd/0.bd.md](../../bd/0.bd.md) | Nguồn BD chính thức hiện có theo SRC-01; không tìm thấy bd.txt. |
| UC | [ML-UC-01 V1.1](../UC/MetaLift_UseCase_v1.2.md) | 36 UC, 15 BR, 9 trang. |
| AC | [ML-AC-01 V1.1](../AC/MetaLift_ActivityDiagram_v1.2.md) | 56 hành động chi tiết, 7 tổng quan, 10 trang. |
| CD | [ML-CD-01 V1.1](../Class/MetaLift_ClassDiagram_v1.2.md) | 35 lớp, 64 quan hệ, 11 trang. |

### 1.2. Thành phần tương tác

| Mã | Lifeline | Loại | Trách nhiệm |
|---|---|---|---|
| ACT-01 | Sale | Tác nhân | Tiếp nhận dữ liệu, chăm sóc, ký, bàn giao và hỗ trợ khách. |
| ACT-02 | Admin | Tác nhân | Duyệt yêu cầu tạo hợp đồng, phân công/thay đổi kỹ thuật, nhận thông báo và đưa chỉ thị. |
| ACT-03 | Kỹ thuật | Tác nhân | Khảo sát, xây dựng, lắp đặt, nhận nhắc lịch. |
| ACT-04 | Khách hàng | Tác nhân | Trao đổi, đăng ký, liên hệ kỹ thuật, nhận thông báo, đánh giá. |
| SYS | Meta Lift | Hệ thống logic | Điều phối tương tác, ghi nhận dữ liệu và hành vi entity theo CD. |
| CL-08 | CareAnalysisService | Service logic | Đánh giá chăm sóc, phân tích khách và yêu cầu thông báo. |
| CL-22 | DirectionService | Service logic | Vị trí và chỉ đường. |
| CL-30 | NotificationService | Service logic | Gửi thông báo nghiệp vụ. |
| CL-31 | ReminderService | Service logic | Xác định ngày nhắc và gửi nhắc theo chuỗi. |
| CL-32 | AIReviewService | Service logic | Rà soát, thông báo, hỏi và tiếp nhận chỉ thị Admin. |

Meta Lift là lifeline gom nhóm hành vi của hệ thống/đối tượng nghiệp vụ, không phải lớp mới trong CD. Các service là thành phần nội bộ logic, không phải vai trò thứ năm hay cam kết kiến trúc microservice. Hành vi thực tế giữa người với người không mặc định xảy ra trong app.

### 1.3. Quy ước mô hình

| Ký hiệu | Ngữ nghĩa |
|---|---|
| Lifeline | Đối tượng hoặc tác nhân tham gia tương tác; trục dọc thể hiện thứ tự sự kiện, không biểu thị thời lượng. |
| Mũi tên đặc | Yêu cầu/hành vi logic; tên tiếng Việt được liên kết với lớp và phương thức CD trong đặc tả. |
| Mũi tên mở | Sự kiện/thông báo bất đồng bộ hoặc trao đổi thực tế ngoài hệ thống; phân biệt bằng loại trong bảng thông điệp. |
| Mũi tên nét đứt | Kết quả phản hồi logic; không phải cấu trúc phản hồi API đã đặc tả. |
| Mũi tên tự gọi | Xử lý của chính lifeline hoặc hành động thực tế của tác nhân. |
| loop | Lặp theo điều kiện nghiệp vụ ghi trên fragment. |
| opt | Hành vi chỉ xuất hiện khi điều kiện đúng. |
| alt | Các nhánh lựa chọn theo điều kiện loại trừ. |
| par | Các nhánh độc lập, không áp đặt thứ tự giữa các nhánh. |
| ref | Tham chiếu tương tác theo mã SD; không phải thông điệp gửi lại. SD-02 là xử lý sau lưu, không buộc chờ đồng bộ. |
| Mốc | Chuyển phạm vi nghiệp vụ hoặc tham chiếu trang tiếp theo, không phải UML interaction use. |

Biểu đồ ở mức phân tích logic: không biểu diễn thanh kích hoạt, tạo/hủy đối tượng, điểm cuối API, cấu trúc yêu cầu/phản hồi hoặc thời gian thực thi. Các thông điệp được định danh `SD-xx.yy`; số `yy` trên biểu đồ tương ứng mã trong bảng. Tên phương thức CD giữ nguyên; thông tin dữ liệu kèm theo là dữ liệu logic, không phải chữ ký API.

## 2. Danh mục biểu đồ

**Quy mô:** 11 biểu đồ chi tiết, 88 thông điệp, 24 combined fragment; truy vết 36/36 UC và 56/56 hành động AC chi tiết.

| Mã | Tên biểu đồ | BD | Lifeline | Thông điệp | Fragment |
|---|---|---|---:|---:|---:|
| SD-01 | Tiếp nhận và chăm sóc khách hàng | A; B.1–B.4 | 3 | 5 | 2 |
| SD-02 | Đánh giá chăm sóc và phân tích AI | B.1–B.4 | 4 | 8 | 1 |
| SD-03 | Ký và xác nhận hợp đồng | B.5 | 3 | 7 | 2 |
| SD-04 | Bàn giao và phân công kỹ thuật | C.1–C.2; C.4 | 5 | 8 | 0 |
| SD-05 | Lên lịch và khảo sát ban đầu | C.3–C.4; C.6 | 5 | 10 | 1 |
| SD-06 | Hỗ trợ bàn giao và liên hệ kỹ thuật | C.4–C.5 | 4 | 8 | 4 |
| SD-07 | Nhắc lịch kiểm tra công trình | D.1; D.3 | 4 | 4 | 1 |
| SD-08 | Kiểm tra công trình đến OH | D.2–D.4 | 4 | 12 | 5 |
| SD-09 | Theo dõi và chốt lắp đặt | E.1–E.3 | 3 | 11 | 4 |
| SD-10 | Nhắc lịch bảo trì / bảo hành | F (D lần 2 trong BD) | 4 | 4 | 1 |
| SD-11 | Điều hành với trợ lý AI | G | 4 | 10 | 3 |

**Quan hệ phạm vi:** SD-01 tham chiếu SD-02 trong chăm sóc; SD-03 khi có kế hoạch ký. Sau xác nhận ký chuyển SD-04. SD-05 (khảo sát) và SD-06 (hỗ trợ bàn giao) là hai luồng không chặn nhau. SD-07/08 lặp theo lịch kiểm tra tới OH; SD-09 sau hoàn thành báo cáo OH. SD-10 kích hoạt từ lịch dịch vụ có sẵn; SD-11 hoạt động độc lập khi hệ thống vận hành.

## 3. Đặc tả tương tác

### SD-01 — Tiếp nhận và chăm sóc khách hàng

**BD:** A; B.1–B.4  
**Quy tắc:** BR-01, BR-02, BR-03  
**Lifeline:** Sale, Khách hàng, Meta Lift  
**Điều kiện đầu vào:** dữ liệu do nhân sự cung cấp đã có; chưa xác định người nhập hoặc cơ chế phân bổ. Khi quay lại từ SD-03, sử dụng Lead hiện có.  
**Kết quả:** Lưu cuộc trò chuyện làm bằng chứng, nhận gợi ý từ SD-02; khi có kế hoạch ký chuyển SD-03.  
**Ràng buộc phạm vi:** Không mặc định mọi cuộc gọi/tin nhắn đi qua Meta Lift. Luồng chăm sóc có thể tiếp tục trong khi phân tích đang xử lý.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-01.01 | Sale → Meta Lift | Tiếp nhận dữ liệu khách hàng | Yêu cầu logic | UC-A01 / AC-02.01 |
| SD-01.02 | Meta Lift → Sale | Hồ sơ khách đã tiếp nhận | Phản hồi | UC-A01 / AC-02.01 |
| SD-01.03 | Sale → Khách hàng | Gọi điện hoặc nhắn tin chăm sóc | Trao đổi nghiệp vụ | UC-B01 / AC-02.02 |
| SD-01.04 | Khách hàng → Sale | Trao đổi, phản hồi | Trao đổi nghiệp vụ | UC-B01 / AC-02.02 |
| SD-01.05 | Meta Lift → Meta Lift | Lưu cuộc trò chuyện đã thu thập | Tự xử lý | UC-B02 / AC-02.03 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-01.01 | CL-02 · `Lead.receiveData()` | SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu; gắn Sale phụ trách. |
| SD-01.02 | CL-01, CL-02 · `Lead; UserAccount` | Hồ sơ Lead và ngữ cảnh Sale. |
| SD-01.03 | CL-02, CL-05 · `Conversation; Lead` | Nội dung trao đổi thực tế; kênh chưa đặc tả. |
| SD-01.04 | CL-05 · `Conversation` | Nội dung trao đổi của khách. |
| SD-01.05 | CL-05 · `Conversation.recordContent(ref)` | kind, channel, occurredAt, contentRef; gắn Lead và Sale; dữ liệu nguồn sẵn có. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-01-F01 | opt | [Hồ sơ mới] |
| SD-01-F02 | loop | [Chưa có kế hoạch ký] |

**Tham chiếu tương tác và ràng buộc:**

- SD-02 · Đánh giá chăm sóc và phân tích AI — Xử lý sau khi có nội dung đã lưu; không bắt buộc đồng bộ với cuộc gọi.
- SD-03 · Khi có kế hoạch ký hợp đồng — Không yêu cầu tạo lại Lead.

### SD-02 — Đánh giá chăm sóc và phân tích AI

**BD:** B.1–B.4  
**Quy tắc:** BR-02, BR-03  
**Lifeline:** Sale, NotificationService, CareAnalysisService, Meta Lift  
**Điều kiện đầu vào:** Cuộc trò chuyện đã lưu và liên kết đúng Lead, Sale; có nội dung để đánh giá.  
**Kết quả:** Có CareEvaluation kèm bằng chứng, CustomerInsight và thông báo cho Sale.  
**Ràng buộc phạm vi:** Đánh giá chăm sóc và phân tích khách hàng độc lập. Thông báo Sale chỉ sau khi CustomerInsight đã ghi; quyết định Sale không chờ phân tích. Tiêu chí, ngưỡng, phân loại tiềm năng/cảm xúc và quyền theo ML-CAF-01 Q03 đã được duyệt; việc kiểm chứng chất lượng khi vận hành thực tế không nằm trong xác nhận đó.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-02.01 | Meta Lift → CareAnalysisService | Chuyển cuộc trò chuyện đã lưu | Sự kiện / bất đồng bộ | UC-B02 / AC-02.03 |
| SD-02.02 | CareAnalysisService → CareAnalysisService | Đánh giá và chấm điểm | Tự xử lý | UC-B06 / AC-02.04 |
| SD-02.03 | CareAnalysisService → Meta Lift | Ghi kết quả và minh chứng | Yêu cầu logic | UC-B06 / AC-02.04 |
| SD-02.04 | CareAnalysisService → CareAnalysisService | Phân loại tiềm năng | Tự xử lý | UC-B07 / AC-02.05 |
| SD-02.05 | CareAnalysisService → CareAnalysisService | Phân tích cảm xúc và gợi ý | Tự xử lý | UC-B08 / AC-02.06 |
| SD-02.06 | CareAnalysisService → Meta Lift | Ghi phân tích khách hàng | Yêu cầu logic | UC-B07, UC-B08 / AC-02.05, AC-02.06 |
| SD-02.07 | CareAnalysisService → NotificationService | Gửi tình trạng và gợi ý cho Sale | Yêu cầu logic | UC-B09 / AC-02.07 |
| SD-02.08 | NotificationService → Sale | Thông báo tình trạng và gợi ý | Sự kiện / bất đồng bộ | UC-B09 / AC-02.08 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-02.01 | CL-05, CL-08 · `Conversation; CareAnalysisService` | Tham chiếu cuộc trò chuyện và ngữ cảnh khách/Sale; kích hoạt logic sau lưu. |
| SD-02.02 | CL-08 · `CareAnalysisService.evaluate(c)` | Kết quả đạt/không đạt, score, details, evidenceRefs. |
| SD-02.03 | CL-06 · `CareEvaluation.recordEvaluation()` | evidenceRefs trỏ nội dung đã lưu, ít nhất một minh chứng hợp lệ. |
| SD-02.04 | CL-08 · `CareAnalysisService.analyzeCustomer(c)` | potential. |
| SD-02.05 | CL-08 · `CareAnalysisService.analyzeCustomer(c)` | sentiment, approachAdvice; hai nội dung của cùng hành vi phân tích. |
| SD-02.06 | CL-07 · `CustomerInsight.recordInsight()` | potential, sentiment, approachAdvice, analyzedAt. |
| SD-02.07 | CL-08, CL-30 · `CareAnalysisService.notifySale(insight); NotificationService.send(recipient, message)` | Người nhận: Sale phụ trách Lead; nội dung từ CustomerInsight. |
| SD-02.08 | CL-29 · `Notification.markSent(at)` | Thông báo nghiệp vụ; không chờ xác nhận đọc. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-02-F01 | par | [Đánh giá chăm sóc] ; [Phân tích khách hàng] |

### SD-03 — Ký và xác nhận hợp đồng

**BD:** B.5  
**Quy tắc:** BR-04  
**Lifeline:** Sale, Khách hàng, Meta Lift  
**Điều kiện đầu vào:** Có kế hoạch ký từ SD-01.  
**Kết quả:** Nhật ký đã xác nhận kèm ảnh hợp lệ là điều kiện chuyển SD-04; nếu ảnh thiếu/không đạt, hồ sơ chưa duyệt và Sale chụp/gửi lại theo Q04; nếu chưa ký, quay SD-01.  
**Ràng buộc phạm vi:** Điều kiện đầu vào là yêu cầu Sale gửi Admin tạo hợp đồng đã được duyệt (Q05); bước xin duyệt không nằm trong tương tác ký SD-03. Không mô hình hóa toàn văn hợp đồng, dời/hủy lịch hoặc chữ ký điện tử.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-03.01 | Sale → Meta Lift | Nhập ngày đến ký | Yêu cầu logic | UC-B03 / AC-03.01 |
| SD-03.02 | Meta Lift → Sale | Ngày ký dự kiến đã ghi nhận | Phản hồi | UC-B03 / AC-03.01 |
| SD-03.03 | Sale → Khách hàng | Đến ngày và thực hiện ký | Trao đổi nghiệp vụ | UC-B04 / AC-03.02 |
| SD-03.04 | Sale → Sale | Chụp ảnh tại thời điểm ký | Tự xử lý | UC-B05 / AC-03.03 |
| SD-03.05 | Sale → Meta Lift | Xác nhận đã ký, gửi ảnh | Yêu cầu logic | UC-B04, UC-B05 / AC-03.04 |
| SD-03.06 | Meta Lift → Meta Lift | Lưu ảnh và nhật ký xác nhận | Tự xử lý | UC-B04, UC-B05 / AC-03.05 |
| SD-03.07 | Meta Lift → Sale | Đã xác nhận ký hợp đồng | Phản hồi | UC-B04 / AC-03.05 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-03.01 | CL-03 · `SigningRecord.scheduleSigning(date)` | plannedDate, Lead, Sale. |
| SD-03.02 | CL-03 · `SigningRecord` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-03.03 | CL-03 · `SigningRecord` | Ký thực tế giữa Sale và khách. |
| SD-03.04 | CL-04 · `SigningPhoto` | capturedAt; ảnh chụp khi ký, không phải ảnh thay thế. |
| SD-03.05 | CL-03 · `SigningRecord.confirmSigned(at, photos)` | signedAt và ít nhất một ảnh minh chứng. |
| SD-03.06 | CL-03, CL-04 · `SigningPhoto.attachToSigning(); SigningRecord.confirmSigned(at, photos)` | Lưu plannedDate, signedAt, confirmedAt, ảnh; confirmedAt không trước signedAt. |
| SD-03.07 | CL-03 · `SigningRecord` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-03-F01 | alt | [Đã ký thực tế] ; [Chưa ký] |
| SD-03-F02 | opt | [Đã ký và có ảnh hợp lệ] |

**Tham chiếu tương tác và ràng buộc:**

- SD-04 · Bàn giao dự án
- Thiếu ảnh: không xác nhận thành công, không chuyển bàn giao.
- SD-01 · Tiếp tục chăm sóc — Nhánh kế thừa UC/AC; BD chưa đặc tả xử lý ký thất bại.

### SD-04 — Bàn giao và phân công kỹ thuật

**BD:** C.1–C.2; C.4  
**Quy tắc:** BR-05, BR-06  
**Lifeline:** Sale, Khách hàng, Meta Lift, Admin, Kỹ thuật  
**Điều kiện đầu vào:** Hợp đồng đã ký và xác nhận; hồ sơ Project có sẵn để liên kết (nguồn tạo chưa quy định).  
**Kết quả:** Tài khoản khách liên kết dự án; yêu cầu chủ nhà đã gửi và kỹ thuật nhận phân công. SD-05 và SD-06 không chặn nhau.  
**Ràng buộc phạm vi:** Q05 yêu cầu Sale gửi Admin yêu cầu tạo hợp đồng và chờ duyệt trước ký SD-03; bước đó không nằm trong SD-04. Không tự thêm bước duyệt ProjectRequest. Trường chi tiết chủ nhà và liên kết tài khoản còn mở.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-04.01 | Sale → Khách hàng | Hỗ trợ tải app và đăng ký dự án | Trao đổi nghiệp vụ | UC-C01 / AC-04.01 |
| SD-04.02 | Khách hàng → Meta Lift | Đăng ký tài khoản nhận dự án | Yêu cầu logic | UC-C01 / AC-04.02 |
| SD-04.03 | Meta Lift → Meta Lift | Liên kết tài khoản với dự án | Tự xử lý | UC-C01 / AC-04.03 |
| SD-04.04 | Meta Lift → Khách hàng | Đã liên kết dự án để theo dõi | Phản hồi | UC-C01 / AC-04.03 |
| SD-04.05 | Sale → Meta Lift | Gửi hồ sơ chi tiết chủ nhà | Yêu cầu logic | UC-C02 / AC-04.04 |
| SD-04.06 | Meta Lift → Admin | Chuyển yêu cầu dự án | Sự kiện / bất đồng bộ | UC-C02, UC-C03 / AC-04.04, AC-04.05 |
| SD-04.07 | Admin → Meta Lift | Phân công kỹ thuật phù hợp | Yêu cầu logic | UC-C03 / AC-04.05 |
| SD-04.08 | Meta Lift → Kỹ thuật | Chuyển yêu cầu đã phân công | Sự kiện / bất đồng bộ | UC-C03, UC-C05 / AC-04.06 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-04.01 | CL-01, CL-09 · `UserAccount; Project` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-04.02 | CL-01 · `UserAccount.registerCustomer()` | Tài khoản Khách hàng và ngữ cảnh dự án. |
| SD-04.03 | CL-11 · `CustomerProjectLink.linkCustomer()` | customer, project, linkedAt. |
| SD-04.04 | CL-11 · `CustomerProjectLink` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-04.05 | CL-10 · `ProjectRequest.submitToAdmin()` | ownerDetails, project, Sale; hồ sơ đủ chi tiết để phân công. |
| SD-04.06 | CL-10 · `ProjectRequest` | Hồ sơ chủ nhà và dự án. |
| SD-04.07 | CL-12 · `TechnicalAssignment.assignTechnician()` | Yêu cầu đã gửi, Admin, kỹ thuật được chọn. |
| SD-04.08 | CL-10, CL-12 · `TechnicalAssignment; ProjectRequest` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Tham chiếu tương tác và ràng buộc:**

- SD-05 · Khảo sát ban đầu  |  SD-06 · Hỗ trợ bàn giao — Sale hỗ trợ ngay trong giai đoạn bàn giao; không cần khách liên hệ thành công mới khảo sát.

### SD-05 — Lên lịch và khảo sát ban đầu

**BD:** C.3–C.4; C.6  
**Quy tắc:** BR-06  
**Lifeline:** Kỹ thuật, Meta Lift, NotificationService, Sale, Khách hàng  
**Điều kiện đầu vào:** Dự án đã được phân công và kỹ thuật đã nhận yêu cầu từ SD-04.  
**Kết quả:** Lịch hố pit được lưu, chuyển SD-07/SD-08; Sale và chủ nhà nhận thông báo lịch khảo sát.  
**Ràng buộc phạm vi:** Hai thông báo độc lập, không chờ đọc. GPS và chuỗi nhắc ở mục D không mặc định áp dụng cho khảo sát ban đầu C.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-05.01 | Kỹ thuật → Meta Lift | Lên lịch khảo sát ban đầu | Yêu cầu logic | UC-C05 / AC-05.01 |
| SD-05.02 | Meta Lift → Kỹ thuật | Lịch khảo sát đã ghi nhận | Phản hồi | UC-C05 / AC-05.01 |
| SD-05.03 | Meta Lift → NotificationService | Gửi lịch cho Sale và chủ nhà | Yêu cầu logic | UC-C06 / AC-05.02 |
| SD-05.04 | NotificationService → Sale | Thông báo lịch khảo sát | Sự kiện / bất đồng bộ | UC-C06 / AC-05.03 |
| SD-05.05 | NotificationService → Khách hàng | Thông báo lịch khảo sát | Sự kiện / bất đồng bộ | UC-C06 / AC-05.04 |
| SD-05.06 | Kỹ thuật → Kỹ thuật | Khảo sát, đo đạc công trình | Tự xử lý | UC-C10 / AC-05.05 |
| SD-05.07 | Kỹ thuật → Meta Lift | Cập nhật số đo và hiện trạng | Yêu cầu logic | UC-C10 / AC-05.06 |
| SD-05.08 | Meta Lift → Kỹ thuật | Hiện trạng đã ghi nhận | Phản hồi | UC-C10 / AC-05.06 |
| SD-05.09 | Kỹ thuật → Meta Lift | Lên lịch làm hố pit | Yêu cầu logic | UC-C11 / AC-05.07 |
| SD-05.10 | Meta Lift → Kỹ thuật | Lịch hố pit đã ghi nhận | Phản hồi | UC-C11 / AC-05.07 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-05.01 | CL-16 · `VisitSchedule.schedule(at, purpose)` | scheduledAt, purpose=khảo sát ban đầu, Site, TechnicalAssignment. |
| SD-05.02 | CL-16 · `VisitSchedule` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-05.03 | CL-30 · `NotificationService.send(recipient, message)` | Hai thông báo riêng, mỗi thông báo liên kết lịch khảo sát. |
| SD-05.04 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-05.05 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-05.06 | CL-17 · `SiteVisit.recordVisit(); SiteVisit.recordMeasurements()` | Hoạt động thực tế tại công trình; ghi nhận thời điểm buổi khảo sát. |
| SD-05.07 | CL-17, CL-19 · `SiteCondition.recordCondition(); SiteVisit.recordMeasurements()` | SiteVisit, measurements, conditionNotes; gắn đúng lịch và công trình. |
| SD-05.08 | CL-19 · `SiteCondition` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-05.09 | CL-16 · `VisitSchedule.schedule(at, purpose)` | scheduledAt, purpose=hố pit. |
| SD-05.10 | CL-16 · `VisitSchedule` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-05-F01 | par | [Gửi thông báo lịch khảo sát] ; [Đến ngày khảo sát] |

### SD-06 — Hỗ trợ bàn giao và liên hệ kỹ thuật

**BD:** C.4–C.5  
**Quy tắc:** BR-06, BR-07  
**Lifeline:** Sale, Khách hàng, Meta Lift, Kỹ thuật  
**Điều kiện đầu vào:** Yêu cầu đã chuyển Admin; thông tin kỹ thuật có sau phân công.  
**Kết quả:** Khi khách liên hệ được đúng kỹ thuật, kết thúc trách nhiệm hỗ trợ bàn giao của Sale. Không chặn SD-05/08.  
**Ràng buộc phạm vi:** Chỉ xem thông tin kỹ thuật sau phân công. Ghi âm app có điều kiện; cách ghi âm và nhận biết kết nối chưa rõ.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-06.01 | Sale → Khách hàng | Theo dõi và hỗ trợ khách | Trao đổi nghiệp vụ | UC-C04 / AC-06.01 |
| SD-06.02 | Khách hàng → Meta Lift | Xem thông tin kỹ thuật | Yêu cầu logic | UC-C07 / AC-06.02 |
| SD-06.03 | Meta Lift → Khách hàng | Thông tin kỹ thuật phụ trách | Phản hồi | UC-C07 / AC-06.02 |
| SD-06.04 | Khách hàng → Kỹ thuật | Chủ động liên hệ kỹ thuật | Trao đổi nghiệp vụ | UC-C08 / AC-06.03 |
| SD-06.05 | Meta Lift → Meta Lift | Ghi âm cuộc gọi qua app | Tự xử lý | UC-C09 / AC-06.04 |
| SD-06.06 | Meta Lift → Meta Lift | Ghi kết quả sau liên hệ thực tế SD-06.04 | Tự xử lý | UC-C08 / AC-06.03 |
| SD-06.07 | Sale → Meta Lift | Kết thúc hỗ trợ bàn giao | Yêu cầu logic | UC-C04 / AC-06.05 |
| SD-06.08 | Meta Lift → Sale | Đã ghi nhận hoàn tất hỗ trợ | Phản hồi | UC-C04 / AC-06.05 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-06.01 | CL-13 · `HandoverSupport.continueSupport()` | Hỗ trợ trong thời gian bàn giao. |
| SD-06.02 | CL-12 · `TechnicalAssignment.viewTechnician()` | Dự án đã liên kết tài khoản. |
| SD-06.03 | CL-01, CL-12 · `TechnicalAssignment; UserAccount` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-06.04 | CL-14 · `TechnicalContact.initiateContact()` | Kênh liên hệ theo ngữ cảnh; có thể gọi qua app. |
| SD-06.05 | CL-14 · `TechnicalContact.attachRecording(ref)` | audioRef tùy chọn; chỉ khi điều kiện ghi âm được đáp ứng. |
| SD-06.06 | CL-14 · `TechnicalContact.recordOutcome()` | Chỉ sau SD-06.04 đã phát sinh liên hệ; connected; cách thu nhận chưa rõ. |
| SD-06.07 | CL-13 · `HandoverSupport.closeAfterContact(contact)` | Liên hệ cùng dự án và đúng người, connected=true. |
| SD-06.08 | CL-13 · `HandoverSupport` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-06-F01 | loop | [Chưa liên hệ được kỹ thuật] |
| SD-06-F02 | opt | [Đã phân công; khi đó mới xem thông tin/liên hệ] |
| SD-06-F03 | opt | [Gọi qua app và sử dụng ghi âm] |
| SD-06-F04 | opt | [Khách đã liên hệ được đúng kỹ thuật] |

### SD-07 — Nhắc lịch kiểm tra công trình

**BD:** D.1; D.3  
**Quy tắc:** BR-08, BR-11  
**Lifeline:** Kỹ thuật, NotificationService, ReminderService, Meta Lift  
**Điều kiện đầu vào:** Có lịch hố pit hoặc lịch kiểm tra tiếp theo thuộc giai đoạn D.  
**Kết quả:** Kỹ thuật nhận nhắc một lần/ngày trong ba ngày; tới lịch kiểm tra thực hiện SD-08.  
**Ràng buộc phạm vi:** Q07 xác nhận đổi/hủy lịch phải được Admin duyệt và Admin đặt lịch mới. Mốc bắt đầu chính xác, giờ gửi, múi giờ, xử lý chuỗi nhắc cũ và chống gửi trùng còn mở; không tự đặt ngày gửi cụ thể.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-07.01 | Meta Lift → ReminderService | Chuỗi nhắc từ lịch kiểm tra | Sự kiện / bất đồng bộ | UC-D01 / AC-07.01 |
| SD-07.02 | ReminderService → ReminderService | Chờ và kiểm tra ngày nhắc | Tự xử lý | UC-D01 / AC-07.01 |
| SD-07.03 | ReminderService → NotificationService | Gửi nhắc kiểm tra trong ngày | Yêu cầu logic | UC-D01 / AC-07.02 |
| SD-07.04 | NotificationService → Kỹ thuật | Thông báo nhắc lịch kiểm tra | Sự kiện / bất đồng bộ | UC-D01 / AC-07.03 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-07.01 | CL-16, CL-28 · `VisitSchedule; ReminderSeries` | Chuỗi gắn đúng VisitSchedule, dayCount=3. |
| SD-07.02 | CL-28, CL-31 · `ReminderService.checkDue(series, day); ReminderSeries.isDue(day)` | Đến ngày nhắc và chưa có thông báo nghiệp vụ của ngày đó. |
| SD-07.03 | CL-30, CL-31 · `ReminderService.sendDailyReminder(series); NotificationService.send(recipient, message)` | Thông tin lịch và kỹ thuật từ phân công. |
| SD-07.04 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-07-F01 | loop | [3 ngày trong chuỗi · mỗi ngày 1 lần] |

**Tham chiếu tương tác và ràng buộc:**

- SD-08 · Đến lịch kiểm tra công trình — Khi đến ngày đã hẹn; không cần xác nhận đã đọc thông báo.

### SD-08 — Kiểm tra công trình đến OH

**BD:** D.2–D.4  
**Quy tắc:** BR-09, BR-10, BR-11  
**Lifeline:** Kỹ thuật, DirectionService, Meta Lift, Khách hàng  
**Điều kiện đầu vào:** Có lịch hố pit/lịch kiểm tra; chuỗi nhắc SD-07; đến ngày hẹn.  
**Kết quả:** Nếu chưa OH, có lịch kiểm tra tiếp theo và lặp SD-07/08. Nếu OH hoàn thiện, báo cáo hoàn thành trước SD-09.  
**Ràng buộc phạm vi:** SiteVisit gắn lịch trước LocationCheck. Theo Q08, ≤50 m được chấp nhận; >50 m cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin được ghi đè. Chưa đạt điều kiện/duyệt thì chưa công nhận buổi. Q09 dùng thang 1–5 sao, Admin xem và không sửa; đánh giá không chặn tiến độ.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-08.01 | Kỹ thuật → DirectionService | Xem vị trí và chỉ đường công trình | Yêu cầu logic | UC-D05 / AC-07.04 |
| SD-08.02 | DirectionService → Kỹ thuật | Vị trí công trình và đường đi | Phản hồi | UC-D05 / AC-07.04 |
| SD-08.13 | Kỹ thuật → Meta Lift | Ghi ngữ cảnh SiteVisit gắn lịch | Yêu cầu logic | UC-D02 / AC-07.06 |
| SD-08.03 | Kỹ thuật → Meta Lift | Gửi vị trí khi đến công trình | Yêu cầu logic | UC-D03 / AC-07.05 |
| SD-08.04 | Meta Lift → Kỹ thuật | Kết quả xác minh vị trí | Phản hồi | UC-D03 / AC-07.05 |
| SD-08.05 | Kỹ thuật → Kỹ thuật | Khảo sát và đo đạc công trình | Tự xử lý | UC-D02 / AC-07.06 |
| SD-08.06 | Kỹ thuật → Meta Lift | Cập nhật số đo và hiện trạng | Yêu cầu logic | UC-D04 / AC-07.07 |
| SD-08.07 | Meta Lift → Kỹ thuật | Đã ghi nhận kết quả kiểm tra | Phản hồi | UC-D04 / AC-07.07 |
| SD-08.08 | Kỹ thuật → Meta Lift | Hẹn ngày kiểm tra tiếp theo | Yêu cầu logic | UC-D06 / AC-07.09 |
| SD-08.09 | Kỹ thuật → Meta Lift | Hoàn thành báo cáo xây dựng OH | Yêu cầu logic | UC-D08 / AC-07.10 |
| SD-08.10 | Meta Lift → Kỹ thuật | Báo cáo OH đã hoàn thành | Phản hồi | UC-D08 / AC-07.10 |
| SD-08.11 | Khách hàng → Meta Lift | Nhận xét thái độ và mức hài lòng | Yêu cầu logic | UC-D07 / AC-07.08 |
| SD-08.12 | Meta Lift → Khách hàng | Đã lưu đánh giá buổi làm việc | Phản hồi | UC-D07 / AC-07.08 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-08.01 | CL-15, CL-22 · `DirectionService.getDirections(site); Site.getCoordinates()` | Site, địa chỉ, tọa độ. |
| SD-08.02 | CL-22 · `DirectionService` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-08.13 | CL-17 · `SiteVisit.recordVisit()` | Tạo ngữ cảnh gắn lịch trước LocationCheck; chưa khẳng định buổi hợp lệ. |
| SD-08.03 | CL-18 · `LocationCheck.recordVerification()` | latitude, longitude, checkedAt; gắn SiteVisit đã tồn tại. |
| SD-08.04 | CL-18 · `LocationCheck.isAtSite` | ≤50 m hợp lệ; ngoài ngưỡng cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt. Tọa độ gốc/cách tính còn mở. |
| SD-08.05 | CL-17 · `SiteVisit.recordMeasurements()` | Đo đạc thực tế tại Site; không tạo lại ngữ cảnh buổi. |
| SD-08.06 | CL-19 · `SiteCondition.recordCondition()` | SiteVisit, measurements, conditionNotes. |
| SD-08.07 | CL-19 · `SiteCondition` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-08.08 | CL-16 · `VisitSchedule.scheduleNext(at, purpose)` | Lịch mới cùng công trình/phân công; quay lại chuỗi nhắc SD-07. |
| SD-08.09 | CL-21 · `ConstructionReport.completeReport()` | ohCompletedAt, reportContent, completedAt; gắn buổi chốt OH. |
| SD-08.10 | CL-21 · `ConstructionReport` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-08.11 | CL-20 · `VisitFeedback.submitFeedback()` | SiteVisit, satisfaction, comment (tùy chọn); khách thuộc dự án. |
| SD-08.12 | CL-20 · `VisitFeedback` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-08-F01 | par | [Luồng kỹ thuật] ; [Luồng đánh giá độc lập] |
| SD-08-F02 | loop | [Từng lịch kiểm tra cho đến khi chốt OH] |
| SD-08-F03 | opt | [Xác minh vị trí của buổi này]; chỉ bao quanh các thông điệp xác minh. |
| SD-08-F04 | alt | [OH chưa hoàn thiện] ; [OH đã hoàn thiện] |
| SD-08-F05 | loop | [Sau mỗi buổi kiểm tra đã ghi nhận] |

**Tham chiếu tương tác và ràng buộc:**

- SD-07 · Chuỗi nhắc lịch kiểm tra — Một chuỗi cho mỗi lịch D; SD-08 không tạo chuỗi thứ hai cho cùng lịch.
- SD-09 · Lắp đặt sau khi hoàn thành báo cáo OH — Nhánh đánh giá có thể hoàn tất độc lập, không là điều kiện chuyển giai đoạn.

### SD-09 — Theo dõi và chốt lắp đặt

**BD:** E.1–E.3  
**Quy tắc:** BR-12, BR-13  
**Lifeline:** Kỹ thuật, Khách hàng, Meta Lift  
**Điều kiện đầu vào:** Xây dựng đến OH đã hoàn thiện; báo cáo OH đã hoàn thành theo AC/CD.  
**Kết quả:** Các mốc đủ checklist; lắp đặt hoàn thiện thực tế và được chốt trong hệ thống.  
**Ràng buộc phạm vi:** Hố xây, hố kính chỉ là ví dụ mốc từ BD. Không tự đặt ngày, danh mục checklist hoặc quy trình nghiệm thu.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-09.01 | Kỹ thuật → Khách hàng | Trao đổi thời gian lắp đặt | Trao đổi nghiệp vụ | UC-E01 / AC-08.01 |
| SD-09.02 | Khách hàng → Kỹ thuật | Thống nhất thời gian với kỹ thuật | Trao đổi nghiệp vụ | UC-E01 / AC-08.02 |
| SD-09.03 | Kỹ thuật → Meta Lift | Ghi thời gian đã thỏa thuận | Yêu cầu logic | UC-E01 / AC-08.01, AC-08.02 |
| SD-09.04 | Kỹ thuật → Meta Lift | Theo dõi và cập nhật tiến độ | Yêu cầu logic | UC-E01 / AC-08.03 |
| SD-09.05 | Kỹ thuật → Meta Lift | Hoàn thành chỉ mục checklist | Yêu cầu logic | UC-E03 / AC-08.04 |
| SD-09.06 | Kỹ thuật → Meta Lift | Yêu cầu xác nhận hoàn thành mốc | Yêu cầu logic | UC-E02 / AC-08.05 |
| SD-09.07 | Meta Lift → Meta Lift | Kiểm tra checklist của mốc | Tự xử lý | UC-E02, UC-E03 / AC-08.04, AC-08.05 |
| SD-09.08 | Meta Lift → Kỹ thuật | Mốc được ghi nhận hoàn thành | Phản hồi | UC-E02 / AC-08.05 |
| SD-09.09 | Meta Lift → Kỹ thuật | Mốc chưa được xác nhận | Phản hồi | UC-E02, UC-E03 / AC-08.04, AC-08.05 |
| SD-09.10 | Kỹ thuật → Meta Lift | Chốt hoàn thành lắp đặt | Yêu cầu logic | UC-E04 / AC-08.06 |
| SD-09.11 | Meta Lift → Kỹ thuật | Đã chốt hoàn thành lắp đặt | Phản hồi | UC-E04 / AC-08.06 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-09.01 | CL-23 · `InstallationPlan.agreeDuration(days)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-09.02 | CL-23 · `InstallationPlan.agreeDuration(days)` | Số ngày theo thỏa thuận hai bên. |
| SD-09.03 | CL-23 · `InstallationPlan.agreeDuration(days)` | agreedDays, agreedStart nếu có. |
| SD-09.04 | CL-23, CL-26 · `InstallationPlan.trackProgress(); ProgressUpdate.recordProgress()` | Thông tin tiến độ, thời điểm cập nhật. |
| SD-09.05 | CL-25 · `ChecklistItem.markCompleted()` | Chỉ mục thuộc mốc, completedAt. |
| SD-09.06 | CL-24 · `InstallationMilestone.confirmCompletion()` | Mốc đang xử lý. |
| SD-09.07 | CL-24 · `InstallationMilestone.isChecklistComplete()` | Danh mục hợp lệ và tất cả chỉ mục yêu cầu đã hoàn thành. |
| SD-09.08 | CL-24 · `InstallationMilestone.confirmCompletion()` | completedAt được ghi nhận. |
| SD-09.09 | CL-24 · `InstallationMilestone.isChecklistComplete()` | Tiếp tục hoàn thành chỉ mục; không chốt mốc. |
| SD-09.10 | CL-23 · `InstallationPlan.closeInstallation()` | Dự án, thời điểm hoàn thành thực tế. |
| SD-09.11 | CL-23 · `InstallationPlan` | completedAt. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-09-F01 | loop | [Trong thời gian lắp đặt / còn mốc yêu cầu] |
| SD-09-F02 | loop | [Còn chỉ mục chưa hoàn thành] |
| SD-09-F03 | alt | [Đủ checklist] ; [Thiếu checklist / chưa cấu hình] |
| SD-09-F04 | opt | [Lắp đặt hoàn thiện thực tế và đủ các mốc yêu cầu] |

### SD-10 — Nhắc lịch bảo trì / bảo hành

**BD:** F (D lần 2 trong BD)  
**Quy tắc:** BR-14  
**Lifeline:** Kỹ thuật, NotificationService, ReminderService, Meta Lift  
**Điều kiện đầu vào:** Có ServiceSchedule ngày D và kỹ thuật phụ trách; nguồn lịch chưa quy định.  
**Kết quả:** Kết thúc chuỗi nhắc, không đồng nghĩa đã bảo hành/bảo trì.  
**Ràng buộc phạm vi:** D−3, D−2, D−1 kế thừa AC/CD; BD không quy định gửi thêm ngày D, giờ gửi hoặc chu kỳ.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-10.01 | Meta Lift → ReminderService | Chuỗi nhắc từ lịch dịch vụ có sẵn | Sự kiện / bất đồng bộ | UC-F01 / AC-09.01 |
| SD-10.02 | ReminderService → ReminderService | Chờ và kiểm tra ngày nhắc | Tự xử lý | UC-F01 / AC-09.01 |
| SD-10.03 | ReminderService → NotificationService | Gửi nhắc bảo trì / bảo hành | Yêu cầu logic | UC-F01 / AC-09.02 |
| SD-10.04 | NotificationService → Kỹ thuật | Thông báo nhắc lịch dịch vụ | Sự kiện / bất đồng bộ | UC-F01 / AC-09.03 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-10.01 | CL-27, CL-28 · `ServiceSchedule.getServiceDate(); ReminderSeries.getDueDays()` | serviceDate D, serviceKind, kỹ thuật, dayCount=3; chuỗi chỉ gắn ServiceSchedule. |
| SD-10.02 | CL-28, CL-31 · `ReminderService.checkDue(series, day); ReminderSeries.isDue(day)` | Đến ngày nhắc và chưa gửi trong ngày. |
| SD-10.03 | CL-30, CL-31 · `ReminderService.sendDailyReminder(series); NotificationService.send(recipient, message)` | Lịch dịch vụ, kỹ thuật phụ trách. |
| SD-10.04 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-10-F01 | loop | [D−3, D−2, D−1 · mỗi ngày 1 lần] |

### SD-11 — Điều hành với trợ lý AI

**BD:** G  
**Quy tắc:** BR-15  
**Lifeline:** Admin, NotificationService, AIReviewService, Meta Lift  
**Điều kiện đầu vào:** Hệ thống đang vận hành, độc lập vòng đời một dự án.  
**Kết quả:** Admin nhận thông báo, khi cần đưa chỉ thị; hệ thống tiếp nhận chỉ thị, tiếp tục rà soát. Không mô tả tự thi hành.  
**Ràng buộc phạm vi:** Q12 xác nhận theo dõi tình huống Sale/Kỹ thuật/Khách hàng và cách phản hồi nhẹ nhàng, nữ tính. Cụm “rà soát liên tục 1h” chưa rõ nghĩa; điều kiện cần chỉ thị, quyền, xử lý đồng thời, thời hạn chờ và hành động sau chỉ thị còn mở.

| Mã | Nguồn → Đích | Thông điệp | Loại | UC / AC |
|---|---|---|---|---|
| SD-11.01 | AIReviewService → AIReviewService | Rà soát và quét tình hình liên tục | Tự xử lý | UC-G01 / AC-10.01 |
| SD-11.02 | AIReviewService → Meta Lift | Ghi nhận tình hình phát hiện | Yêu cầu logic | UC-G01 / AC-10.01 |
| SD-11.03 | AIReviewService → NotificationService | Gửi thông báo tình hình Admin | Yêu cầu logic | UC-G01 / AC-10.02 |
| SD-11.04 | NotificationService → Admin | Thông báo tình hình | Sự kiện / bất đồng bộ | UC-G01 / AC-10.03 |
| SD-11.05 | AIReviewService → Meta Lift | Ghi yêu cầu chỉ thị | Yêu cầu logic | UC-G01 / AC-10.02 |
| SD-11.06 | AIReviewService → NotificationService | Chuyển câu hỏi cho Admin | Yêu cầu logic | UC-G01 / AC-10.02 |
| SD-11.07 | NotificationService → Admin | Yêu cầu chỉ thị | Sự kiện / bất đồng bộ | UC-G01 / AC-10.03 |
| SD-11.08 | AIReviewService → AIReviewService | Chờ chỉ thị của Admin | Tự xử lý | UC-G01 / AC-10.02 |
| SD-11.09 | Admin → Meta Lift | Đưa chỉ thị cho trợ lý AI | Yêu cầu logic | UC-G02 / AC-10.04 |
| SD-11.10 | Meta Lift → AIReviewService | Tiếp nhận chỉ thị Admin | Sự kiện / bất đồng bộ | UC-G02 / AC-10.05 |

**Dữ liệu và ánh xạ Class Diagram**

| Thông điệp | Lớp / hành vi CD | Dữ liệu, điều kiện hoặc kết quả |
|---|---|---|
| SD-11.01 | CL-32 · `AIReviewService.scanOperations()` | Nguồn dữ liệu và tần suất chưa đặc tả. |
| SD-11.02 | CL-33 · `AIReviewFinding` | summary, detectedAt. |
| SD-11.03 | CL-30, CL-32 · `AIReviewService.notifyAdmin(finding); NotificationService.send(recipient, message)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-11.04 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-11.05 | CL-32, CL-33 · `AIReviewFinding.requiresInstruction(); AIReviewService.requestInstruction(finding)` | AIInstructionRequest: question, requestedAt; gắn finding. |
| SD-11.06 | CL-30 · `NotificationService.send(recipient, message)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-11.07 | CL-29 · `Notification.markSent(at)` | Kết quả hoặc thông tin theo thông điệp tương ứng. |
| SD-11.08 | CL-34 · `AIInstructionRequest.isWaiting()` | Không tự phê duyệt hoặc tự thi hành trong thời gian chờ. |
| SD-11.09 | CL-35 · `AdminInstruction.recordInstruction()` | content, issuedAt, Admin, yêu cầu tương ứng. |
| SD-11.10 | CL-32 · `AIReviewService.receiveInstruction(instruction)` | Kết thúc chờ của yêu cầu; hành động tiếp theo ngoài phạm vi. |

**Điều kiện fragment**

| Mã | Loại | Điều kiện / operand |
|---|---|---|
| SD-11-F01 | loop | [Hệ thống đang vận hành] |
| SD-11-F02 | opt | [Có tình hình cần thông báo] |
| SD-11-F03 | opt | [Tình hình cần chỉ thị Admin] |

## 4. Ma trận truy vết Use Case → Sequence Diagram

| UC | Chức năng | Thông điệp SD |
|---|---|---|
| UC-A01 | Tiếp nhận dữ liệu khách hàng | SD-01.01, SD-01.02 |
| UC-B01 | Chăm sóc khách hàng | SD-01.03, SD-01.04 |
| UC-B02 | Lưu cuộc trò chuyện | SD-01.05, SD-02.01 |
| UC-B03 | Yêu cầu tạo hợp đồng và lập lịch ký | SD-03.01, SD-03.02; bước xin Admin duyệt được thể hiện trong UC-B03/AC-03 và là tiền điều kiện của SD-03 |
| UC-B04 | Xác nhận đã ký hợp đồng | SD-03.03, SD-03.05, SD-03.06, SD-03.07 |
| UC-B05 | Lưu ảnh minh chứng ký | SD-03.04, SD-03.05, SD-03.06 |
| UC-B06 | Đánh giá chăm sóc và chấm điểm | SD-02.02, SD-02.03 |
| UC-B07 | Phân loại tiềm năng khách hàng | SD-02.04, SD-02.06 |
| UC-B08 | Phân tích cảm xúc và đề xuất tiếp cận | SD-02.05, SD-02.06 |
| UC-B09 | Nhận thông báo và gợi ý chăm sóc | SD-02.07, SD-02.08 |
| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | SD-04.01, SD-04.02, SD-04.03, SD-04.04 |
| UC-C02 | Gửi yêu cầu dự án cho Admin | SD-04.05, SD-04.06 |
| UC-C03 | Phân công kỹ thuật | SD-04.06, SD-04.07, SD-04.08 |
| UC-C04 | Theo dõi và hỗ trợ bàn giao | SD-06.01, SD-06.07, SD-06.08 |
| UC-C05 | Nhận dự án và lên lịch khảo sát | SD-04.08, SD-05.01, SD-05.02 |
| UC-C06 | Nhận thông báo khảo sát | SD-05.03, SD-05.04, SD-05.05 |
| UC-C07 | Xem thông tin kỹ thuật | SD-06.02, SD-06.03 |
| UC-C08 | Liên hệ kỹ thuật | SD-06.04, SD-06.06 |
| UC-C09 | Ghi âm cuộc gọi qua app | SD-06.05 |
| UC-C10 | Ghi nhận khảo sát ban đầu | SD-05.06, SD-05.07, SD-05.08 |
| UC-C11 | Lên lịch làm hố pit | SD-05.09, SD-05.10 |
| UC-D01 | Nhận nhắc lịch kiểm tra | SD-07.01, SD-07.02, SD-07.03, SD-07.04 |
| UC-D02 | Kiểm tra công trình | SD-08.05, SD-08.13 |
| UC-D03 | Xác minh vị trí tại công trình | SD-08.03, SD-08.04 |
| UC-D04 | Cập nhật số đo và hiện trạng | SD-08.06, SD-08.07 |
| UC-D05 | Xem vị trí và chỉ đường | SD-08.01, SD-08.02 |
| UC-D06 | Hẹn lịch kiểm tra tiếp theo | SD-08.08 |
| UC-D07 | Đánh giá buổi làm việc của kỹ thuật | SD-08.11, SD-08.12 |
| UC-D08 | Hoàn thành báo cáo xây dựng tại OH | SD-08.09, SD-08.10 |
| UC-E01 | Theo dõi tiến độ lắp đặt | SD-09.01, SD-09.02, SD-09.03, SD-09.04 |
| UC-E02 | Xác nhận hoàn thành mốc lắp đặt | SD-09.06, SD-09.07, SD-09.08, SD-09.09 |
| UC-E03 | Hoàn thành checklist kỹ thuật | SD-09.05, SD-09.07, SD-09.09 |
| UC-E04 | Chốt hoàn thành lắp đặt | SD-09.10, SD-09.11 |
| UC-F01 | Nhận nhắc lịch bảo trì/bảo hành | SD-10.01, SD-10.02, SD-10.03, SD-10.04 |
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | SD-11.01, SD-11.02, SD-11.03, SD-11.04, SD-11.05, SD-11.06, SD-11.07, SD-11.08 |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | SD-11.09, SD-11.10 |

## 5. Ma trận truy vết Activity Diagram → Sequence Diagram

| AC | Hành động | Thông điệp SD |
|---|---|---|
| AC-02.01 | Tiếp nhận dữ liệu khách hàng | SD-01.01, SD-01.02 |
| AC-02.02 | Gọi điện hoặc nhắn tin chăm sóc khách hàng | SD-01.03, SD-01.04 |
| AC-02.03 | Lưu cuộc trò chuyện làm bằng chứng | SD-01.05, SD-02.01 |
| AC-02.04 | Đánh giá chăm sóc, chấm điểm có minh chứng | SD-02.02, SD-02.03 |
| AC-02.05 | Tự phân loại tiềm năng khách hàng | SD-02.04, SD-02.06 |
| AC-02.06 | Phân tích cảm xúc và đề xuất cách tiếp cận | SD-02.05, SD-02.06 |
| AC-02.07 | Thông báo tình trạng khách và gợi ý tiếp cận | SD-02.07 |
| AC-02.08 | Nhận thông báo và gợi ý chăm sóc | SD-02.08 |
| AC-03.01 | Nhập ngày đến ký hợp đồng | SD-03.01, SD-03.02 |
| AC-03.02 | Đến ngày ký và thực hiện ký | SD-03.03 |
| AC-03.03 | Chụp ảnh khi ký làm minh chứng | SD-03.04 |
| AC-03.04 | Xác nhận đã ký, cung cấp ảnh minh chứng | SD-03.05 |
| AC-03.05 | Lưu nhật ký hợp đồng: ngày ký, xác nhận, ảnh | SD-03.06, SD-03.07 |
| AC-04.01 | Hỗ trợ tải app, đăng ký nhận dự án | SD-04.01 |
| AC-04.02 | Đăng ký tài khoản nhận dự án | SD-04.02 |
| AC-04.03 | Liên kết tài khoản khách với dự án | SD-04.03, SD-04.04 |
| AC-04.04 | Điền thông tin chi tiết chủ nhà và gửi yêu cầu cho Admin | SD-04.05, SD-04.06 |
| AC-04.05 | Nhận yêu cầu và phân công kỹ thuật | SD-04.06, SD-04.07 |
| AC-04.06 | Chuyển yêu cầu dự án đã phân công cho kỹ thuật | SD-04.08 |
| AC-05.01 | Nhận dự án và lên lịch khảo sát | SD-05.01, SD-05.02 |
| AC-05.02 | Gửi thông báo khảo sát cho Sale và chủ nhà | SD-05.03 |
| AC-05.03 | Nhận thông báo khảo sát | SD-05.04 |
| AC-05.04 | Nhận thông báo khảo sát | SD-05.05 |
| AC-05.05 | Đến ngày: khảo sát và đo đạc công trình | SD-05.06 |
| AC-05.06 | Cập nhật thông tin và khai báo hiện trạng | SD-05.07, SD-05.08 |
| AC-05.07 | Lên lịch làm hố pit | SD-05.09, SD-05.10 |
| AC-06.01 | Theo dõi và hỗ trợ khách trong bàn giao | SD-06.01 |
| AC-06.02 | Xem thông tin kỹ thuật phụ trách trên app | SD-06.02, SD-06.03 |
| AC-06.03 | Chủ động liên hệ kỹ thuật | SD-06.04, SD-06.06 |
| AC-06.04 | Ghi âm cuộc gọi qua app | SD-06.05 |
| AC-06.05 | Kết thúc trách nhiệm hỗ trợ bàn giao | SD-06.07, SD-06.08 |
| AC-07.01 | Chờ đến ngày nhắc trong chuỗi 3 ngày | SD-07.01, SD-07.02 |
| AC-07.02 | Gửi một thông báo nhắc lịch trong ngày | SD-07.03 |
| AC-07.03 | Nhận nhắc lịch kiểm tra | SD-07.04 |
| AC-07.04 | Đến lịch: xem vị trí, chỉ đường tới công trình | SD-08.01, SD-08.02 |
| AC-07.05 | Xác minh vị trí đến đúng công trình | SD-08.03, SD-08.04 |
| AC-07.06 | Khảo sát và đo đạc công trình | SD-08.05, SD-08.13 |
| AC-07.07 | Cập nhật số đo và hiện trạng | SD-08.06, SD-08.07 |
| AC-07.08 | Nhận xét thái độ làm việc theo mức độ hài lòng | SD-08.11, SD-08.12 |
| AC-07.09 | Hẹn ngày kiểm tra tiếp theo | SD-08.08 |
| AC-07.10 | Hoàn thành báo cáo quá trình xây dựng tại OH | SD-08.09, SD-08.10 |
| AC-08.01 | Thống nhất thời gian lắp đặt với khách | SD-09.01, SD-09.03 |
| AC-08.02 | Thỏa thuận thời gian lắp đặt với kỹ thuật | SD-09.02, SD-09.03 |
| AC-08.03 | Theo dõi sát tiến độ lắp đặt dự án | SD-09.04 |
| AC-08.04 | Hoàn thành các chỉ mục checklist của mốc | SD-09.05, SD-09.07, SD-09.09 |
| AC-08.05 | Xác nhận hoàn thành mốc | SD-09.06, SD-09.07, SD-09.08, SD-09.09 |
| AC-08.06 | Chốt hoàn thành lắp đặt vào hệ thống | SD-09.10, SD-09.11 |
| AC-09.01 | Chờ đến ngày nhắc trước lịch dịch vụ | SD-10.01, SD-10.02 |
| AC-09.02 | Gửi thông báo nhắc bảo trì/bảo hành | SD-10.03 |
| AC-09.03 | Nhận nhắc lịch dịch vụ | SD-10.04 |
| AC-10.01 | Rà soát và quét tình hình liên tục | SD-11.01, SD-11.02 |
| AC-10.02 | Thông báo tình hình cho Admin | SD-11.03, SD-11.04 |
| AC-10.06 | Hỏi và chờ chỉ thị khi cần | SD-11.05, SD-11.06, SD-11.07, SD-11.08 |
| AC-10.03 | Nhận thông báo và yêu cầu chỉ thị | SD-11.04, SD-11.07 |
| AC-10.04 | Đưa chỉ thị cho trợ lý AI | SD-11.09 |
| AC-10.05 | Nhận chỉ thị; xử lý sau đó chưa được BD xác định | SD-11.10 |

## 6. Quy tắc nghiệp vụ và truy vết BD

| BR | BD | Nội dung | SD |
|---|---|---|---|
| BR-01 | A | Hồ sơ có SĐT, họ tên, tuổi, địa chỉ, mục tiêu, đánh giá tiềm năng ban đầu. | SD-01 |
| BR-02 | B.1, B.4 | Lưu cuộc trò chuyện; chấm điểm, đánh giá chi tiết có minh chứng. | SD-01, SD-02 |
| BR-03 | B.2–B.3 | Tự phân loại tiềm năng, phân tích cảm xúc, gợi ý tiếp cận và thông báo Sale. | SD-01, SD-02 |
| BR-04 | B.5 | Nhập ngày ký, xác nhận sau ký thực tế, có ảnh lúc ký. | SD-03 |
| BR-05 | C.1–C.2 | Hồ sơ chủ nhà và Admin phân công; liên kết khách là BD-C.1/UC-C01 riêng. | SD-04 |
| BR-06 | C.3–C.5 | Sale hỗ trợ đến khi khách kết nối được; lịch khảo sát thông báo Sale và chủ nhà. | SD-04, SD-05, SD-06 |
| BR-07 | C.5 | Ghi âm có điều kiện khi gọi qua app và sử dụng ghi âm. | SD-06 |
| BR-08 | D.1 | Nhắc lịch kiểm tra trong ba ngày trước sự kiện, một lần/ngày; giờ/múi giờ và mốc kích hoạt còn mở. | SD-07 |
| BR-09 | D.2 | Định vị, chỉ đường, xác minh tới đúng công trình. | SD-08 |
| BR-10 | D.2 | Sau mỗi buổi, khách nhận xét thái độ và mức hài lòng; không chặn tiến độ theo AC. | SD-08 |
| BR-11 | D.3–D.4 | Lặp lịch–nhắc–đo đạc–cập nhật–hẹn tới OH; báo cáo hoàn thiện xây dựng. | SD-07, SD-08 |
| BR-12 | E.1–E.2 | Thời gian theo thỏa thuận; mốc chỉ hoàn thành khi đủ checklist hợp lệ. | SD-09 |
| BR-13 | E.3 | Chốt hệ thống sau hoàn thiện lắp đặt thực tế. | SD-09 |
| BR-14 | F (D lần 2) | Nhắc bảo hành trước 3 ngày, liên tục từng ngày. | SD-10 |
| BR-15 | G | AI rà soát liên tục, thông báo, hỏi, chờ chỉ thị Admin; không tự thi hành. | SD-11 |

BD C.6 được thể hiện trực tiếp tại SD-05 (UC-C10, UC-C11) dù không có BR độc lập trong UC. BD 0 được thể hiện qua bốn tác nhân ACT-01–04.

## 7. Truy vết lớp nghiệp vụ

Các lớp được tham chiếu qua lifeline hoặc thông điệp. Không bắt buộc mọi association tĩnh xuất hiện như một thông điệp.

| Mã lớp | Tên lớp | SD tham chiếu |
|---|---|---|
| CL-01 | `UserAccount` | SD-01, SD-04, SD-06 |
| CL-02 | `Lead` | SD-01 |
| CL-03 | `SigningRecord` | SD-03 |
| CL-04 | `SigningPhoto` | SD-03 |
| CL-05 | `Conversation` | SD-01, SD-02 |
| CL-06 | `CareEvaluation` | SD-02 |
| CL-07 | `CustomerInsight` | SD-02 |
| CL-08 | `CareAnalysisService` | SD-02 |
| CL-09 | `Project` | SD-04 |
| CL-10 | `ProjectRequest` | SD-04 |
| CL-11 | `CustomerProjectLink` | SD-04 |
| CL-12 | `TechnicalAssignment` | SD-04, SD-06 |
| CL-13 | `HandoverSupport` | SD-06 |
| CL-14 | `TechnicalContact` | SD-06 |
| CL-15 | `Site` | SD-08 |
| CL-16 | `VisitSchedule` | SD-05, SD-07, SD-08 |
| CL-17 | `SiteVisit` | SD-05, SD-08 |
| CL-18 | `LocationCheck` | SD-08 |
| CL-19 | `SiteCondition` | SD-05, SD-08 |
| CL-20 | `VisitFeedback` | SD-08 |
| CL-21 | `ConstructionReport` | SD-08 |
| CL-22 | `DirectionService` | SD-08 |
| CL-23 | `InstallationPlan` | SD-09 |
| CL-24 | `InstallationMilestone` | SD-09 |
| CL-25 | `ChecklistItem` | SD-09 |
| CL-26 | `ProgressUpdate` | SD-09 |
| CL-27 | `ServiceSchedule` | SD-10 |
| CL-28 | `ReminderSeries` | SD-07, SD-10 |
| CL-29 | `Notification` | SD-02, SD-05, SD-07, SD-10, SD-11 |
| CL-30 | `NotificationService` | SD-02, SD-05, SD-07, SD-10, SD-11 |
| CL-31 | `ReminderService` | SD-07, SD-10 |
| CL-32 | `AIReviewService` | SD-11 |
| CL-33 | `AIReviewFinding` | SD-11 |
| CL-34 | `AIInstructionRequest` | SD-11 |
| CL-35 | `AdminInstruction` | SD-11 |

## 8. Giới hạn đặc tả nghiệp vụ và thiết kế logic

| Hạng mục | Phạm vi thể hiện |
|---|---|
| Nguồn dữ liệu và phân bổ | Admin Sale quản lý Sale; nguồn/nhập hồ sơ và quy tắc phân bổ chưa xác định. |
| Gọi điện, nhắn tin và ghi âm | Q02 xác nhận kênh nghiệp vụ, tổng đài Asterisk tự quản, thông báo/đồng ý và quyền. Căn cứ pháp lý cụ thể, thời hạn lưu trữ và khả năng tích hợp thực tế vẫn mở. |
| Phân tích AI chăm sóc | V1.1 ghi Q03 đã được duyệt nhưng nguồn xác nhận không có trong checkout; trạng thái đang chờ xác minh tại OI-Q03; độ chính xác của mô hình AI khi vận hành thực tế chưa được kiểm chứng. Mảnh tương tác song song chỉ thể hiện không có thứ tự bắt buộc giữa đánh giá chăm sóc và phân tích khách. |
| Ký và dự án | Q04: ảnh lỗi làm hồ sơ chưa duyệt, Sale gửi lại. Q05: yêu cầu tạo hợp đồng phải được Admin duyệt trước ký; một dự án tương ứng một hợp đồng và có thể nhiều thang/công trình. Mô hình yêu cầu/hợp đồng/ký và trạng thái chi tiết còn mở tại M-01. |
| Lắp đặt | Q05 xác nhận một dự án có thể có nhiều thang/công trình; đơn vị kế hoạch và quan hệ Project/Site/Thang còn mở tại M-02. |
| Bàn giao | Q06: Kỹ thuật xác nhận liên hệ; Admin phân công/thay đổi. Bằng chứng và lịch sử thay đổi chưa xác định. |
| Khảo sát và GPS | Q07 xác nhận đổi/hủy lịch cần Admin duyệt và Admin đặt lịch mới; giờ, múi giờ, lịch sử và xử lý chuỗi cũ còn mở. Q08 xác nhận ngưỡng 50 m/duyệt ngoại lệ; tọa độ gốc và phép tính còn mở. |
| OH, đánh giá, lắp đặt | Không đặt mẫu báo cáo, thang hài lòng, danh mục checklist hay nghiệm thu mới. Chốt OH và đủ checklist giữ theo AC/CD. |
| Bảo trì/bảo hành | Bảo trì là hỗ trợ sau bảo hành; tại nghiệm thu ghi còn/hết hiệu lực. Mốc “đến lượt”, chu kỳ, lịch và quy trình hoàn tất còn mở. |
| AI điều hành | Theo dõi vấn đề từ Sale/Kỹ thuật/Khách hàng và phản hồi nhẹ nhàng, nữ tính. Nghĩa “1h”, điều kiện, xử lý đồng thời, quyền và hành động sau chỉ thị còn mở; AI không tự thi hành chỉ thị. |
| Tài khoản và nhật ký kiểm toán | Q13 xác nhận một vai trò/tài khoản, phạm vi xem theo dự án, Admin xem toàn bộ và nhật ký ghi thời điểm/tài khoản/vai trò/nội dung thao tác. Cơ chế đăng nhập, ma trận quyền, phạm vi sự kiện ghi, bảo vệ và thời hạn lưu còn mở. |
| Kiến trúc và kỹ thuật | Đường sống Meta Lift, thông điệp yêu cầu/phản hồi và các tham chiếu là cách phân rã logic của SD. Không ấn định API, hệ quản trị cơ sở dữ liệu, khung lập trình, phân quyền theo vai trò, thời hạn chờ, thử lại hoặc cách triển khai tích hợp. |

## 9. Kiểm định và giới hạn

Kết quả cấu trúc trang, thông điệp, mảnh tương tác và truy vết: [VerificationResults.json](../../verification/VerificationResults.json), [QAReport.md](../../verification/QAReport.md). Rà soát trực quan 11 trang bị chặn; xem [RenderReview.md](../../verification/RenderReview.md).

## Trang provenance V1.2

Draw.io đi kèm mở đầu bằng trang provenance. Các trang sau giữ nội dung mô hình V1.1 để rà soát; chi tiết dựa trên Q/decision không được nâng thành yêu cầu đã duyệt.
