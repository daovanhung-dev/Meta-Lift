# META LIFT — Đặc tả Class Diagram (CD)

**Phiên bản:** 1.0 · **Ngày:** 03/12/2026  
**Tệp đi kèm:** `MetaLift_ClassDiagram_v1.0.drawio`  
**Trạng thái:** Mô hình lớp phân tích/thiết kế logic đề xuất; chưa được khách hàng phê duyệt.

## 1. Nguồn, mục tiêu và phạm vi

Đã đối chiếu `bd.txt` (42 dòng), `MetaLift_UseCase_v1.0.md` và XML của 9 trang `MetaLift_UseCase_v1.0.drawio`, cùng `MetaLift_ActivityDiagram_v1.0.md` và XML của 10 trang `MetaLift_ActivityDiagram_v1.0.drawio`. BD là nguồn nghiệp vụ gốc; UC V1.0 cung cấp 36 chức năng và 15 BR; AC V1.0 cung cấp 55 hành động chi tiết (không tính 7 hành động tổng quan). Mục Bảo trì (D lần thứ hai trong BD) giữ mã F như UC/AC.

CD mô tả cấu trúc tĩnh: lớp, trách nhiệm, thuộc tính, phương thức, liên kết và bội số. Không thay thế AC (luồng thời gian), SD (tương tác), ERD (lược đồ dữ liệu), thiết kế API hoặc RBAC. Tên lớp tiếng Anh theo PascalCase, thuộc tính/phương thức camelCase, diễn giải tiếng Việt. Các kiểu dữ liệu, ID, phương thức, bội số, phân rã và lưu dấu thời gian là quyết định mô hình hóa đề xuất, không phải trường dữ liệu hay API đã được phê duyệt. Các dịch vụ được mô hình ở mức logic, không phải quyết định microservice.

## 2. Cách mở và đọc biểu đồ

