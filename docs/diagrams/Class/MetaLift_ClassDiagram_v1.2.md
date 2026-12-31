# META LIFT — Đặc tả Class Diagram

> **V1.2 là bản ứng viên rà soát.** Mô hình dưới đây kế thừa V1.1. Mọi chi tiết gắn với Q01–Q13 hoặc decision record không có trong checkout đều chưa được xác minh và không được phê duyệt bởi bản sao này. Xem [OI-QA-001](../../governance/OpenIssues.md#oi-qa-001) và [Readiness Matrix](../../governance/ReadinessMatrix.md).

**DocID:** ML-CD-01 · **Phiên bản:** 1.2 ứng viên rà soát · **Nguồn mô hình:** V1.1 inherited; provenance review pending
**Ngày cập nhật:** 2026-12-26 · **Phạm vi:** Thiết kế logic
**Nguồn BD:** [Basic Design V1.2 candidate](../../business/BasicDesign.md), dựa trên nguồn chính thức [docs/bd/0.bd.md](../../bd/0.bd.md). Không tìm thấy bd.txt.
**Biểu đồ đi kèm:** [MetaLift_ClassDiagram_v1.2.drawio](MetaLift_ClassDiagram_v1.2.drawio)
**Tình trạng:** Ứng viên rà soát; chưa được phê duyệt phát hành.  
**Theo dõi:** [DecisionLog](../../governance/DecisionLog.md) · [OpenIssues](../../governance/OpenIssues.md) · [ReadinessMatrix](../../governance/ReadinessMatrix.md).

## 1. Nguồn, mục tiêu và phạm vi

Nguồn nghiệp vụ là [Basic Design V1.2 candidate](../../business/BasicDesign.md), dựa trên [docs/bd/0.bd.md](../../bd/0.bd.md) đã được xác nhận là nguồn chính thức hiện có. Không tìm thấy bd.txt. CD mô tả lớp logic, không phải ERD, mô hình dữ liệu vật lý, API hoặc RBAC.

Kiểu, phương thức, bội số và phân rã là đề xuất mô hình, không phải mô hình dữ liệu vật lý. Q05 xác nhận một dự án tương ứng một hợp đồng và có thể có nhiều thang/công trình. R-27 được cập nhật để cho phép nhiều công trình; R-13 và R-40 vẫn cần rà soát trước DD.

## 2. Quy ước đọc biểu đồ

Trang 01 rút gọn lớp và quan hệ; các trang sau thể hiện thuộc tính/phương thức. Mã CL/R giữ nguyên khi lặp; hình và đường nối đều chỉnh sửa được.

| Ký hiệu | Ý nghĩa |
|---|---|
| `«entity»` | Lớp dữ liệu/trạng thái nghiệp vụ (không đồng nghĩa một bảng DB). |
| `«service»` | Lớp điều phối/xử lý logic; không lưu trạng thái nghiệp vụ trong chính lớp service. |
| `− attribute: Type` | Thuộc tính private ở mức thiết kế. |
| `+ method(...)` | Hành vi public ở mức thiết kế; tên tham số gợi ý, chữ ký kiểu trả về chưa phải hợp đồng API. |
| Nét liền | Association; không biểu thị thứ tự thời gian hoặc hướng gọi phương thức. |
| Nét đứt, mũi tên mở | Dependency từ lớp sử dụng đến lớp được sử dụng. Không có bội số. |
| Hình thoi đen | Composition; đầu thoi nằm ở lớp sở hữu (mốc lắp đặt chứa chỉ mục). Không quyết định SQL cascade delete. |
| `0..1`, `1`, `0..*` | Số đối tượng ở **đầu có bội số**, tính với một đối tượng ở đầu đối diện. |
| `[0..1]`, `[1..*]` sau kiểu thuộc tính | Giá trị tùy chọn, hoặc tập giá trị bắt buộc ít nhất một phần tử. |
| `{xor}` | Một chuỗi nhắc liên kết đúng một trong hai nguồn lịch. |

Không dùng kế thừa UserAccount thành bốn lớp vì BD chỉ định vai trò, không đặc tả hành vi đa hình hay tính loại trừ vai trò. Dùng `role: Role` một giá trị trên mỗi tài khoản theo Q13; quyền chi tiết theo vai trò và cấp Admin vẫn còn mở. AI là chức năng nội bộ, không phải vai trò/tài khoản thứ năm.

## 3. Danh mục trang

| Mã | Tên trang | Phạm vi | Số lớp hiển thị | Số quan hệ |
|---|---|---|---:|---:|
| CD-01 | Tổng quan mô hình | BD A–G • Các lớp trụ cột (rút gọn, không phải toàn bộ quan hệ) | 15 | 14 |
| CD-02 | Vai trò, dữ liệu và ký hợp đồng | BD 0, A, B.5 / UC-A01, B03–B05 / AC-02, AC-03 | 4 | 4 |
| CD-03 | Chăm sóc và phân tích AI | BD B.1–B.4 / UC-B01, B02, B06–B09 / AC-02 | 7 | 8 |
| CD-04 | Bàn giao và phân công | BD C.1–C.2 / UC-C01–C03 / AC-04 | 6 | 8 |
| CD-05 | Hỗ trợ và kết nối kỹ thuật | BD C.4–C.5 / UC-C04, C07–C09 / AC-06 | 5 | 7 |
| CD-06 | Khảo sát và hiện trạng | BD C.3, C.6, D.2–D.3 / UC-C05, C10, C11, D02–D06 / AC-05, AC-07 | 9 | 8 |
| CD-07 | Đánh giá buổi và báo cáo OH | BD D.2–D.4 / UC-D07, D08 / AC-07 | 6 | 7 |
| CD-08 | Lắp đặt và checklist | BD E / UC-E01–E04 / AC-08 | 7 | 6 |
| CD-09 | Lịch dịch vụ và chuỗi nhắc | BD D.1, F / UC-D01, F01 / AC-07, AC-09 | 8 | 8 |
| CD-10 | Thông báo theo nghiệp vụ | BD B.3, C.4, D.1, F, G / UC-B09, C06, D01, F01, G01 / AC-02, 05, 07, 09, 10 | 8 | 7 |
| CD-11 | Điều hành với trợ lý AI | BD G / UC-G01, G02 / AC-10 | 7 | 8 |

**Toàn bộ mô hình:** 35 lớp duy nhất (30 entity và 5 service), 64 quan hệ duy nhất (52 association, 11 dependency, 1 composition). Không cộng số lớp/quan hệ lặp ở các trang. Trang tổng quan không bổ sung quan hệ mới.

## 4. Danh mục lớp và đặc tả chi tiết

### CL-01 — UserAccount · Tài khoản người dùng

**Loại:** `entity` · **Trang:** CD-02, CD-03, CD-04, CD-05, CD-06, CD-07, CD-08, CD-10, CD-11  
**Truy vết:** UC-A01, UC-B01, UC-B09, UC-C01, UC-C02, UC-C03, UC-C04, UC-C06, UC-C07, UC-C08, UC-D07, UC-D08, UC-E01, UC-G02

Đại diện bốn vai trò Sale, Admin, Kỹ thuật, Khách hàng; chưa thiết kế đăng nhập/RBAC chi tiết.

**Thuộc tính**

- `id: Identifier`
- `displayName: String`
- `role: Role`

**Phương thức**

- `hasRole(role): Boolean`
- `registerCustomer()`

### CL-02 — Lead · Hồ sơ khách tiềm năng

**Loại:** `entity` · **Trang:** CD-02, CD-03  
**Truy vết:** UC-A01, UC-B01

Lưu sáu trường BD A; hồ sơ tồn tại trước tài khoản khách. Sale tiếp nhận; nguồn/người nhập chưa rõ.

**Thuộc tính**

- `id: Identifier`
- `phone: String`
- `fullName: String`
- `age: Integer`
- `address: String`
- `objective: String`
- `initialPotential: String`

**Phương thức**

- `receiveData()`
- `updateProfile()`

### CL-03 — SigningRecord · Nhật ký ký hợp đồng

**Loại:** `entity` · **Trang:** CD-02, CD-04  
**Truy vết:** UC-B03, UC-B04, UC-B05

Ghi lịch và xác nhận ký thực tế có ảnh; không phải mô hình toàn bộ hợp đồng pháp lý.

**Thuộc tính**

- `id: Identifier`
- `plannedDate: Date`
- `signedAt: DateTime [0..1]`
- `confirmedAt: DateTime [0..1]`

**Phương thức**

- `scheduleSigning(date)`
- `confirmSigned(at, photos)`

### CL-04 — SigningPhoto · Ảnh minh chứng ký

**Loại:** `entity` · **Trang:** CD-02  
**Truy vết:** UC-B04, UC-B05

Ảnh chụp khi ký, làm minh chứng bắt buộc trước xác nhận.

**Thuộc tính**

- `id: Identifier`
- `mediaRef: String`
- `capturedAt: DateTime`

**Phương thức**

- `attachToSigning()`

### CL-05 — Conversation · Cuộc trò chuyện Sale–khách

**Loại:** `entity` · **Trang:** CD-03  
**Truy vết:** UC-B01, UC-B02, UC-B06, UC-B07

Bằng chứng cuộc gọi/tin nhắn đã thu thập được; không cam kết thu âm ngoài app.

**Thuộc tính**

- `id: Identifier`
- `kind: ConversationKind`
- `channel: String`
- `occurredAt: DateTime`
- `contentRef: String`

**Phương thức**

- `recordContent(ref)`

### CL-06 — CareEvaluation · Đánh giá chăm sóc

**Loại:** `entity` · **Trang:** CD-03  
**Truy vết:** UC-B06

Kết quả chấm điểm Sale có bằng chứng theo tiêu chí/điểm/ngưỡng trong ML-CAF-01 Q03 đã được duyệt. Chi tiết lưu phiên bản tiêu chí và kết quả hiện hành cần được thiết kế.

**Thuộc tính**

- `id: Identifier`
- `score: Decimal`
- `meetsRequirement: Boolean`
- `details: Text`
- `evidenceRefs: EvidenceRef [1..*]`
- `evaluatedAt: DateTime`

**Phương thức**

- `recordEvaluation()`

### CL-07 — CustomerInsight · Phân tích khách hàng

**Loại:** `entity` · **Trang:** CD-03, CD-10  
**Truy vết:** UC-B07, UC-B08, UC-B09

Lưu phân loại tiềm năng, cảm xúc và đề xuất tiếp cận theo ML-CAF-01 Q03 đã được duyệt; không hàm ý đây là kết luận chắc chắn về tâm lý khách.

**Thuộc tính**

- `id: Identifier`
- `potential: String`
- `sentiment: String`
- `approachAdvice: Text`
- `analyzedAt: DateTime`

**Phương thức**

- `recordInsight()`

### CL-08 — CareAnalysisService · Xử lý AI chăm sóc

**Loại:** `service` · **Trang:** CD-03  
**Truy vết:** UC-B06, UC-B07, UC-B08, UC-B09

Thực hiện phân tích sau khi có nội dung, có thể bất đồng bộ; không cố định thuật toán.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `evaluate(c): CareEvaluation`
- `analyzeCustomer(c): CustomerInsight`
- `notifySale(insight)`

### CL-09 — Project · Dự án thang máy

**Loại:** `entity` · **Trang:** CD-04, CD-05, CD-06, CD-08, CD-09  
**Truy vết:** UC-C01, UC-C02, UC-C07, UC-C08

Đầu mối liên kết các giai đoạn; không quy định người tạo, trạng thái chi tiết hay phát sinh tự động sau ký.

**Thuộc tính**

- `id: Identifier`
- `createdAt: DateTime`

**Phương thức**

- `viewProgress()`

### CL-10 — ProjectRequest · Yêu cầu bàn giao

**Loại:** `entity` · **Trang:** CD-04  
**Truy vết:** UC-C02, UC-C03, UC-C07

Hồ sơ yêu cầu bàn giao chủ nhà để Admin phân công. Q05 bổ sung yêu cầu tạo hợp đồng trước khi ký; bước duyệt hợp đồng không đồng nghĩa duyệt ProjectRequest. Trường bắt buộc của ProjectRequest vẫn chưa khóa.

**Thuộc tính**

- `id: Identifier`
- `ownerDetails: Record`
- `submittedAt: DateTime [0..1]`

**Phương thức**

- `submitToAdmin()`

### CL-11 — CustomerProjectLink · Liên kết tài khoản–dự án

**Loại:** `entity` · **Trang:** CD-04  
**Truy vết:** UC-C01

Cho khách đã đăng ký nhận dự án theo dõi; cơ chế xác minh và người tạo hồ sơ chưa chốt.

**Thuộc tính**

- `id: Identifier`
- `linkedAt: DateTime`

**Phương thức**

- `linkCustomer()`

### CL-12 — TechnicalAssignment · Phân công kỹ thuật

**Loại:** `entity` · **Trang:** CD-04, CD-05, CD-06, CD-08, CD-09  
**Truy vết:** UC-C03, UC-C05, UC-C07, UC-C08, UC-E01

Ghi nhận kỹ thuật và Admin thực hiện phân công; lịch sử nhiều bản ghi là đề xuất mô hình, quy tắc đổi người chưa chốt.

**Thuộc tính**

- `id: Identifier`
- `assignedAt: DateTime`

**Phương thức**

- `assignTechnician()`
- `viewTechnician()`

### CL-13 — HandoverSupport · Theo dõi hỗ trợ bàn giao

**Loại:** `entity` · **Trang:** CD-05  
**Truy vết:** UC-C04

Sale hỗ trợ đến khi khách liên hệ được kỹ thuật; không chặn khảo sát.

**Thuộc tính**

- `id: Identifier`
- `startedAt: DateTime`
- `endedAt: DateTime [0..1]`

**Phương thức**

- `continueSupport()`
- `closeAfterContact(contact)`

### CL-14 — TechnicalContact · Liên hệ khách–kỹ thuật

**Loại:** `entity` · **Trang:** CD-05  
**Truy vết:** UC-C04, UC-C08, UC-C09

Khách xem và liên hệ kỹ thuật; ghi âm tùy chọn nếu gọi qua app. Cách xác định thành công chưa chốt.

**Thuộc tính**

- `id: Identifier`
- `channel: String`
- `viaApp: Boolean`
- `occurredAt: DateTime`
- `connected: Boolean [0..1]`
- `audioRef: String [0..1]`

**Phương thức**

- `initiateContact()`
- `recordOutcome()`
- `attachRecording(ref)`

### CL-15 — Site · Công trình

**Loại:** `entity` · **Trang:** CD-06, CD-07  
**Truy vết:** UC-C05, UC-C10, UC-C11, UC-D03, UC-D05, UC-D06, UC-D08

Địa chỉ và tọa độ phục vụ chỉ đường/xác minh; ngưỡng Q08 là 50 m, còn nguồn tọa độ và cách tính cần được xác định.

**Thuộc tính**

- `id: Identifier`
- `address: String`
- `latitude: Decimal [0..1]`
- `longitude: Decimal [0..1]`

**Phương thức**

- `updateLocation()`
- `getCoordinates()`

### CL-16 — VisitSchedule · Lịch khảo sát / kiểm tra

**Loại:** `entity` · **Trang:** CD-06, CD-07, CD-09, CD-10  
**Truy vết:** UC-C05, UC-C06, UC-C10, UC-C11, UC-D01, UC-D02, UC-D06

Lịch khảo sát đầu, lịch hố pit, lần kiểm tra đến OH; lịch tiếp theo là bản ghi mới theo đề xuất.

**Thuộc tính**

- `id: Identifier`
- `scheduledAt: DateTime`
- `purpose: VisitPurpose`

**Phương thức**

- `schedule(at, purpose)`
- `scheduleNext(at, purpose)`

### CL-17 — SiteVisit · Buổi khảo sát / kiểm tra

Ngữ cảnh buổi gắn với lịch trước LocationCheck; bản ghi này không tự khẳng định GPS hợp lệ. Theo Q08, sai lệch ≤50 m hợp lệ; ngoài ngưỡng/thiếu GPS cần Admin duyệt theo điều kiện đã xác nhận.

**Loại:** `entity` · **Trang:** CD-06, CD-07  
**Truy vết:** UC-C10, UC-D02, UC-D03, UC-D04, UC-D07, UC-D08

Ghi nhận lần kỹ thuật đến khảo sát, đo đạc, cập nhật; liên kết lịch và kỹ thuật thực tế.

**Thuộc tính**

- `id: Identifier`
- `visitedAt: DateTime`

**Phương thức**

- `recordVisit()`
- `recordMeasurements()`

### CL-18 — LocationCheck · Xác minh vị trí

**Loại:** `entity` · **Trang:** CD-06  
**Truy vết:** UC-D02, UC-D03

Bằng chứng GPS; Q08 xác nhận ngưỡng 50 m và quyền duyệt/ghi đè. Tọa độ gốc, cách tính độ lệch và xử lý GPS có tín hiệu nhưng sai còn mở.

**Thuộc tính**

- `id: Identifier`
- `latitude: Decimal`
- `longitude: Decimal`
- `checkedAt: DateTime`
- `isAtSite: Boolean [0..1]`

**Phương thức**

- `recordVerification()`

### CL-19 — SiteCondition · Hiện trạng và số đo

**Loại:** `entity` · **Trang:** CD-06  
**Truy vết:** UC-C10, UC-D02, UC-D04

Kết quả hiện trạng/số đo của một buổi; trường kỹ thuật cụ thể chưa có trong BD.

**Thuộc tính**

- `id: Identifier`
- `measurements: Record`
- `conditionNotes: Text`
- `recordedAt: DateTime`

**Phương thức**

- `recordCondition()`

### CL-20 — VisitFeedback · Đánh giá buổi làm việc

**Loại:** `entity` · **Trang:** CD-07  
**Truy vết:** UC-D07

Đánh giá thái độ kỹ thuật theo buổi bằng mức 1–5 sao theo Q09; Admin xem, không sửa. Không phản hồi/trùng lặp còn mở.

**Thuộc tính**

- `id: Identifier`
- `satisfaction: String`
- `comment: Text [0..1]`
- `submittedAt: DateTime`

**Phương thức**

- `submitFeedback()`

### CL-21 — ConstructionReport · Báo cáo xây dựng tại OH

**Loại:** `entity` · **Trang:** CD-07  
**Truy vết:** UC-D08

Báo cáo quá trình xây dựng khi chốt OH; chưa có mẫu báo cáo.

**Thuộc tính**

- `id: Identifier`
- `ohCompletedAt: DateTime`
- `reportContent: Text`
- `completedAt: DateTime [0..1]`

**Phương thức**

- `completeReport()`

### CL-22 — DirectionService · Chỉ đường đến công trình

**Loại:** `service` · **Trang:** CD-06  
**Truy vết:** UC-D05

Hỗ trợ vị trí và chỉ đường tới công trình; không chọn nhà cung cấp bản đồ.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `getDirections(site)`

### CL-23 — InstallationPlan · Kế hoạch lắp đặt

**Loại:** `entity` · **Trang:** CD-08  
**Truy vết:** UC-E01, UC-E04

Ghi thời gian thỏa thuận, theo dõi và chốt hoàn thành thực tế; không thêm nghiệm thu/chữ ký khách.

**Thuộc tính**

- `id: Identifier`
- `agreedStart: Date [0..1]`
- `agreedDays: Integer`
- `completedAt: DateTime [0..1]`

**Phương thức**

- `agreeDuration(days)`
- `trackProgress()`
- `closeInstallation()`

### CL-24 — InstallationMilestone · Mốc lắp đặt

**Loại:** `entity` · **Trang:** CD-08  
**Truy vết:** UC-E02, UC-E03, UC-E04

Chỉ xác nhận mốc khi hoàn thành checklist bắt buộc; tên mốc thực tế chưa chốt.

**Thuộc tính**

- `id: Identifier`
- `name: String`
- `completedAt: DateTime [0..1]`

**Phương thức**

- `isChecklistComplete(): Boolean`
- `confirmCompletion()`

### CL-25 — ChecklistItem · Chỉ mục kỹ thuật

**Loại:** `entity` · **Trang:** CD-08  
**Truy vết:** UC-E02, UC-E03

Chỉ mục phải hoàn thành của một mốc; không tự bổ sung danh mục kỹ thuật.

**Thuộc tính**

- `id: Identifier`
- `description: Text`
- `completedAt: DateTime [0..1]`

**Phương thức**

- `markCompleted()`

### CL-26 — ProgressUpdate · Cập nhật tiến độ

**Loại:** `entity` · **Trang:** CD-08  
**Truy vết:** UC-E01

Lưu diễn biến theo dõi lắp đặt, không quy định tần suất cập nhật.

**Thuộc tính**

- `id: Identifier`
- `recordedAt: DateTime`
- `details: Text`

**Phương thức**

- `recordProgress()`

### CL-27 — ServiceSchedule · Lịch bảo trì / bảo hành

**Loại:** `entity` · **Trang:** CD-09  
**Truy vết:** UC-F01

Đầu vào lịch đã tồn tại để nhắc; không thiết kế quản lý chu kỳ/hoàn tất dịch vụ.

**Thuộc tính**

- `id: Identifier`
- `serviceDate: Date`
- `serviceKind: String`

**Phương thức**

- `getServiceDate(): Date`

### CL-28 — ReminderSeries · Chuỗi nhắc lịch

**Loại:** `entity` · **Trang:** CD-09, CD-10  
**Truy vết:** UC-D01, UC-F01

Chuỗi 3 ngày, một lần mỗi ngày; mốc bắt đầu khảo sát chưa chốt; lịch dịch vụ minh họa D−3 đến D−1.

**Thuộc tính**

- `id: Identifier`
- `startDate: Date [0..1]`
- `dayCount: Integer = 3`

**Phương thức**

- `getDueDays()`
- `isDue(day): Boolean`

### CL-29 — Notification · Thông báo

**Loại:** `entity` · **Trang:** CD-09, CD-10, CD-11  
**Truy vết:** UC-B09, UC-C06, UC-D01, UC-F01, UC-G01

Một thông báo cho một người nhận theo đề xuất; dùng cho Sale, khách, kỹ thuật, Admin; không yêu cầu đọc mới tiếp tục.

**Thuộc tính**

- `id: Identifier`
- `kind: NotificationKind`
- `message: Text`
- `createdAt: DateTime`
- `sentAt: DateTime [0..1]`

**Phương thức**

- `markSent(at)`

### CL-30 — NotificationService · Dịch vụ thông báo

**Loại:** `service` · **Trang:** CD-03, CD-09, CD-10, CD-11  
**Truy vết:** UC-B09, UC-C06, UC-D01, UC-F01, UC-G01

Tạo/gửi thông báo theo nghiệp vụ; kênh, cơ chế thử lại và giao nhận chưa xác định.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `send(recipient, message): Notification`

### CL-31 — ReminderService · Xử lý nhắc lịch

**Loại:** `service` · **Trang:** CD-09  
**Truy vết:** UC-D01, UC-F01

Rà soát ngày đến hạn, gửi tối đa một nhắc/ngày/chuỗi cho kỹ thuật; chưa chọn bộ lập lịch.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `checkDue(series, day)`
- `sendDailyReminder(series)`

### CL-32 — AIReviewService · Trợ lý AI điều hành

**Loại:** `service` · **Trang:** CD-11  
**Truy vết:** UC-G01, UC-G02

Rà soát liên tục, thông báo và hỏi chỉ thị khi cần; không có phương thức thực thi chỉ thị.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `scanOperations()`
- `notifyAdmin(finding)`
- `requestInstruction(finding)`
- `receiveInstruction(instruction)`

### CL-33 — AIReviewFinding · Kết quả rà soát AI

**Loại:** `entity` · **Trang:** CD-10, CD-11  
**Truy vết:** UC-G01

Tình hình AI phát hiện trong quá trình rà soát; nguồn dữ liệu và ngưỡng chưa chốt.

**Thuộc tính**

- `id: Identifier`
- `summary: Text`
- `detectedAt: DateTime`

**Phương thức**

- `requiresInstruction(): Boolean`

### CL-34 — AIInstructionRequest · Yêu cầu chỉ thị

**Loại:** `entity` · **Trang:** CD-10, CD-11  
**Truy vết:** UC-G01, UC-G02

Yêu cầu AI hỏi Admin và chờ; không quy định thời hạn, tự động phê duyệt hay hành động tiếp theo.

**Thuộc tính**

- `id: Identifier`
- `question: Text`
- `requestedAt: DateTime`

**Phương thức**

- `isWaiting(): Boolean`

### CL-35 — AdminInstruction · Chỉ thị của Admin

**Loại:** `entity` · **Trang:** CD-11  
**Truy vết:** UC-G02

Lưu chỉ thị Admin trả lời yêu cầu; không hàm ý AI tự thi hành.

**Thuộc tính**

- `id: Identifier`
- `content: Text`
- `issuedAt: DateTime`

**Phương thức**

- `recordInstruction()`

## 5. Kiểu dữ liệu và quy ước

| Kiểu | Ý nghĩa / phạm vi |
|---|---|
| Identifier | Định danh logic; không quyết định UUID, số tự tăng hay PK vật lý. |
| String, Text, Integer, Decimal, Boolean, Date, DateTime | Kiểu logic; định dạng, múi giờ, độ dài và khả năng để trống ở mức vật lý chưa đặc tả. |
| Record | Nhóm dữ liệu có cấu trúc chưa chốt: hồ sơ chủ nhà, số đo. Không mặc định JSON hay dữ liệu tự do khi triển khai. |
| EvidenceRef | Tham chiếu minh chứng tới nội dung đã lưu (ví dụ đoạn hội thoại); cấu trúc/độ chính xác chưa chốt. |
| Role | Sale, Admin, Kỹ thuật, Khách hàng; một tài khoản có một vai trò theo Q13. Admin Sale quản lý Sale cấp dưới trong phạm vi được giao (Q01); Admin có phân cấp. Thành viên dự án chỉ xem dự án của mình, Admin xem toàn bộ. Nhật ký kiểm toán ghi thời điểm, tài khoản, vai trò và nội dung thao tác; mô hình lưu, phạm vi hành động, quyền và thời hạn lưu còn mở. |
| ConversationKind | Cuộc gọi / tin nhắn; kênh nghiệp vụ theo Q02, nhà cung cấp và cơ chế kết nối thực tế còn mở. |
| VisitPurpose | Khảo sát ban đầu / hố pit / kiểm tra công trình; mốc chi tiết đến OH cần xác nhận. |
| NotificationKind | Tình trạng/gợi ý chăm sóc, lịch khảo sát, nhắc kiểm tra, nhắc dịch vụ, thông báo AI/yêu cầu chỉ thị. Danh mục logic theo BD. |

Danh mục tiềm năng, cảm xúc và tiêu chí chấm điểm nghiệp vụ được định nghĩa trong Q03; cách lưu kiểu liệt kê, phiên bản tiêu chí và kết quả hiện hành cần thiết kế ở DD. Q09 xác nhận thang hài lòng 1–5. `mediaRef`, `audioRef`, `contentRef` là tham chiếu logic đến dữ liệu lưu trữ, không giả định URL công khai hay nhà cung cấp.

## 6. Danh mục quan hệ UML và bội số

Bội số ghi theo thứ tự lớp A → lớp B; ví dụ A `1` — `0..*` B nghĩa là một B thuộc một A, còn một A có thể có nhiều B. Mọi bội số là đề xuất thiết kế, kể cả khi được suy ra từ luồng nghiệp vụ. Nét liền không có mũi tên; dependency A sử dụng B. Danh mục bên dưới là nguồn đối chiếu cho các đường nối trong file Draw.io.

| Mã | Lớp A | Bội A | Quan hệ | Bội B | Lớp B | Ý nghĩa / quyết định |
|---|---|---|---|---|---|---|
| R-01 | CL-01 `UserAccount` | 0..1 | association · Sale tiếp nhận | 0..* | CL-02 `Lead` | Sale của hồ sơ hiện tại có thể chưa có trước tiếp nhận; quy tắc phân bổ chưa chốt. |
| R-02 | CL-02 `Lead` | 1 | association · nhật ký ký | 0..* | CL-03 `SigningRecord` | Một hồ sơ có thể có nhiều lần dự kiến ký; cách hủy/dời chưa chốt. |
| R-03 | CL-01 `UserAccount` | 1 | association · Sale xác nhận | 0..* | CL-03 `SigningRecord` | Mỗi nhật ký có Sale phụ trách. |
| R-04 | CL-03 `SigningRecord` | 1 | association · ảnh ký | 0..* | CL-04 `SigningPhoto` | Có ít nhất một ảnh khi xác nhận; trước khi ký có thể chưa có ảnh. |
| R-05 | CL-02 `Lead` | 1 | association · lịch sử chăm sóc | 0..* | CL-05 `Conversation` | Cuộc trò chuyện thuộc một hồ sơ khách. |
| R-06 | CL-01 `UserAccount` | 1 | association · Sale liên hệ | 0..* | CL-05 `Conversation` | Mỗi cuộc trò chuyện chăm sóc gắn Sale thực hiện. |
| R-07 | CL-05 `Conversation` | 1 | association · đánh giá | 0..* | CL-06 `CareEvaluation` | Có thể chưa phân tích hoặc phân tích lại; điểm và bằng chứng gắn dữ liệu nguồn. |
| R-08 | CL-05 `Conversation` | 1 | association · phân tích khách | 0..* | CL-07 `CustomerInsight` | Có thể có nhiều lần phân tích; không mặc định mỗi cuộc trò chuyện đồng bộ. |
| R-09 | CL-08 `CareAnalysisService` | — | dependency · đọc nội dung | — | CL-05 `Conversation` | Phụ thuộc vào nội dung đã lưu. |
| R-10 | CL-08 `CareAnalysisService` | — | dependency · tạo đánh giá | — | CL-06 `CareEvaluation` | Tạo kết quả có minh chứng. |
| R-11 | CL-08 `CareAnalysisService` | — | dependency · tạo phân tích | — | CL-07 `CustomerInsight` | Tạo kết quả phân loại, cảm xúc, gợi ý. |
| R-12 | CL-08 `CareAnalysisService` | — | dependency · nhắc Sale | — | CL-30 `NotificationService` | Gửi tình trạng khách và gợi ý. |
| R-13 | CL-03 `SigningRecord` | 1 | association · cơ sở bàn giao | 0..1 | CL-09 `Project` | Q05 xác nhận một dự án tương ứng một hợp đồng. Mô hình hiện dùng `SigningRecord`, chưa có lớp `Contract`; cách ánh xạ hợp đồng đã duyệt sang nhật ký ký và xử lý nhiều lần ký/yêu cầu cần rà soát tại M-01 trước DD. |
| R-14 | CL-09 `Project` | 1 | association · hồ sơ bàn giao | 0..* | CL-10 `ProjectRequest` | Cho phép lưu yêu cầu; số lần gửi và xử lý lại chưa chốt. |
| R-15 | CL-01 `UserAccount` | 1 | association · Sale gửi | 0..* | CL-10 `ProjectRequest` | Mỗi yêu cầu do một Sale gửi. |
| R-16 | CL-09 `Project` | 1 | association · liên kết khách | 0..* | CL-11 `CustomerProjectLink` | Dự án có thể chưa liên kết tài khoản; số lượng tài khoản là giả định. |
| R-17 | CL-01 `UserAccount` | 1 | association · khách theo dõi | 0..* | CL-11 `CustomerProjectLink` | Tài khoản có vai trò Khách hàng. |
| R-18 | CL-10 `ProjectRequest` | 1 | association · phân công từ yêu cầu | 0..* | CL-12 `TechnicalAssignment` | Admin phân công sau yêu cầu; lịch sử phân công là đề xuất. |
| R-19 | CL-01 `UserAccount` | 1 | association · Admin phân công | 0..* | CL-12 `TechnicalAssignment` | Vai trò Admin ở đầu UserAccount. |
| R-20 | CL-01 `UserAccount` | 1 | association · kỹ thuật nhận | 0..* | CL-12 `TechnicalAssignment` | Vai trò Kỹ thuật ở đầu UserAccount; quan hệ riêng R-19. |
| R-21 | CL-09 `Project` | 1 | association · hỗ trợ bàn giao | 0..* | CL-13 `HandoverSupport` | Theo dõi đến khi liên hệ được kỹ thuật. |
| R-22 | CL-01 `UserAccount` | 1 | association · Sale hỗ trợ | 0..* | CL-13 `HandoverSupport` | Sale chịu trách nhiệm hỗ trợ. |
| R-23 | CL-13 `HandoverSupport` | 0..1 | association · lần liên hệ | 0..* | CL-14 `TechnicalContact` | Liên hệ trong bàn giao có thể gắn hồ sơ hỗ trợ; liên hệ sau bàn giao không cần gắn. |
| R-24 | CL-09 `Project` | 1 | association · liên hệ dự án | 0..* | CL-14 `TechnicalContact` | Lưu theo ngữ cảnh dự án. |
| R-25 | CL-01 `UserAccount` | 1 | association · khách liên hệ | 0..* | CL-14 `TechnicalContact` | Người gọi/liên hệ là khách hàng. |
| R-26 | CL-12 `TechnicalAssignment` | 1 | association · kỹ thuật phụ trách | 0..* | CL-14 `TechnicalContact` | Liên hệ người được phân công; danh sách người phụ trách được đọc từ phân công. |
| R-27 | CL-09 `Project` | 1 | association · công trình | 0..* | CL-15 `Site` | Q05 xác nhận một dự án có thể gồm nhiều công trình; số thang/site và cấu trúc lắp đặt chi tiết lấy theo hồ sơ dự án. |
| R-28 | CL-15 `Site` | 1 | association · lịch kiểm tra | 0..* | CL-16 `VisitSchedule` | Lịch khảo sát ban đầu, hố pit, các lần sau. |
| R-29 | CL-12 `TechnicalAssignment` | 1 | association · kỹ thuật lên lịch | 0..* | CL-16 `VisitSchedule` | Lịch gắn người phụ trách theo phân công. |
| R-30 | CL-16 `VisitSchedule` | 1 | association · buổi theo lịch | 0..1 | CL-17 `SiteVisit` | Một lịch có tối đa một buổi được ghi nhận. Q07: đổi/hủy cần Admin duyệt; Admin đặt lịch mới. Cách lưu lịch sử và xử lý buổi/lời nhắc cũ còn mở. |
| R-31 | CL-01 `UserAccount` | 1 | association · kỹ thuật thực hiện | 0..* | CL-17 `SiteVisit` | Ghi người thực tế đến công trình. |
| R-32 | CL-17 `SiteVisit` | 1 | association · xác minh GPS | 0..* | CL-18 `LocationCheck` | Yêu cầu ở giai đoạn D, chưa áp đặt cho khảo sát ban đầu C; lưu các lần xác minh nếu có. |
| R-33 | CL-17 `SiteVisit` | 1 | association · kết quả đo | 0..1 | CL-19 `SiteCondition` | Buổi hoàn tất phải có hiện trạng/số đo; bản ghi đang xử lý có thể chưa có. |
| R-34 | CL-17 `SiteVisit` | 1 | association · phản hồi buổi | 0..* | CL-20 `VisitFeedback` | Không chặn tiến độ khi khách chưa phản hồi; số lượt phản hồi là đề xuất. |
| R-35 | CL-01 `UserAccount` | 1 | association · khách đánh giá | 0..* | CL-20 `VisitFeedback` | Vai trò Khách hàng; cần thuộc dự án tương ứng. |
| R-36 | CL-22 `DirectionService` | — | dependency · đọc tọa độ | — | CL-15 `Site` | Dùng vị trí công trình để chỉ đường. |
| R-37 | CL-15 `Site` | 1 | association · báo cáo OH | 0..1 | CL-21 `ConstructionReport` | Một báo cáo hoàn thiện cho một công trình là đề xuất. |
| R-38 | CL-17 `SiteVisit` | 1 | association · buổi chốt OH | 0..1 | CL-21 `ConstructionReport` | Báo cáo gắn buổi chốt hoàn thiện OH. |
| R-39 | CL-01 `UserAccount` | 1 | association · kỹ thuật báo cáo | 0..* | CL-21 `ConstructionReport` | Kỹ thuật hoàn thành báo cáo. |
| R-40 | CL-09 `Project` | 1 | association · kế hoạch lắp | 0..1 | CL-23 `InstallationPlan` | Bội số chưa được Q05 xác nhận; không suy ra số kế hoạch lắp từ số thang/site. Đơn vị kế hoạch và ý nghĩa Site cần quyết định tại M-02 trước khi dùng cho DD. |
| R-41 | CL-23 `InstallationPlan` | 1 | association · các mốc | 0..* | CL-24 `InstallationMilestone` | Chưa có danh mục mốc cố định. |
| R-42 | CL-24 `InstallationMilestone` | 1 | composition · checklist | 0..* | CL-25 `ChecklistItem` | Chỉ mục thuộc duy nhất một mốc; phải có danh mục hợp lệ trước chốt. |
| R-43 | CL-23 `InstallationPlan` | 1 | association · tiến độ | 0..* | CL-26 `ProgressUpdate` | Các lần ghi nhận tiến độ lắp đặt. |
| R-44 | CL-01 `UserAccount` | 1 | association · kỹ thuật cập nhật | 0..* | CL-26 `ProgressUpdate` | Kỹ thuật theo dõi và ghi nhận. |
| R-45 | CL-12 `TechnicalAssignment` | 1 | association · kỹ thuật phụ trách | 0..* | CL-23 `InstallationPlan` | Kế hoạch gắn phân công; không quy định đổi người. |
| R-46 | CL-09 `Project` | 1 | association · lịch dịch vụ | 0..* | CL-27 `ServiceSchedule` | Lịch tồn tại là đầu vào; không tự sinh lịch sau lắp đặt. |
| R-47 | CL-12 `TechnicalAssignment` | 1 | association · kỹ thuật nhận nhắc | 0..* | CL-27 `ServiceSchedule` | Lịch có kỹ thuật được nhắc; cách thiết lập lịch chưa chốt. |
| R-48 | CL-16 `VisitSchedule` | 0..1 | association · nhắc kiểm tra | 0..* | CL-28 `ReminderSeries` | Chuỗi lịch kiểm tra D; không mặc định áp dụng cho khảo sát ban đầu C. |
| R-49 | CL-27 `ServiceSchedule` | 0..1 | association · nhắc dịch vụ | 0..* | CL-28 `ReminderSeries` | Một chuỗi gắn đúng một trong hai nguồn lịch R-48/R-49. |
| R-50 | CL-28 `ReminderSeries` | 0..1 | association · thông báo theo ngày | 0..* | CL-29 `Notification` | Một chuỗi sinh tối đa một thông báo nghiệp vụ/ngày; thông báo ngoài nhắc không thuộc chuỗi. |
| R-51 | CL-01 `UserAccount` | 1 | association · người nhận | 0..* | CL-29 `Notification` | Một thông báo cho một người nhận; hai bên nhận khảo sát độc lập. |
| R-52 | CL-31 `ReminderService` | — | dependency · kiểm tra ngày | — | CL-28 `ReminderSeries` | Xử lý ngày nhắc. |
| R-53 | CL-31 `ReminderService` | — | dependency · gửi nhắc | — | CL-30 `NotificationService` | Gọi dịch vụ thông báo. |
| R-54 | CL-30 `NotificationService` | — | dependency · tạo/gửi | — | CL-29 `Notification` | Tạo bản ghi thông báo. |
| R-55 | CL-16 `VisitSchedule` | 0..1 | association · báo lịch khảo sát | 0..* | CL-29 `Notification` | Thông báo khảo sát ban đầu gửi Sale và chủ nhà; thông báo loại khác có thể không liên kết trực tiếp lịch. |
| R-56 | CL-32 `AIReviewService` | — | dependency · ghi nhận tình hình | — | CL-33 `AIReviewFinding` | Rà soát và ghi tình hình phát hiện. |
| R-57 | CL-32 `AIReviewService` | — | dependency · hỏi và chờ | — | CL-34 `AIInstructionRequest` | Tạo yêu cầu khi cần Admin chỉ thị. |
| R-58 | CL-33 `AIReviewFinding` | 1 | association · yêu cầu chỉ thị | 0..* | CL-34 `AIInstructionRequest` | Không phải mọi tình hình đều cần chỉ thị. |
| R-59 | CL-34 `AIInstructionRequest` | 1 | association · chỉ thị trả lời | 0..1 | CL-35 `AdminInstruction` | Đề xuất mỗi yêu cầu một chỉ thị; sửa/nhiều phản hồi chưa chốt. |
| R-60 | CL-01 `UserAccount` | 1 | association · Admin chỉ thị | 0..* | CL-35 `AdminInstruction` | Chỉ thị từ Admin. |
| R-61 | CL-32 `AIReviewService` | — | dependency · thông báo Admin | — | CL-30 `NotificationService` | Thông báo tình hình và yêu cầu chỉ thị. |
| R-62 | CL-33 `AIReviewFinding` | 0..1 | association · thông báo tình hình | 0..* | CL-29 `Notification` | Thông báo có thể tham chiếu tình hình; loại khác không cần. |
| R-63 | CL-34 `AIInstructionRequest` | 0..1 | association · thông báo yêu cầu | 0..* | CL-29 `Notification` | Thông báo có thể gắn yêu cầu; không bắt buộc cho thông báo khác. |
| R-64 | CL-07 `CustomerInsight` | 0..1 | association · gợi ý cho Sale | 0..* | CL-29 `Notification` | Thông báo chăm sóc có thể dẫn về kết quả phân tích khách. |

## 7. Quy tắc nghiệp vụ và điều kiện bất biến

Bội số mô tả cả đối tượng đang xử lý và hoàn tất; các điều kiện có thời điểm phải được kiểm tra bởi nghiệp vụ, không thể chỉ dựa vào bội số. Những điều kiện dưới đây giữ nguyên BR của UC; cách cài đặt qua lớp/phương thức là đề xuất CD.

| BR | Quy tắc nguồn | Ràng buộc trong mô hình Class |
|---|---|---|
| BR-01 | Hồ sơ dữ liệu sáu trường | `Lead` có phone, fullName, age, address, objective, initialPotential. |
| BR-02 | Lưu trò chuyện và chấm điểm có bằng chứng | `Conversation` gắn Sale và Lead; `CareEvaluation` phải có evidenceRefs hợp lệ trỏ nội dung nguồn, không đánh giá khi chưa có dữ liệu. |
| BR-03 | Tự phân loại, phân tích cảm xúc, gợi ý | `CareAnalysisService` sinh `CustomerInsight`, gửi thông báo cho Sale phụ trách. Các bước không mặc định đồng bộ. |
| BR-04 | Nhật ký ngày ký, xác nhận, ảnh | `SigningRecord.confirmSigned()` chỉ khi ký thực tế, có signedAt và ít nhất một `SigningPhoto` chụp khi ký. `confirmedAt` không trước signedAt. Không mặc định phải lưu toàn văn hợp đồng. |
| BR-05 | Gửi hồ sơ chi tiết, Admin phân công | `Project` gắn nhật ký đã xác nhận; `ProjectRequest` đủ ownerDetails trước gửi; `TechnicalAssignment` chỉ từ yêu cầu đã gửi và đúng vai trò Admin/Kỹ thuật. |
| BR-06 | Sale hỗ trợ đến khi liên hệ được; thông báo khảo sát hai bên | `HandoverSupport.closeAfterContact()` chỉ khi liên hệ cùng dự án, đúng khách/kỹ thuật, connected=true; mỗi bên nhận một `Notification` độc lập. Không chặn khảo sát. |
| BR-07 | Có thể ghi âm gọi qua app | `TechnicalContact.audioRef` tùy chọn, chỉ có khi gọi qua app và sử dụng ghi âm; đồng ý và pháp lý cần đặc tả. |
| BR-08 | Nhắc lịch kiểm tra ba ngày trước sự kiện, 1 lần/ngày | `ReminderSeries.dayCount=3`; đổi/hủy lịch phải Admin duyệt và Admin đặt lịch mới. Giờ/múi giờ, thời điểm bắt đầu và chống trùng sau đổi lịch còn mở. `ReminderService` không gửi trùng nhắc nghiệp vụ trong ngày của cùng chuỗi. |
| BR-09 | Vị trí, chỉ đường, xác minh đúng công trình | Giai đoạn D: `SiteVisit` cần bằng chứng `LocationCheck`, kết quả xác minh vị trí hợp lệ trước khi công nhận lần kiểm tra đáp ứng yêu cầu; quy tắc xử lý ngoại lệ chưa duyệt. `DirectionService` dùng tọa độ công trình. |
| BR-10 | Khách nhận xét mỗi buổi | `VisitFeedback` gắn đúng buổi và tài khoản khách thuộc dự án; phát sinh sau buổi, không chặn tiến độ khi chưa phản hồi. |
| BR-11 | Lặp đến OH, hoàn thành báo cáo | `VisitSchedule.scheduleNext()` nếu chưa OH; buổi kiểm tra hoàn tất cần `SiteCondition`; `ConstructionReport` gắn công trình và buổi chốt OH, hoàn thành trước lắp đặt theo AC. |
| BR-12 | Thời gian thỏa thuận, đủ checklist | `InstallationPlan.agreedDays` theo thỏa thuận; `InstallationMilestone.confirmCompletion()` cần danh mục checklist hợp lệ và toàn bộ chỉ mục hoàn thành (không coi danh mục chưa cấu hình là đủ). |
| BR-13 | Chốt sau hoàn thiện lắp đặt | `InstallationPlan.closeInstallation()` chỉ sau hoàn thiện thực tế và các mốc yêu cầu đã hoàn thành; xác nhận thực tế chưa có cơ chế chi tiết. |
| BR-14 | Nhắc bảo hành trước 3 ngày | `ServiceSchedule` tồn tại trước khi tạo chuỗi nhắc; đề xuất D−3, D−2, D−1 theo AC; chưa chốt gửi ngày D, chu kỳ, giờ gửi. |
| BR-15 | AI rà soát, thông báo, hỏi và chờ chỉ thị | `AIReviewService` tạo finding và yêu cầu khi cần, chờ `AdminInstruction` từ Admin; không có chức năng tự thực thi. |

**Ràng buộc liên lớp đề xuất:**

- `UserAccount.role` phải phù hợp vai trò ghi trên từng association. R-19 và R-20 là hai quan hệ có vai trò khác nhau với cùng lớp tài khoản; không phải hai lớp mới. Mọi tài khoản khách tham gia dự án cần có `CustomerProjectLink` tương ứng. Quyền xem chi tiết vẫn chưa được đặc tả.
- Lịch khảo sát, buổi khảo sát, phân công và công trình phải cùng dự án; báo cáo OH phải liên kết buổi chốt đúng công trình. Theo Q07, Admin duyệt đổi/hủy lịch và đặt lịch mới; cách lưu lịch sử và xử lý chuỗi nhắc còn mở. Việc thay đổi kỹ thuật và phát sinh nhiều công trình vẫn cần xác nhận.
- R-48 và R-49: mỗi `ReminderSeries` phải có chính xác một `VisitSchedule` **hoặc** một `ServiceSchedule` (`{xor}`). Chỉ lịch kiểm tra thuộc giai đoạn D kích hoạt chuỗi nhắc khảo sát; lịch khảo sát ban đầu có thông báo C06 riêng. Thông báo nhắc dịch vụ và nhắc kiểm tra lấy người nhận từ phân công tương ứng.
- Các kết quả phân tích, bản ghi bằng chứng và thông báo phải liên kết đúng ngữ cảnh nguồn. Các liên kết nguồn tùy chọn của `Notification` không yêu cầu đồng thời; loại thông báo quyết định nguồn liên quan. Không mô hình hóa thông báo đã đọc thành điều kiện chặn.
- Thành phần AI điều hành và nhắc dịch vụ không chạy như các bước bắt buộc sau lắp đặt. Không tự tạo lịch dịch vụ, không tự thực thi chỉ thị.

## 8. Ma trận truy vết 36 UC → AC → CD

Các mã AC dưới đây lấy từ ML-AC-01 V1.1: 56 hành động chi tiết, không tính 7 hành động tổng quan. Các lớp/phương thức được nối với yêu cầu, nhưng không hàm ý đã xây dựng giao diện hay triển khai kỹ thuật. C01, C07, C08 có tương tác giao diện hoặc tích hợp chưa được đặc tả; CD mô hình hóa đối tượng và hành vi logic tương ứng.

| UC | Tên nghiệp vụ | Hành động AC | Lớp CD | Hành vi / dữ liệu | BR |
|---|---|---|---|---|---|
| UC-A01 | Tiếp nhận dữ liệu khách hàng | AC-02.01 | CL-02, CL-01 | receiveData; vai trò Sale | BR-01 |
| UC-B01 | Chăm sóc khách hàng | AC-02.02 | CL-02, CL-05, CL-01 | recordContent; lịch sử chăm sóc | BR-02 |
| UC-B02 | Lưu cuộc trò chuyện | AC-02.03 | CL-05 | recordContent | BR-02 |
| UC-B03 | Lập lịch ký hợp đồng | AC-03.01 | CL-03 | scheduleSigning | BR-04 |
| UC-B04 | Xác nhận đã ký hợp đồng | AC-03.02, AC-03.04, AC-03.05 | CL-03, CL-04 | confirmSigned; kiểm tra đã ký và ảnh | BR-04 |
| UC-B05 | Lưu ảnh minh chứng ký | AC-03.03, AC-03.04, AC-03.05 | CL-04, CL-03 | attachToSigning | BR-04 |
| UC-B06 | Đánh giá chăm sóc và chấm điểm | AC-02.04 | CL-08, CL-06, CL-05 | evaluate; recordEvaluation; evidenceRefs | BR-02 |
| UC-B07 | Phân loại tiềm năng khách hàng | AC-02.05 | CL-08, CL-07, CL-05 | analyzeCustomer; potential | BR-03 |
| UC-B08 | Phân tích cảm xúc và đề xuất tiếp cận | AC-02.06 | CL-08, CL-07 | analyzeCustomer; sentiment; approachAdvice | BR-03 |
| UC-B09 | Nhận thông báo và gợi ý chăm sóc | AC-02.07, AC-02.08 | CL-08, CL-07, CL-30, CL-29, CL-01 | notifySale; send | BR-03 |
| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | AC-04.01, AC-04.02, AC-04.03 | CL-11, CL-01, CL-09 | registerCustomer; linkCustomer; chưa thiết kế xác thực | — (BD-C.1) |
| UC-C02 | Gửi yêu cầu dự án cho Admin | AC-04.04 | CL-10, CL-09, CL-01 | submitToAdmin; ownerDetails | BR-05 |
| UC-C03 | Phân công kỹ thuật | AC-04.05, AC-04.06 | CL-12, CL-10, CL-01 | assignTechnician; vai trò Admin/Kỹ thuật | BR-05 |
| UC-C04 | Theo dõi và hỗ trợ bàn giao | AC-06.01, AC-06.05 | CL-13, CL-14, CL-01 | continueSupport; closeAfterContact | BR-06 |
| UC-C05 | Nhận dự án và lên lịch khảo sát | AC-04.06, AC-05.01 | CL-16, CL-12, CL-15 | schedule; đọc phân công | BR-06 |
| UC-C06 | Nhận thông báo khảo sát | AC-05.02, AC-05.03, AC-05.04 | CL-16, CL-30, CL-29, CL-01 | send cho Sale và chủ nhà | BR-06 |
| UC-C07 | Xem thông tin kỹ thuật | AC-06.02 | CL-12, CL-01, CL-10, CL-09 | viewTechnician; đọc phân công dự án | BR-06 |
| UC-C08 | Liên hệ kỹ thuật | AC-06.03 | CL-14, CL-12, CL-01, CL-09 | initiateContact; recordOutcome | BR-06 |
| UC-C09 | Ghi âm cuộc gọi qua app | AC-06.04 | CL-14 | attachRecording; điều kiện gọi qua app | BR-07 |
| UC-C10 | Ghi nhận khảo sát ban đầu | AC-05.05, AC-05.06 | CL-15, CL-17, CL-19, CL-16 | recordVisit; recordMeasurements; recordCondition | — |
| UC-C11 | Lên lịch làm hố pit | AC-05.07 | CL-16, CL-15 | schedule; purpose hố pit | — |
| UC-D01 | Nhận nhắc lịch kiểm tra | AC-07.01, AC-07.02, AC-07.03 | CL-28, CL-31, CL-16, CL-29, CL-30 | checkDue; sendDailyReminder | BR-08, BR-11 |
| UC-D02 | Kiểm tra công trình | AC-07.06 | CL-17, CL-16, CL-19, CL-18 | recordVisit; recordMeasurements | BR-09, BR-11 |
| UC-D03 | Xác minh vị trí tại công trình | AC-07.05 | CL-18, CL-17, CL-15 | recordVerification | BR-09 |
| UC-D04 | Cập nhật số đo và hiện trạng | AC-07.07 | CL-19, CL-17 | recordCondition | BR-11 |
| UC-D05 | Xem vị trí và chỉ đường | AC-07.04 | CL-22, CL-15 | getDirections; getCoordinates | BR-09 |
| UC-D06 | Hẹn lịch kiểm tra tiếp theo | AC-07.09 | CL-16, CL-15 | scheduleNext | BR-11 |
| UC-D07 | Đánh giá buổi làm việc của kỹ thuật | AC-07.08 | CL-20, CL-17, CL-01 | submitFeedback | BR-10 |
| UC-D08 | Hoàn thành báo cáo xây dựng tại OH | AC-07.10 | CL-21, CL-17, CL-15, CL-01 | completeReport | BR-11 |
| UC-E01 | Theo dõi tiến độ lắp đặt | AC-08.01, AC-08.02, AC-08.03 | CL-23, CL-26, CL-12, CL-01 | agreeDuration; trackProgress; recordProgress | BR-12 |
| UC-E02 | Xác nhận hoàn thành mốc lắp đặt | AC-08.05 | CL-24, CL-25 | confirmCompletion; isChecklistComplete | BR-12 |
| UC-E03 | Hoàn thành checklist kỹ thuật | AC-08.04 | CL-25, CL-24 | markCompleted | BR-12 |
| UC-E04 | Chốt hoàn thành lắp đặt | AC-08.06 | CL-23, CL-24 | closeInstallation | BR-13 |
| UC-F01 | Nhận nhắc lịch bảo trì/bảo hành | AC-09.01, AC-09.02, AC-09.03 | CL-27, CL-28, CL-31, CL-30, CL-29 | checkDue; sendDailyReminder | BR-14 |
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03, AC-10.06 | CL-32, CL-33, CL-34, CL-30, CL-29 | scanOperations; notifyAdmin; requestInstruction khi cần | BR-15 |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | AC-10.04, AC-10.05 | CL-34, CL-35, CL-32, CL-01 | recordInstruction; receiveInstruction | BR-15 |

## 9. Các quyết định mô hình hóa và nội dung cần xác nhận

| Tham chiếu AC | Chưa xác định trong BD | Quyết định CD V1.0 / giới hạn |
|---|---|---|
| Q01 | Nguồn dữ liệu, quyền phân bổ Sale | Lead tách khỏi tài khoản; Sale phụ trách 0..1 ở một thời điểm. Không thêm nhân sự nhập liệu hoặc thuật toán chia dữ liệu. |
| Q02 | Ghi âm điện thoại/Zalo, tin nhắn; thông báo/đồng ý, lưu trữ | Dùng contentRef/audioRef; không cam kết truy cập cuộc gọi ngoài app, API Zalo hoặc cơ chế thu thập. Chưa thiết kế quyền ghi âm, bảo vệ dữ liệu và thời hạn lưu. |
| Q03 | Điểm, tiêu chí, cảm xúc, tiềm năng | Theo đặc tả V1.1 ghi Q03 đã được duyệt nhưng nguồn xác nhận không có trong checkout; trạng thái đang chờ xác minh tại OI-Q03; phiên bản, điểm, minh chứng và lịch sử phân tích cần được lưu. Không tuyên bố mô hình AI khi vận hành thực tế đã được kiểm chứng. |
| Q04 | Ảnh ký không đạt | Hồ sơ giữ chưa duyệt; Sale chụp và gửi lại. Tiêu chí ảnh hợp lệ và số lần gửi lại còn mở. |
| Q05 | Tạo hợp đồng, dự án, thang/công trình | Một dự án tương ứng một hợp đồng; một Project có nhiều Site. R-13/R-40 chưa đủ căn cứ để chốt bội số chi tiết; trường và trạng thái yêu cầu còn mở. |
| Q06 | Xác nhận liên hệ thành công, đổi kỹ thuật | Kỹ thuật xác nhận; Admin phân công/đổi. Bằng chứng và lịch sử phân công chưa chốt. |
| Q07 | Mốc nhắc khảo sát, đổi lịch, giờ gửi | Chuỗi nhắc ba ngày trước sự kiện, một lần/ngày. Mốc bắt đầu và giờ/múi giờ chưa chốt. Đổi/hủy lịch do Admin duyệt và Admin đặt lịch mới; cách lưu lịch sử, xử lý chuỗi cũ/chống trùng còn mở. |
| Q08 | GPS sai, mất tín hiệu | ≤50 m chấp nhận; ngoài ngưỡng cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin ghi đè. Tọa độ gốc/cách tính còn mở. |
| Q09 | Thang hài lòng, không đánh giá | Thang 1–5 sao; Admin xem, không sửa. Xử lý không phản hồi/trùng lặp còn mở. |
| Q10 | Mẫu OH, checklist, nghiệm thu | SiteCondition.measurements và reportContent ở mức logic; mỗi Site tối đa một báo cáo OH; checklist thuộc mốc. Không bổ sung chữ ký khách/biên bản nghiệm thu hay tiêu chuẩn kỹ thuật ngoài BD. |
| Q11 | Nguồn lịch, chu kỳ, bảo trì vs bảo hành | Bảo trì là hỗ trợ sau bảo hành; tại nghiệm thu ghi còn/hết hiệu lực. Mốc “đến lượt”, chu kỳ và lịch còn mở. |
| Q12 | Quyền AI, tần suất, hành động sau chỉ thị | Theo dõi tình huống Sale/Kỹ thuật/Khách hàng; nghĩa “1h”, xử lý đồng thời và hành động sau chỉ thị còn mở; không có `executeInstruction`. |
| Q13 | Phân quyền, đăng nhập, nhật ký kiểm toán, lỗi, thời hạn chờ, yêu cầu phi chức năng | Mỗi tài khoản có một vai trò; thành viên xem dự án của mình; Admin xem toàn bộ và có phân cấp. Quyền chi tiết, cơ chế đăng nhập, thời hạn lưu nhật ký và yêu cầu phi chức năng còn mở. |

Các lớp bổ trợ như `ProgressUpdate`, `AIReviewFinding`, `ReminderSeries`, `CustomerProjectLink`, `TechnicalAssignment` là cách phân rã để biểu diễn dữ liệu/hành vi BD; không phải chức năng mới đã được phê duyệt. Trạng thái chi tiết, thao tác tạo/đọc/cập nhật/xóa, dịch vụ tích hợp, API, khung lập trình, hệ quản trị cơ sở dữ liệu, khóa chính/khóa ngoại và cơ chế lưu tệp chưa được chọn. Kiểu `Record` phải được đặc tả thành trường cụ thể trước triển khai.

## 10. Kiểm định và giới hạn

Kết quả cấu trúc/truy vết: [VerificationResults.json](../../verification/VerificationResults.json), [QAReport.md](../../verification/QAReport.md). Rà soát trực quan 11 trang bị chặn; xem [RenderReview.md](../../verification/RenderReview.md). V1.1 ghi Q05 xác nhận quan hệ dự án/thang/công trình, nhưng nguồn không có trong checkout (OI-Q05); bội số còn lại phải rà soát trước DD.

## Trang provenance V1.2

Draw.io đi kèm mở đầu bằng trang provenance. Các trang sau giữ nội dung mô hình V1.1 để rà soát; chi tiết dựa trên Q/decision không được nâng thành yêu cầu đã duyệt.