Mở [diagrams.net](https://app.diagrams.net/) → File → Open From → Device → chọn `.drawio`. Chọn tab 01–11. Trang 01 rút gọn tên lớp và một số liên kết chính; các trang sau thể hiện đầy đủ thuộc tính/phương thức. Mã CL và R được giữ nguyên khi lớp/quan hệ xuất hiện lại. Mỗi hình lớp và đường nối đều là đối tượng Draw.io có thể chỉnh sửa (nhãn thuộc tính/phương thức chỉnh trong nội dung HTML của hình lớp).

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

Không dùng kế thừa UserAccount thành bốn lớp vì BD chỉ định vai trò, không đặc tả hành vi đa hình hay tính loại trừ vai trò. Tạm dùng `role: Role` một giá trị trên mỗi tài khoản (cần xác nhận người có nhiều vai trò). AI là chức năng nội bộ, không phải vai trò/tài khoản thứ năm.

## 3. Danh mục trang

| Mã | Tên trang | Phạm vi | Số lớp hiển thị | Số quan hệ |
|---|---|---|---:|---:|
| CD-01 | Tổng quan mô hình | BD A–G • Các lớp trụ cột (rút gọn, không phải toàn bộ quan hệ) | 15 | 14 |
| CD-02 | Vai trò, data và ký hợp đồng | BD 0, A, B.5 / UC-A01, B03–B05 / AC-02, AC-03 | 4 | 4 |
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

Kết quả chấm điểm nhân sự có bằng chứng dẫn về nội dung đã lưu; tiêu chí/thang điểm chưa chốt.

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

Lưu phân loại tiềm năng, cảm xúc và đề xuất tiếp cận sau cuộc trò chuyện.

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

Hồ sơ chi tiết chủ nhà để Admin phân công; danh sách trường chưa chốt; không thêm bước duyệt.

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

Địa chỉ và tọa độ phục vụ chỉ đường/xác minh; không quy định cấu trúc địa chỉ hoặc ngưỡng GPS.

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

Bằng chứng GPS; chưa chốt ngưỡng, cách chống giả mạo hay xử lý mất tín hiệu.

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

Đánh giá thái độ kỹ thuật theo buổi; không làm điều kiện chặn tiến độ, thang đo chưa xác định.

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

Tạo/gửi thông báo theo nghiệp vụ; kênh, retry và cơ chế giao nhận chưa xác định.

**Thuộc tính**

Không có thuộc tính nghiệp vụ được mô hình hóa.

**Phương thức**

- `send(recipient, message): Notification`

### CL-31 — ReminderService · Xử lý nhắc lịch

**Loại:** `service` · **Trang:** CD-09  
**Truy vết:** UC-D01, UC-F01

Rà soát ngày đến hạn, gửi tối đa một nhắc/ngày/chuỗi cho kỹ thuật; chưa chọn scheduler.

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
| String, Text, Integer, Decimal, Boolean, Date, DateTime | Kiểu logic; định dạng, timezone, độ dài, nullability vật lý chưa đặc tả. |
| Record | Nhóm dữ liệu có cấu trúc chưa chốt: hồ sơ chủ nhà, số đo. Không mặc định JSON hay dữ liệu tự do khi triển khai. |
| EvidenceRef | Tham chiếu minh chứng tới nội dung đã lưu (ví dụ đoạn hội thoại); cấu trúc/độ chính xác chưa chốt. |
| Role | Sale, Admin, Kỹ thuật, Khách hàng; cách lưu enum hay bảng vai trò chưa chốt. |
| ConversationKind | Cuộc gọi / tin nhắn; `channel` chưa quy định nhà cung cấp hay cơ chế lấy nội dung. |
| VisitPurpose | Khảo sát ban đầu / hố pit / kiểm tra công trình; mốc chi tiết đến OH cần xác nhận. |
| NotificationKind | Tình trạng/gợi ý chăm sóc, lịch khảo sát, nhắc kiểm tra, nhắc dịch vụ, thông báo AI/yêu cầu chỉ thị. Danh mục logic theo BD. |

Các loại tiềm năng, cảm xúc, mức hài lòng, điểm số và loại dịch vụ chưa chốt danh mục, nên không tự đặt ngưỡng hoặc enum cụ thể. `mediaRef`, `audioRef`, `contentRef` là tham chiếu logic đến dữ liệu lưu trữ, không giả định URL công khai hay nhà cung cấp.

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
| R-13 | CL-03 `SigningRecord` | 1 | association · cơ sở bàn giao | 0..1 | CL-09 `Project` | Đề xuất một dự án cho một nhật ký đã xác nhận; cần xác nhận nếu một hợp đồng nhiều dự án. |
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
| R-27 | CL-09 `Project` | 1 | association · công trình | 0..1 | CL-15 `Site` | Đề xuất mỗi dự án tối đa một công trình, chưa có khi mới bàn giao; cần xác nhận. |
| R-28 | CL-15 `Site` | 1 | association · lịch kiểm tra | 0..* | CL-16 `VisitSchedule` | Lịch khảo sát ban đầu, hố pit, các lần sau. |
| R-29 | CL-12 `TechnicalAssignment` | 1 | association · kỹ thuật lên lịch | 0..* | CL-16 `VisitSchedule` | Lịch gắn người phụ trách theo phân công. |
| R-30 | CL-16 `VisitSchedule` | 1 | association · buổi theo lịch | 0..1 | CL-17 `SiteVisit` | Một lịch có tối đa một buổi được ghi nhận; đổi lịch/ngoại lệ chưa chốt. |
| R-31 | CL-01 `UserAccount` | 1 | association · kỹ thuật thực hiện | 0..* | CL-17 `SiteVisit` | Ghi người thực tế đến công trình. |
| R-32 | CL-17 `SiteVisit` | 1 | association · xác minh GPS | 0..* | CL-18 `LocationCheck` | Yêu cầu ở giai đoạn D, chưa áp đặt cho khảo sát ban đầu C; lưu các lần xác minh nếu có. |
| R-33 | CL-17 `SiteVisit` | 1 | association · kết quả đo | 0..1 | CL-19 `SiteCondition` | Buổi hoàn tất phải có hiện trạng/số đo; bản ghi đang xử lý có thể chưa có. |
| R-34 | CL-17 `SiteVisit` | 1 | association · phản hồi buổi | 0..* | CL-20 `VisitFeedback` | Không chặn tiến độ khi khách chưa phản hồi; số lượt phản hồi là đề xuất. |
| R-35 | CL-01 `UserAccount` | 1 | association · khách đánh giá | 0..* | CL-20 `VisitFeedback` | Vai trò Khách hàng; cần thuộc dự án tương ứng. |
| R-36 | CL-22 `DirectionService` | — | dependency · đọc tọa độ | — | CL-15 `Site` | Dùng vị trí công trình để chỉ đường. |
| R-37 | CL-15 `Site` | 1 | association · báo cáo OH | 0..1 | CL-21 `ConstructionReport` | Một báo cáo hoàn thiện cho một công trình là đề xuất. |
| R-38 | CL-17 `SiteVisit` | 1 | association · buổi chốt OH | 0..1 | CL-21 `ConstructionReport` | Báo cáo gắn buổi chốt hoàn thiện OH. |
| R-39 | CL-01 `UserAccount` | 1 | association · kỹ thuật báo cáo | 0..* | CL-21 `ConstructionReport` | Kỹ thuật hoàn thành báo cáo. |
| R-40 | CL-09 `Project` | 1 | association · kế hoạch lắp | 0..1 | CL-23 `InstallationPlan` | Đề xuất một kế hoạch lắp đặt cho dự án; chỉ vào giai đoạn sau báo cáo OH. |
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
| BR-01 | Hồ sơ data sáu trường | `Lead` có phone, fullName, age, address, objective, initialPotential. |
| BR-02 | Lưu trò chuyện và chấm điểm có bằng chứng | `Conversation` gắn Sale và Lead; `CareEvaluation` phải có evidenceRefs hợp lệ trỏ nội dung nguồn, không đánh giá khi chưa có dữ liệu. |
| BR-03 | Tự phân loại, phân tích cảm xúc, gợi ý | `CareAnalysisService` sinh `CustomerInsight`, gửi thông báo cho Sale phụ trách. Các bước không mặc định đồng bộ. |
| BR-04 | Nhật ký ngày ký, xác nhận, ảnh | `SigningRecord.confirmSigned()` chỉ khi ký thực tế, có signedAt và ít nhất một `SigningPhoto` chụp khi ký. `confirmedAt` không trước signedAt. Không mặc định phải lưu toàn văn hợp đồng. |
| BR-05 | Gửi hồ sơ chi tiết, Admin phân công | `Project` gắn nhật ký đã xác nhận; `ProjectRequest` đủ ownerDetails trước gửi; `TechnicalAssignment` chỉ từ yêu cầu đã gửi và đúng vai trò Admin/Kỹ thuật. |
| BR-06 | Sale hỗ trợ đến khi liên hệ được; thông báo khảo sát hai bên | `HandoverSupport.closeAfterContact()` chỉ khi liên hệ cùng dự án, đúng khách/kỹ thuật, connected=true; mỗi bên nhận một `Notification` độc lập. Không chặn khảo sát. |
| BR-07 | Có thể ghi âm gọi qua app | `TechnicalContact.audioRef` tùy chọn, chỉ có khi gọi qua app và sử dụng ghi âm; đồng ý và pháp lý cần đặc tả. |
| BR-08 | Nhắc lịch kiểm tra 3 ngày, 1 lần/ngày | `ReminderSeries.dayCount=3`; mốc bắt đầu chưa chốt. `ReminderService` không gửi trùng nhắc nghiệp vụ trong ngày của cùng chuỗi. |
| BR-09 | Vị trí, chỉ đường, xác minh đúng công trình | Giai đoạn D: `SiteVisit` cần bằng chứng `LocationCheck`, kết quả xác minh vị trí hợp lệ trước khi công nhận lần kiểm tra đáp ứng yêu cầu; quy tắc xử lý ngoại lệ chưa duyệt. `DirectionService` dùng tọa độ công trình. |
| BR-10 | Khách nhận xét mỗi buổi | `VisitFeedback` gắn đúng buổi và tài khoản khách thuộc dự án; phát sinh sau buổi, không chặn tiến độ khi chưa phản hồi. |
| BR-11 | Lặp đến OH, hoàn thành báo cáo | `VisitSchedule.scheduleNext()` nếu chưa OH; buổi kiểm tra hoàn tất cần `SiteCondition`; `ConstructionReport` gắn công trình và buổi chốt OH, hoàn thành trước lắp đặt theo AC. |
| BR-12 | Thời gian thỏa thuận, đủ checklist | `InstallationPlan.agreedDays` theo thỏa thuận; `InstallationMilestone.confirmCompletion()` cần danh mục checklist hợp lệ và toàn bộ chỉ mục hoàn thành (không coi danh mục chưa cấu hình là đủ). |
| BR-13 | Chốt sau hoàn thiện lắp đặt | `InstallationPlan.closeInstallation()` chỉ sau hoàn thiện thực tế và các mốc yêu cầu đã hoàn thành; xác nhận thực tế chưa có cơ chế chi tiết. |
| BR-14 | Nhắc bảo hành trước 3 ngày | `ServiceSchedule` tồn tại trước khi tạo chuỗi nhắc; đề xuất D−3, D−2, D−1 theo AC; chưa chốt gửi ngày D, chu kỳ, giờ gửi. |
| BR-15 | AI rà soát, thông báo, hỏi và chờ chỉ thị | `AIReviewService` tạo finding và yêu cầu khi cần, chờ `AdminInstruction` từ Admin; không có chức năng tự thực thi. |

**Ràng buộc liên lớp đề xuất:**

- `UserAccount.role` phải phù hợp vai trò ghi trên từng association. R-19 và R-20 là hai quan hệ có vai trò khác nhau với cùng lớp tài khoản; không phải hai lớp mới. Mọi tài khoản khách tham gia dự án cần có `CustomerProjectLink` tương ứng. Quyền xem chi tiết vẫn chưa được đặc tả.
- Lịch khảo sát, buổi khảo sát, phân công và công trình phải cùng dự án; báo cáo OH phải liên kết buổi chốt đúng công trình. Việc thay đổi kỹ thuật, đổi lịch hay phát sinh nhiều công trình vẫn cần xác nhận.
- R-48 và R-49: mỗi `ReminderSeries` phải có chính xác một `VisitSchedule` **hoặc** một `ServiceSchedule` (`{xor}`). Chỉ lịch kiểm tra thuộc giai đoạn D kích hoạt chuỗi nhắc khảo sát; lịch khảo sát ban đầu có thông báo C06 riêng. Thông báo nhắc dịch vụ và nhắc kiểm tra lấy người nhận từ phân công tương ứng.
- Các kết quả phân tích, bản ghi bằng chứng và thông báo phải liên kết đúng ngữ cảnh nguồn. Các liên kết nguồn tùy chọn của `Notification` không yêu cầu đồng thời; loại thông báo quyết định nguồn liên quan. Không mô hình hóa thông báo đã đọc thành điều kiện chặn.
- Thành phần AI điều hành và nhắc dịch vụ không chạy như các bước bắt buộc sau lắp đặt. Không tự tạo lịch dịch vụ, không tự thực thi chỉ thị.

## 8. Ma trận truy vết 36 UC → AC → CD

Các mã AC dưới đây được lấy từ ma trận truy vết AC V1.0, không tính trang tổng quan. Các lớp/phương thức được nối với yêu cầu, nhưng không hàm ý đã xây dựng giao diện hay triển khai kỹ thuật. C01, C07, C08 có tương tác giao diện hoặc tích hợp chưa được đặc tả; CD mô hình hóa đối tượng và hành vi logic tương ứng.

| UC | Tên nghiệp vụ | Hành động AC | Lớp CD | Hành vi / dữ liệu | BR |
|---|---|---|---|---|---|
| UC-A01 | Tiếp nhận data khách hàng | AC-02.01 | CL-02, CL-01 | receiveData; vai trò Sale | BR-01 |
| UC-B01 | Chăm sóc khách hàng | AC-02.02 | CL-02, CL-05, CL-01 | recordContent; lịch sử chăm sóc | BR-02 |
| UC-B02 | Lưu cuộc trò chuyện | AC-02.03 | CL-05 | recordContent | BR-02 |
| UC-B03 | Lập lịch ký hợp đồng | AC-03.01 | CL-03 | scheduleSigning | BR-04 |
| UC-B04 | Xác nhận đã ký hợp đồng | AC-03.02, AC-03.04, AC-03.05 | CL-03, CL-04 | confirmSigned; kiểm tra đã ký và ảnh | BR-04 |
| UC-B05 | Lưu ảnh minh chứng ký | AC-03.03, AC-03.04, AC-03.05 | CL-04, CL-03 | attachToSigning | BR-04 |
| UC-B06 | Đánh giá chăm sóc và chấm điểm | AC-02.04 | CL-08, CL-06, CL-05 | evaluate; recordEvaluation; evidenceRefs | BR-02 |
| UC-B07 | Phân loại tiềm năng khách hàng | AC-02.05 | CL-08, CL-07, CL-05 | analyzeCustomer; potential | BR-03 |
| UC-B08 | Phân tích cảm xúc và đề xuất tiếp cận | AC-02.06 | CL-08, CL-07 | analyzeCustomer; sentiment; approachAdvice | BR-03 |
| UC-B09 | Nhận thông báo và gợi ý chăm sóc | AC-02.07, AC-02.08 | CL-08, CL-07, CL-30, CL-29, CL-01 | notifySale; send | BR-03 |
| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | AC-04.01, AC-04.02, AC-04.03 | CL-11, CL-01, CL-09 | registerCustomer; linkCustomer; chưa thiết kế auth | BR-05 |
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
| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03 | CL-32, CL-33, CL-34, CL-30, CL-29 | scanOperations; notifyAdmin; requestInstruction | BR-15 |
| UC-G02 | Đưa chỉ thị cho trợ lý AI | AC-10.04, AC-10.05 | CL-34, CL-35, CL-32, CL-01 | recordInstruction; receiveInstruction | BR-15 |

## 9. Các quyết định mô hình hóa và nội dung cần xác nhận

| Tham chiếu AC | Chưa xác định trong BD | Quyết định CD V1.0 / giới hạn |
|---|---|---|
| Q01 | Nguồn data, quyền phân bổ Sale | Lead tách khỏi tài khoản; Sale phụ trách 0..1 ở một thời điểm. Không thêm nhân sự nhập liệu hoặc thuật toán chia data. |
| Q02 | Ghi âm điện thoại/Zalo, tin nhắn; thông báo/đồng ý, lưu trữ | Dùng contentRef/audioRef; không cam kết truy cập cuộc gọi ngoài app, API Zalo hoặc cơ chế thu thập. Chưa thiết kế quyền ghi âm, bảo vệ dữ liệu và thời hạn lưu. |
| Q03 | Điểm, tiêu chí, cảm xúc, tiềm năng | Lưu score, meetsRequirement, evidenceRefs, potential, sentiment, advice; không đặt ngưỡng. Cho phép nhiều kết quả trên một hội thoại để lưu phân tích lại, chưa quy định chọn kết quả chính thức. |
| Q04 | Ký thất bại, hủy/dời lịch | Một Lead có thể có nhiều SigningRecord; chưa định nghĩa trạng thái hủy/dời, không bổ sung quy trình phê duyệt. |
| Q05 | Tạo dự án, trường chủ nhà, liên kết khách | Một nhật ký xác nhận → tối đa một Project; một Project → tối đa một Site/InstallationPlan; có thể có nhiều yêu cầu, liên kết và phân công. Đây là bội số đề xuất, cần xác nhận hợp đồng nhiều dự án, dự án nhiều thang/công trình, khách nhiều tài khoản. |
| Q06 | Xác nhận liên hệ thành công, đổi kỹ thuật | TechnicalContact.connected là kết quả nghiệp vụ, chưa xác định cách nhận biết. Có nhiều bản ghi phân công; cách chọn người hiện hành/thay đổi chưa chốt. |
| Q07 | Mốc nhắc khảo sát, đổi lịch, giờ gửi | ReminderSeries 3 ngày; ngày bắt đầu tùy chọn cho đến khi được xác định. Một lịch có tối đa một buổi, chuỗi nhắc cho mỗi lịch cần quy tắc đổi/hủy lịch. |
| Q08 | GPS sai, mất tín hiệu | Lưu kết quả LocationCheck; chưa quyết định bán kính, định vị giả, mất mạng hoặc quyền sửa. |
| Q09 | Thang hài lòng, không đánh giá | Feedback độc lập, có thể chưa tồn tại; số lần gửi/chỉnh sửa chưa chốt. |
| Q10 | Mẫu OH, checklist, nghiệm thu | SiteCondition.measurements và reportContent ở mức logic; mỗi Site tối đa một báo cáo OH; checklist thuộc mốc. Không bổ sung chữ ký khách/biên bản nghiệm thu hay tiêu chuẩn kỹ thuật ngoài BD. |
| Q11 | Nguồn lịch, chu kỳ, bảo trì vs bảo hành | ServiceSchedule là đầu vào, không tự phát sinh; chưa mô hình thực hiện/hoàn thành dịch vụ, vật tư. |
| Q12 | Quyền AI, tần suất, hành động sau chỉ thị | Một yêu cầu tối đa một AdminInstruction; phạm vi quét, đồng thời nhiều yêu cầu, timeout, chỉnh sửa chỉ thị chưa chốt; không có executeInstruction. |
| Q13 | RBAC, auth, audit log, lỗi, timeout, NFR | UserAccount dùng một Role; chưa định nghĩa mật khẩu, đăng nhập, phân quyền chi tiết, quản trị người dùng, audit, retry, retention. |

Các lớp bổ trợ như `ProgressUpdate`, `AIReviewFinding`, `ReminderSeries`, `CustomerProjectLink`, `TechnicalAssignment` là cách phân rã để biểu diễn dữ liệu/hành vi BD; không phải chức năng mới đã được phê duyệt. Trạng thái chi tiết, CRUD, dịch vụ tích hợp, API, framework, DBMS, PK/FK và cơ chế lưu file chưa được chọn. Kiểu `Record` phải được đặc tả thành trường cụ thể trước triển khai.

## 10. Kiểm tra bàn giao

- Đã mở và đọc XML nguồn UC (9 trang) và AC (10 trang), đối chiếu đặc tả Markdown và BD.
- Đã tạo 11 trang Draw.io XML không nén; kiểm tra XML parse được, ID duy nhất trong từng trang, parent/source/target tồn tại, không có hình lớp chồng nhau hoặc ra khỏi trang. Toàn bộ 35 lớp và 64 quan hệ có trong các trang chi tiết; lớp và quan hệ lặp sử dụng cùng mã định danh.
- Đã đối chiếu tập mã truy vết: 36/36 UC và 55/55 hành động AC chi tiết; 15 BR được ghi lại. Đây là kiểm tra độ phủ tài liệu, không phải chứng minh đúng đắn nghiệp vụ hoặc tính khả thi triển khai.
- Bố cục được tính bằng Graphviz, biểu đồ được tạo dưới dạng đối tượng Draw.io chỉnh sửa được. Chưa mở thử trong ứng dụng diagrams.net tại môi trường này, nên chưa xác nhận cách ứng dụng render HTML, nhãn bội số hay đường nối. Một số trang rộng/cao để tránh dồn lớp; có thể zoom và chỉnh bố cục khi rà soát.
- Không thay đổi 5 tệp nguồn. Các giả định và điểm chưa xác định ở mục 9 cần được rà soát với khách hàng trước SD/ERD/thiết kế triển khai.

