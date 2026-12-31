# META LIFT — Đặc tả API Guest (Khách hàng)

- **DocID:** ML-API-GUEST-01 · **Phiên bản:** 1.0
- **Trạng thái:** Tài liệu chuẩn API Guest
- **Ngày:** 2026-12-05
- **Căn cứ nghiệp vụ:** [BD](../../bd/0.bd.md); [UC V1.1](../../diagrams/UC/MetaLift_UseCase_v1.1.md), [AC V1.1](../../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md), [Class Diagram V1.1](../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md), [Sequence Diagram V1.1](../../diagrams/SD/MetaLift_SequenceDiagram_v1.1.md).
- **Chuẩn dùng chung:** [API Admin](admin.md), [API Kỹ thuật](engineer.md), [Request](../core/requests.md), [Response](../core/responses.md), [Business Code](../core/business_codes.md).

## 1. Mục tiêu và phạm vi

Tài liệu này quy định API cho Khách hàng từ lúc đăng ký tài khoản, theo dõi các dự án đã liên kết, xem tiến độ và lịch, nhận thông tin Kỹ thuật, gửi đánh giá sau buổi làm việc và đọc thông báo.

API Guest dùng path base /api/v1/guest và role=CUSTOMER. Sale tạo liên kết tài khoản đã đăng ký với Project sau khi số điện thoại được xác minh. API Guest không tạo liên kết dự án, phân công Kỹ thuật, thay đổi lịch, ghi nhận khảo sát hoặc chốt lắp đặt; các thao tác nghiệp vụ đó thuộc các luồng Sale, Admin và Kỹ thuật.

Khách hàng gọi Kỹ thuật bằng số điện thoại hoặc chức năng gọi trong ứng dụng sau khi được phân công. Ứng dụng gọi/dịch vụ cuộc gọi xử lý kết nối và ghi âm có đồng ý; API Kỹ thuật ghi TechnicalContact và audioRef. API Guest cung cấp thông tin liên hệ, không tạo bản ghi liên hệ thứ hai.

Dịch vụ xác thực chung quản lý thông tin đăng nhập và access token. Dịch vụ cuộc gọi/media chung quản lý phiên gọi và nội dung ghi âm. Tài liệu này đặc tả các API nghiệp vụ thuộc vai trò Khách hàng cùng API đăng ký tài khoản.

### 1.1. Luồng nghiệp vụ được hỗ trợ

1. Khách hàng đăng ký bằng họ tên, số điện thoại và password; xác minh số điện thoại trước khi tài khoản role=CUSTOMER được tạo hoặc nhận diện.
2. Sale liên kết tài khoản Khách hàng đã xác minh với Project có cùng số điện thoại chủ nhà.
3. Khách hàng xem danh sách, chi tiết, giai đoạn, tiến độ, công trình, lịch và Kỹ thuật đang phụ trách các Project được liên kết.
4. Khách hàng nhận thông báo lịch khảo sát ban đầu; thông báo không chặn khảo sát hoặc tiến độ.
5. Sau mỗi SiteVisit đã hoàn tất và được công nhận, Khách hàng gửi tối đa một đánh giá từ 1 đến 5 sao.
6. Khách hàng xem trạng thái đánh giá của mình và đánh dấu thông báo đã đọc.

### 1.2. Ranh giới dữ liệu theo vai trò

| Dữ liệu / thao tác | API Guest |
|---|---|
| Đăng ký và xác minh tài khoản Khách hàng | Ghi trong phạm vi đăng ký; dịch vụ xác thực chung cấp token sau đăng nhập. |
| Liên kết tài khoản với Project | Chỉ đọc kết quả do Sale tạo; không tự tạo hoặc thay đổi liên kết. |
| Project, Site, lịch, SiteVisit, OH và lắp đặt | Chỉ đọc thông tin cần để theo dõi dự án được liên kết. |
| Phân công và thông tin Kỹ thuật | Chỉ đọc phân công ACTIVE; hiển thị thông tin liên hệ sau khi được phân công. |
| Đánh giá SiteVisit | Khách hàng tạo một lần cho mỗi buổi đã hoàn tất; không sửa hoặc xóa. |
| Thông báo | Đọc thông báo của chính tài khoản và đánh dấu đã đọc. |
| GPS, CCCD, thông tin hợp đồng, dữ liệu kiểm tra nội bộ | Không trả trong response Guest. |
| Gọi điện và ghi âm | Thực hiện qua ứng dụng/dịch vụ gọi chung; API Kỹ thuật ghi kết quả TechnicalContact. |

## 2. Quyết định thiết kế áp dụng

| Chủ đề | Quy tắc chuẩn |
|---|---|
| Danh tính | “Guest” là nhóm API cho tài khoản Khách hàng đã đăng ký, không phải caller ẩn danh. Role trong token và UserAccount là CUSTOMER. |
| Đăng ký | Xác minh số điện thoại bằng mã OTP; password được băm Argon2id và số điện thoại dùng E.164. |
| Gửi OTP | API ghi payload mã hóa vào SMS outbox và trả 202; provider/worker chịu trách nhiệm gửi SMS khi được cấu hình. |
| Tài khoản đã tồn tại | Sau khi xác minh OTP, tài khoản CUSTOMER được đặt password mới và trả accountCreated=false. Không tạo tài khoản trùng hoặc chuyển role tài khoản khác sang CUSTOMER. |
| Cấp token | API Guest không đăng nhập, cấp mới hoặc thu hồi token. Các thao tác đó thuộc dịch vụ xác thực chung. |
| Liên kết Project | Project chỉ xuất hiện khi có CustomerProjectLink tới userId hiện tại. Mỗi Project có tối đa một tài khoản Khách hàng được liên kết. |
| Giai đoạn Project | Dùng chung enum HANDOVER, INITIAL_SURVEY, CONSTRUCTION_TO_OH, INSTALLATION, COMPLETED với API Sale/Kỹ thuật. |
| Lịch | Khách hàng chỉ đọc lịch INITIAL_SURVEY, PIT, CONSTRUCTION_CHECK; lịch được đổi/hủy qua quy trình Kỹ thuật gửi yêu cầu và Admin quyết định. |
| SiteVisit | Guest chỉ đọc buổi đã COMPLETED và được công nhận. Thông tin GPS, số đo chi tiết và nội dung kiểm duyệt không hiển thị. |
| Đánh giá | Một VisitFeedback cho mỗi cặp tài khoản Khách hàng và SiteVisit; satisfaction là số nguyên 1–5, comment tùy chọn, bản ghi bất biến. |
| Thông báo | Loại hiện hành của Khách hàng là INITIAL_SURVEY_SCHEDULED; danh sách hỗ trợ đánh dấu đã đọc idempotent. |
| Liên hệ Kỹ thuật | GET thông tin Kỹ thuật cung cấp số điện thoại và kênh gọi. Ứng dụng/dịch vụ gọi xử lý cuộc gọi; API Kỹ thuật ghi kết quả liên hệ và audioRef. |

## 3. Quy ước API chung

### 3.1. Giao thức và kiểu dữ liệu

| Quy ước | Giá trị |
|---|---|
| Giao thức | HTTPS, REST, JSON UTF-8 |
| Base path Guest | /api/v1/guest |
| Định danh | Chuỗi opaque do server cấp; client không phân tích cấu trúc ID |
| Tên trường | camelCase; enum phân biệt chữ hoa/thường |
| Ngày | YYYY-MM-DD |
| Thời điểm | ISO 8601 có offset; server chuẩn hóa lưu UTC, client hiển thị theo Asia/Ho_Chi_Minh |
| Phân trang | page mặc định 1; pageSize mặc định 20, tối đa 100 |
| Sắp xếp mặc định | Danh sách mới nhất trước theo createdAt; lịch theo scheduledAt tăng dần; tiến độ theo occurredAt tăng dần |

Mọi query from/to dùng DateTime ISO 8601 có offset và bao gồm cả hai biên; from không được sau to. ID ở path phải thuộc Project được liên kết với userId trong token.

### 3.2. Xác thực, phân quyền và riêng tư

- Các endpoint đăng ký và xác minh số điện thoại không yêu cầu access token. Các endpoint còn lại yêu cầu Authorization: Bearer &lt;accessToken&gt; từ dịch vụ xác thực chung.
- Caller đã xác thực phải có role=CUSTOMER và tài khoản đang hoạt động. Server lấy userId từ token; không nhận customerId hoặc accountId để chọn danh tính.
- Server kiểm tra CustomerProjectLink cho mỗi request đọc Project, Site, VisitSchedule, SiteVisit và feedback. Resource không thuộc phạm vi hoặc không tồn tại đều trả 404 ML-RESOURCE-001 để không làm lộ ID.
- Tài khoản có một role. Tài khoản thuộc role khác không thể được đăng ký/chuyển đổi thành CUSTOMER bằng Guest API.
- Không trả nationalId/CCCD, access token, mã OTP, tọa độ GPS, dữ liệu đo đạc nội bộ, quyết định duyệt GPS hoặc nội dung audit cho Khách hàng.
- Số điện thoại Kỹ thuật chỉ trả cho Khách hàng có liên kết Project và chỉ khi có assignment ACTIVE. Thông tin lịch sử phân công REPLACED không được dùng làm đầu mối liên hệ hiện hành.

### 3.3. Request, Response và tính lặp an toàn

- Mọi response dùng envelope, HTTP status và error body tại [responses.md](../core/responses.md). API đọc trả ML-COM-000; API tạo resource trả ML-COM-001; API nhận tác vụ nền trả ML-COM-002; đánh giá trả ML-VISIT-005; đánh dấu đọc trả ML-NOTIFY-002.
- Mọi response có traceId và errors. Response danh sách có meta.pagination; danh sách rỗng vẫn trả HTTP 200.
- Request JSON dùng Content-Type: application/json; charset=utf-8 và Accept: application/json.
- Mọi POST/PATCH/PUT yêu cầu Idempotency-Key. Server lưu kết quả 24 giờ; cùng key/cùng payload trả kết quả đã lưu, cùng key/khác payload trả 409 ML-REQ-007.
- API đăng ký/gửi lại OTP chỉ xác nhận challenge đã được ghi vào outbox; 202 không khẳng định SMS đã được gửi hoặc nhận.
- Ghi audit cho đăng ký, xác minh, đánh giá và đánh dấu thông báo đã đọc. Audit không chứa OTP, access token hoặc nội dung xác thực bí mật.
- Client xử lý theo HTTP status và businessCode, không rẽ nhánh theo message. Không retry tự động lỗi 409/422.

## 4. Danh mục API

Trong cột Request, Path là tham số đường dẫn, Query là tham số truy vấn, Body là JSON; dấu — nghĩa là không có body.

### 4.1. Đăng ký, xác minh và phiên Khách hàng

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 1 | Bắt đầu đăng ký tài khoản Khách hàng | POST /api/v1/guest/registrations | 202 · ML-COM-002 · GuestRegistrationChallenge | Body: fullName, phone, password | Tạo challenge và lưu SMS payload mã hóa vào outbox để xác minh quyền sở hữu số điện thoại. |
| 2 | Xác minh số điện thoại và hoàn tất đăng ký | POST /api/v1/guest/registrations/{registrationId}/verification | 201 · ML-COM-001 khi tạo tài khoản; 200 · ML-COM-000 nếu CUSTOMER đã tồn tại · GuestRegistrationResult | Path: registrationId; Body: code | Xác minh OTP; tạo Customer mới hoặc đặt lại password cho Customer hiện có để đăng nhập qua AU01. |
| 3 | Gửi lại mã xác minh | POST /api/v1/guest/registrations/{registrationId}/resend-code | 202 · ML-COM-002 · GuestRegistrationChallenge | Path: registrationId; không có body | Ghi mã mới vào outbox cho challenge còn hiệu lực theo giới hạn tần suất. |
| 4 | Lấy phiên Khách hàng hiện tại | GET /api/v1/guest/session | 200 · ML-COM-000 · GuestSession | Không có body | Trả danh tính CUSTOMER và số Project đã được liên kết để client dựng giao diện đúng phạm vi. |

### 4.2. Project, tiến độ, lịch và Kỹ thuật

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 5 | Danh sách Project được liên kết | GET /api/v1/guest/projects | 200 · ML-COM-000 · Page&lt;GuestProjectSummary&gt; | Query: stage?, page?, pageSize? | Liệt kê các Project có CustomerProjectLink tới tài khoản hiện tại. |
| 6 | Chi tiết Project Khách hàng | GET /api/v1/guest/projects/{projectId} | 200 · ML-COM-000 · GuestProjectDetail | Path: projectId | Xem giai đoạn, công trình, lịch gần nhất, Kỹ thuật hiện hành và tóm tắt lắp đặt của Project được liên kết. |
| 7 | Tiến độ và dòng thời gian Project | GET /api/v1/guest/projects/{projectId}/progress | 200 · ML-COM-000 · GuestProjectProgress | Path: projectId; Query: siteId?, from?, to?, page?, pageSize? | Theo dõi lịch khảo sát, buổi đã hoàn tất, mốc OH và các mốc lắp đặt được ghi nhận. |
| 8 | Danh sách lịch khảo sát/kiểm tra | GET /api/v1/guest/projects/{projectId}/visit-schedules | 200 · ML-COM-000 · Page&lt;GuestVisitScheduleSummary&gt; | Path: projectId; Query: siteId?, purpose?, status?, from?, to?, page?, pageSize? | Xem lịch INITIAL_SURVEY, PIT và CONSTRUCTION_CHECK cùng trạng thái hiện tại/lịch sử. |
| 9 | Thông tin Kỹ thuật phụ trách | GET /api/v1/guest/projects/{projectId}/technician | 200 · ML-COM-000 · GuestProjectTechnician | Path: projectId | Xem tên và thông tin liên hệ của Kỹ thuật có phân công ACTIVE để khách chủ động liên hệ. |

### 4.3. SiteVisit và đánh giá

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 10 | Danh sách buổi công trình đã hoàn tất | GET /api/v1/guest/projects/{projectId}/site-visits | 200 · ML-COM-000 · Page&lt;GuestSiteVisitSummary&gt; | Path: projectId; Query: siteId?, purpose?, from?, to?, page?, pageSize? | Liệt kê buổi đã được công nhận và trạng thái đánh giá của Khách hàng hiện tại. |
| 11 | Chi tiết buổi công trình | GET /api/v1/guest/projects/{projectId}/site-visits/{siteVisitId} | 200 · ML-COM-000 · GuestSiteVisitDetail | Path: projectId, siteVisitId | Xem thời điểm, công trình, loại buổi, Kỹ thuật thực hiện và đánh giá của chính khách hiện tại. |
| 12 | Gửi đánh giá buổi làm việc | POST /api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}/feedback | 201 · ML-VISIT-005 · GuestVisitFeedback | Path: projectId, siteVisitId; Body: rating, comment? | Ghi một đánh giá 1–5 sao sau buổi đã hoàn tất; đánh giá được gắn với đúng tài khoản và SiteVisit. |

### 4.4. Thông báo Khách hàng

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 13 | Danh sách thông báo Khách hàng | GET /api/v1/guest/notifications | 200 · ML-COM-000 · Page&lt;GuestNotification&gt; | Query: kind?, isRead?, from?, to?, page?, pageSize? | Đọc thông báo lịch khảo sát ban đầu gửi tới tài khoản hiện tại. |
| 14 | Đánh dấu thông báo đã đọc | POST /api/v1/guest/notifications/{notificationId}/read | 200 · ML-NOTIFY-002 · GuestNotification | Path: notificationId; không có body | Ghi readAt cho thông báo thuộc tài khoản hiện tại; thao tác lặp an toàn. |

## 5. Cấu trúc Request và Response

Các object dưới đây nằm trong data của response envelope chung. ID là opaque string. Trường nullable được trả rõ bằng null. Danh sách trả mảng trong data và meta.pagination theo chuẩn chung.

### 5.1. Đăng ký và phiên

~~~text
CreateGuestRegistrationRequest {
  fullName: String,
  phone: String,
  password: SecretString
}

GuestRegistrationChallenge {
  registrationId: Identifier,
  phoneMasked: String,
  status: "PENDING_VERIFICATION",
  codeExpiresAt: DateTime,
  resendAvailableAt: DateTime
}

VerifyGuestRegistrationRequest {
  code: String
}

GuestRegistrationResult {
  customerAccountId: Identifier,
  role: "CUSTOMER",
  displayName: String,
  phoneMasked: String,
  phoneVerifiedAt: DateTime,
  accountCreated: Boolean
}

GuestSession {
  userId: Identifier,
  displayName: String,
  role: "CUSTOMER",
  phoneMasked: String,
  phoneVerifiedAt: DateTime,
  linkedProjectCount: Integer
}
~~~

fullName được trim trước lưu và có độ dài 1–120 ký tự Unicode. phone phải ở dạng E.164. Password dài 12–1024 ký tự và chỉ lưu dạng Argon2id hash. Mã OTP gồm 6 chữ số, hết hạn sau 5 phút; challenge hết hạn sau 15 phút. Mỗi challenge cho tối đa 5 lần xác minh; gửi lại cách nhau tối thiểu 60 giây và tối đa 5 lần trong một giờ trên cùng số điện thoại. Mã OTP được lưu dạng HMAC trong challenge, payload outbox được mã hóa và OTP không xuất hiện trong response hoặc audit.

Nếu phone chưa có tài khoản, xác minh thành công tạo UserAccount hoạt động với role=CUSTOMER và password đã đăng ký. Nếu đã có CUSTOMER đang hoạt động, OTP hợp lệ đặt password mới, trả accountCreated=false và giữ nguyên displayName. Tài khoản CUSTOMER đã bị vô hiệu hóa vẫn bị vô hiệu hóa. Nếu phone thuộc tài khoản role khác, challenge không tạo hoặc đổi role; sau khi xác minh hợp lệ, server trả 409 ML-RESOURCE-002. API xác minh không trả access token; client đăng nhập qua AU01 bằng phone và password.

### 5.2. Project và tiến độ

~~~text
GuestProjectSummary {
  projectId: Identifier,
  stage: "HANDOVER | INITIAL_SURVEY | CONSTRUCTION_TO_OH | INSTALLATION | COMPLETED",
  siteCount: Integer,
  activeTechnician: GuestTechnicianSummary | null,
  nextVisit: GuestVisitScheduleSummary | null,
  updatedAt: DateTime
}

GuestProjectDetail extends GuestProjectSummary {
  linkedAt: DateTime,
  sites: GuestSiteSummary[],
  installationPlan: GuestInstallationPlanSummary | null
}

GuestSiteSummary {
  siteId: Identifier,
  address: String
}

GuestTechnicianSummary {
  displayName: String
}

GuestProjectTechnician extends GuestTechnicianSummary {
  technicianId: Identifier,
  phone: String,
  contactChannels: ("PHONE" | "IN_APP_CALL")[],
  assignedAt: DateTime
}

GuestVisitScheduleSummary {
  scheduleId: Identifier,
  siteId: Identifier,
  siteAddress: String,
  scheduledAt: DateTime,
  purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  status: "SCHEDULED | CANCELLED | SUPERSEDED"
}

GuestInstallationPlanSummary {
  installationPlanId: Identifier,
  agreedStart: Date | null,
  agreedDays: Integer | null,
  completedMilestoneCount: Integer,
  requiredMilestoneCount: Integer,
  completedAt: DateTime | null
}

GuestProjectProgress {
  projectId: Identifier,
  stage: "HANDOVER | INITIAL_SURVEY | CONSTRUCTION_TO_OH | INSTALLATION | COMPLETED",
  asOf: DateTime,
  events: GuestProgressEvent[]
}

GuestProgressEvent {
  eventId: Identifier,
  eventType: "VISIT_SCHEDULED | SITE_VISIT_COMPLETED | OH_REPORT_COMPLETED | INSTALLATION_MILESTONE_COMPLETED | INSTALLATION_COMPLETED",
  occurredAt: DateTime,
  siteId: Identifier | null,
  siteAddress: String | null,
  title: String,
  scheduleId: Identifier | null,
  siteVisitId: Identifier | null,
  milestoneId: Identifier | null
}
~~~

GuestProjectSummary chỉ trả Project có liên kết với tài khoản hiện tại. nextVisit là lịch SCHEDULED gần nhất trong tương lai; lịch đã hủy/thay thế vẫn xuất hiện trong API danh sách lịch. Dòng thời gian sắp xếp occurredAt tăng dần; nếu trùng thời điểm thì sắp theo eventId tăng dần. Sự kiện khảo sát chỉ xuất hiện sau khi SiteVisit được công nhận. Các sự kiện OH/lắp đặt chỉ xuất hiện sau khi resource tương ứng được ghi nhận hoàn tất.

GuestProjectTechnician chỉ trả assignment ACTIVE. Nếu Project chưa có Kỹ thuật ACTIVE, endpoint trả 409 ML-RESOURCE-003; GuestProjectDetail trả activeTechnician=null. contactChannels thể hiện kênh ứng dụng hỗ trợ; thao tác gọi vẫn được điều phối bởi ứng dụng/dịch vụ gọi chung.

### 5.3. SiteVisit và VisitFeedback

~~~text
GuestSiteVisitSummary {
  siteVisitId: Identifier,
  scheduleId: Identifier,
  siteId: Identifier,
  siteAddress: String,
  purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  visitedAt: DateTime,
  status: "COMPLETED",
  myFeedback: GuestVisitFeedbackSummary | null
}

GuestSiteVisitDetail extends GuestSiteVisitSummary {
  technicianDisplayName: String,
  myFeedback: GuestVisitFeedback | null
}

SubmitGuestVisitFeedbackRequest {
  rating: Integer,
  comment: String | null
}

GuestVisitFeedbackSummary {
  feedbackId: Identifier,
  rating: Integer,
  submittedAt: DateTime
}

GuestVisitFeedback extends GuestVisitFeedbackSummary {
  siteVisitId: Identifier,
  comment: String | null
}
~~~

GuestSiteVisit chỉ chứa buổi đã COMPLETED và được công nhận. Response không trả GPS, measurements, conditionNotes, ConstructionReport.reportContent hoặc dữ liệu kiểm duyệt vị trí. rating phải là số nguyên từ 1 đến 5. comment có thể null hoặc chuỗi tối đa 2.000 ký tự Unicode sau trim. submittedAt do server tạo.

Mỗi customerAccountId chỉ được tạo một VisitFeedback cho mỗi siteVisitId. Gửi lần hai bằng cùng Idempotency-Key trả kết quả đã lưu; gửi lần hai với key mới trả 409 ML-RESOURCE-002. Feedback đã lưu là bất biến. Admin API chỉ đọc feedback, không sửa/xóa.

### 5.4. Thông báo

~~~text
GuestNotification {
  notificationId: Identifier,
  kind: "INITIAL_SURVEY_SCHEDULED",
  message: String,
  createdAt: DateTime,
  sentAt: DateTime | null,
  readAt: DateTime | null,
  referenceType: "PROJECT | VISIT_SCHEDULE" | null,
  referenceId: Identifier | null
}
~~~

Thông báo chỉ được trả cho người nhận là userId hiện tại. Đánh dấu đã đọc đặt readAt theo thời gian server; gọi lại cùng notificationId không tạo trạng thái đọc mới và trả bản ghi hiện tại.

## 6. Tham số và quy tắc theo endpoint

| STT | Path / Query | Body | Quy tắc xử lý |
|---:|---|---|---|
| 1 | — | fullName, phone, password | Tạo challenge cho phone E.164; không trả mã OTP. Cùng một số điện thoại chưa tạo nhiều challenge hoạt động song song. |
| 2 | registrationId | code | Mã phải đúng challenge, còn hiệu lực, chưa bị khóa và chưa vượt 5 lần nhập. Tạo tài khoản CUSTOMER hoặc đặt lại password cho CUSTOMER hiện có. |
| 3 | registrationId | — | Chỉ gửi lại khi challenge còn hiệu lực, đã qua 60 giây và chưa vượt 5 lần/giờ. |
| 4 | — | — | Yêu cầu token hợp lệ và role=CUSTOMER. |
| 5 | stage?, page?, pageSize? | — | Chỉ trả liên kết Project của caller; stage dùng enum Project chung. |
| 6 | projectId | — | Project phải có CustomerProjectLink của caller. Site chỉ gồm siteId và address. |
| 7 | projectId; siteId?, from?, to?, page?, pageSize? | — | Lọc sự kiện thuộc Project; khoảng thời gian gồm hai biên; thứ tự sự kiện tăng dần theo occurredAt. |
| 8 | projectId; siteId?, purpose?, status?, from?, to?, page?, pageSize? | — | Trả lịch của Project; purpose theo enum; status gồm SCHEDULED, CANCELLED, SUPERSEDED. |
| 9 | projectId | — | Trả assignment ACTIVE; nếu chưa phân công hoặc không còn ACTIVE thì 409 ML-RESOURCE-003. |
| 10 | projectId; siteId?, purpose?, from?, to?, page?, pageSize? | — | Chỉ trả SiteVisit COMPLETED và được công nhận; thứ tự mặc định visitedAt giảm dần. |
| 11 | projectId, siteVisitId | — | SiteVisit phải thuộc Project, được công nhận và thuộc phạm vi liên kết hiện tại. |
| 12 | projectId, siteVisitId | rating, comment? | SiteVisit phải COMPLETED; rating 1–5; comment tối đa 2.000 ký tự; mỗi khách một feedback cho mỗi SiteVisit. |
| 13 | kind?, isRead?, from?, to?, page?, pageSize? | — | kind chỉ nhận INITIAL_SURVEY_SCHEDULED; mặc định trả thông báo mới nhất trước. |
| 14 | notificationId | — | Notification phải thuộc caller; đánh dấu đọc lặp an toàn. |

Tất cả thao tác ghi gắn actor từ token nếu đã xác thực, hoặc registrationId cho bước đăng ký công khai; server tạo occurredAt/readAt/submittedAt. Không nhận customerAccountId, submittedAt, readAt hoặc trạng thái resource từ body.

## 7. Trạng thái và mã lỗi

### 7.1. Trạng thái

| Resource | Trạng thái / quy tắc |
|---|---|
| GuestRegistrationChallenge | PENDING_VERIFICATION → VERIFIED; quá hạn hoặc vượt số lần nhập thì EXPIRED/LOCKED và không thể xác minh tiếp. |
| UserAccount | Xác minh thành công tạo hoặc nhận diện một tài khoản role=CUSTOMER; role tài khoản không đổi qua Guest API. |
| CustomerProjectLink | Sale tạo link; Guest chỉ đọc Project được link với userId hiện tại. |
| Project | stage dùng HANDOVER → INITIAL_SURVEY → CONSTRUCTION_TO_OH → INSTALLATION → COMPLETED theo dữ liệu nghiệp vụ. |
| VisitSchedule | Guest đọc SCHEDULED, CANCELLED, SUPERSEDED; thay đổi lịch do Kỹ thuật gửi yêu cầu và Admin quyết định. |
| SiteVisit | Guest chỉ thấy COMPLETED được công nhận; buổi có ngoại lệ vị trí chỉ hiển thị sau khi quy trình Admin đã hoàn tất và buổi được công nhận. |
| VisitFeedback | Tạo một lần cho mỗi khách/buổi; immutable sau khi lưu. |
| GuestNotification | readAt=null là chưa đọc; đánh dấu đọc không thay đổi Project, lịch hoặc tiến độ. |

### 7.2. Mã lỗi dùng chung

| Business code | HTTP | Khi áp dụng trong Guest API |
|---|---:|---|
| ML-COM-000 | 200 | Đọc thành công, đánh dấu đọc hoặc xác minh đã có tài khoản CUSTOMER. |
| ML-COM-001 | 201 | Tạo tài khoản CUSTOMER hoặc VisitFeedback mới. |
| ML-COM-002 | 202 | Challenge OTP đã được nhận để gửi/xử lý nền. |
| ML-REQ-002 | 422 | Thiếu fullName, phone, password hoặc code bắt buộc. |
| ML-REQ-003 | 422 | Phone/code sai định dạng hoặc comment quá giới hạn. |
| ML-REQ-004 | 400 | Query filter hoặc phân trang không hợp lệ. |
| ML-REQ-007 | 409 | Idempotency-Key đã được dùng với payload khác. |
| ML-REQ-008 | 429 | Vượt giới hạn đăng ký, xác minh hoặc gửi lại OTP. |
| ML-REQ-009 | 400 | Thiếu Idempotency-Key trên request ghi. |
| ML-AUTH-001/002/003 | 401 | Thiếu token, token không hợp lệ/hết hạn hoặc tài khoản không hoạt động trên endpoint cần xác thực. |
| ML-AUTH-004 | 403 | Caller không có role CUSTOMER. |
| ML-RESOURCE-001 | 404 | Resource không tồn tại hoặc không nằm trong phạm vi liên kết của caller. |
| ML-RESOURCE-002 | 409 | Số điện thoại đã thuộc tài khoản role khác hoặc feedback đã tồn tại cho cùng khách/buổi. |
| ML-RESOURCE-003 | 409 | Challenge hết hạn/đã khóa hoặc Project chưa có Kỹ thuật ACTIVE/SiteVisit chưa ở trạng thái cho phép. |
| ML-VISIT-005 | 201 | Feedback hợp lệ đã được lưu. |
| ML-VISIT-104 | 422 | Rating ngoài khoảng 1–5 hoặc không phải số nguyên. |
| ML-NOTIFY-002 | 200 | Notification đã được đánh dấu đọc; lặp lại trả trạng thái hiện tại. |

Các lỗi khác dùng danh mục tại [business_codes.md](../core/business_codes.md), theo envelope của [responses.md](../core/responses.md). Thông báo sai OTP không tiết lộ phone có tài khoản hay không; caller chỉ nhận kết quả xác minh và trạng thái challenge phù hợp.

## 8. Truy vết nghiệp vụ

| Nhóm API | Truy vết BD | UC / AC | Class / Sequence |
|---|---|---|---|
| Đăng ký, phiên, liên kết Project | C.1; Q13 về một role trên mỗi tài khoản | UC-C01; AC-04.01–04.03 | CL-01, CL-09, CL-11; SD-04.01–04.04 |
| Danh sách/chi tiết/tiến độ Project | C.1, C.4–C.6, D.2–D.4, E.1–E.3 | UC-C01, UC-C07, UC-C10, UC-C11, UC-D02, UC-D04, UC-D06, UC-D08, UC-E01–E04 | CL-09, CL-11, CL-15–CL-17, CL-19, CL-21, CL-23–CL-26; SD-04–SD-09 |
| Lịch khảo sát/kiểm tra | C.3–C.6, D.1–D.3 | UC-C05, UC-C06, UC-C11, UC-D01, UC-D06; AC-05, AC-07 | CL-16, CL-28–CL-30; SD-05, SD-07, SD-08 |
| Thông tin Kỹ thuật và liên hệ | C.4–C.5 | UC-C04, UC-C07–C09; AC-06.01–06.05 | CL-12–CL-14; SD-06.02–06.06 |
| Feedback SiteVisit | D.2; BR-10 | UC-D07; AC-07.08 | CL-17, CL-20; SD-08.11–08.12 |
| Thông báo | C.4; BR-06 | UC-C06; AC-05.02–05.04 | CL-16, CL-29, CL-30; SD-05.03–05.05 |

API Session, đăng ký/xác minh và phân trang là hợp đồng ứng dụng cần thiết để thực hiện luồng Khách hàng; các thao tác nghiệp vụ liên quan vẫn truy về BD và sơ đồ như trên.

## 9. Ví dụ Request và Response

Mọi ví dụ response data bên dưới nằm trong envelope chuẩn; traceId và errors được rút gọn trong phần minh họa.

### API 1 — Bắt đầu đăng ký

~~~http
POST /api/v1/guest/registrations
Content-Type: application/json; charset=utf-8
Idempotency-Key: guest-register-001

{"fullName":"Trần Bình","phone":"+84901234567","password":"Example-Customer-Password-123!"}
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-002",
  "message": "Challenge đăng ký đã được lưu; SMS đang chờ cấu hình provider.",
  "data": {
    "registrationId": "reg_701",
    "phoneMasked": "+8490*****67",
    "status": "PENDING_VERIFICATION",
    "codeExpiresAt": "2026-12-05T09:05:00+07:00",
    "resendAvailableAt": "2026-12-05T09:01:00+07:00"
  },
  "meta": {},
  "traceId": "tr_guest_001",
  "errors": []
}
~~~

### API 2 — Xác minh số điện thoại

~~~http
POST /api/v1/guest/registrations/reg_701/verification
Content-Type: application/json; charset=utf-8
Idempotency-Key: guest-verify-001

{"code":"381024"}
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-001",
  "message": "Tài khoản Khách hàng đã được xác minh.",
  "data": {
    "customerAccountId": "usr_customer_01",
    "role": "CUSTOMER",
    "displayName": "Trần Bình",
    "phoneMasked": "+8490*****67",
    "phoneVerifiedAt": "2026-12-05T09:02:00+07:00",
    "accountCreated": true
  },
  "meta": {},
  "traceId": "tr_guest_002",
  "errors": []
}
~~~

### API 3 — Gửi lại mã

~~~http
POST /api/v1/guest/registrations/reg_701/resend-code
Idempotency-Key: guest-resend-002
~~~

Response thành công dùng ML-COM-002 và trả challenge mới với codeExpiresAt/resendAvailableAt mới. Mã được ghi vào outbox chờ provider; API không trả OTP và không khẳng định SMS đã được gửi.

### API 4 — Lấy phiên Khách hàng

~~~http
GET /api/v1/guest/session
Authorization: Bearer <accessToken>
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy phiên Khách hàng thành công.",
  "data": {
    "userId": "usr_customer_01",
    "displayName": "Trần Bình",
    "role": "CUSTOMER",
    "phoneMasked": "+8490*****67",
    "phoneVerifiedAt": "2026-12-05T09:02:00+07:00",
    "linkedProjectCount": 1
  },
  "meta": {},
  "traceId": "tr_guest_004",
  "errors": []
}
~~~

### API 5 — Danh sách Project

~~~http
GET /api/v1/guest/projects?stage=INITIAL_SURVEY&page=1&pageSize=20
Authorization: Bearer <accessToken>
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách Project thành công.",
  "data": [
    {
      "projectId": "pj_701",
      "stage": "INITIAL_SURVEY",
      "siteCount": 1,
      "activeTechnician": {"displayName": "Lê Minh"},
      "nextVisit": {
        "scheduleId": "sch_701",
        "siteId": "site_701",
        "siteAddress": "15/2 Nguyễn Trãi, TP. Hồ Chí Minh",
        "scheduledAt": "2026-12-20T09:00:00+07:00",
        "purpose": "INITIAL_SURVEY",
        "status": "SCHEDULED"
      },
      "updatedAt": "2026-12-12T11:20:00+07:00"
    }
  ],
  "meta": {"pagination": {"page": 1, "pageSize": 20, "totalItems": 1, "totalPages": 1}},
  "traceId": "tr_guest_005",
  "errors": []
}
~~~

### API 6 — Chi tiết Project

~~~http
GET /api/v1/guest/projects/pj_701
Authorization: Bearer <accessToken>
~~~

Response data gồm projectId, stage, linkedAt, sites với siteId/address, activeTechnician chỉ có displayName, nextVisit và installationPlan; không chứa nationalId hoặc tọa độ.

### API 7 — Tiến độ Project

~~~http
GET /api/v1/guest/projects/pj_701/progress?page=1&pageSize=20
Authorization: Bearer <accessToken>
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy tiến độ Project thành công.",
  "data": {
    "projectId": "pj_701",
    "stage": "CONSTRUCTION_TO_OH",
    "asOf": "2026-12-20T12:00:00+07:00",
    "events": [
      {
        "eventId": "sch_701",
        "eventType": "VISIT_SCHEDULED",
        "occurredAt": "2026-12-15T10:00:00+07:00",
        "siteId": "site_701",
        "siteAddress": "15/2 Nguyễn Trãi, TP. Hồ Chí Minh",
        "title": "Đã lên lịch kiểm tra công trình",
        "scheduleId": "sch_701",
        "siteVisitId": null,
        "milestoneId": null
      },
      {
        "eventId": "sv_701",
        "eventType": "SITE_VISIT_COMPLETED",
        "occurredAt": "2026-12-20T11:30:00+07:00",
        "siteId": "site_701",
        "siteAddress": "15/2 Nguyễn Trãi, TP. Hồ Chí Minh",
        "title": "Buổi kiểm tra công trình đã hoàn tất",
        "scheduleId": "sch_701",
        "siteVisitId": "sv_701",
        "milestoneId": null
      }
    ]
  },
  "meta": {"pagination": {"page": 1, "pageSize": 20, "totalItems": 2, "totalPages": 1}},
  "traceId": "tr_guest_007",
  "errors": []
}
~~~

### API 8 — Danh sách lịch

~~~http
GET /api/v1/guest/projects/pj_701/visit-schedules?status=SCHEDULED&page=1&pageSize=20
Authorization: Bearer <accessToken>
~~~

Response data là danh sách GuestVisitScheduleSummary; lịch lịch sử có thể được lọc bằng status=CANCELLED hoặc status=SUPERSEDED.

### API 9 — Thông tin Kỹ thuật

~~~http
GET /api/v1/guest/projects/pj_701/technician
Authorization: Bearer <accessToken>
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy thông tin Kỹ thuật thành công.",
  "data": {
    "technicianId": "usr_tech_01",
    "displayName": "Lê Minh",
    "phone": "+84912345678",
    "contactChannels": ["PHONE", "IN_APP_CALL"],
    "assignedAt": "2026-12-18T15:00:00+07:00"
  },
  "meta": {},
  "traceId": "tr_guest_009",
  "errors": []
}
~~~

### API 10 và 11 — Danh sách và chi tiết SiteVisit

~~~http
GET /api/v1/guest/projects/pj_701/site-visits?page=1&pageSize=20
Authorization: Bearer <accessToken>
~~~

Danh sách chỉ trả SiteVisit đã COMPLETED và được công nhận; mỗi phần tử chứa myFeedback=null trước khi khách đánh giá. API chi tiết cùng SiteVisit ID trả thông tin công khai và feedback của khách hiện tại, không trả measurements/GPS.

### API 12 — Gửi feedback

~~~http
POST /api/v1/guest/projects/pj_701/site-visits/sv_701/feedback
Content-Type: application/json; charset=utf-8
Authorization: Bearer <accessToken>
Idempotency-Key: guest-feedback-sv-701

{"rating":5,"comment":"Kỹ thuật đến đúng hẹn và giải thích rõ."}
~~~

~~~json
{
  "success": true,
  "businessCode": "ML-VISIT-005",
  "message": "Đánh giá buổi làm việc đã được ghi nhận.",
  "data": {
    "feedbackId": "vf_701",
    "siteVisitId": "sv_701",
    "rating": 5,
    "comment": "Kỹ thuật đến đúng hẹn và giải thích rõ.",
    "submittedAt": "2026-12-20T12:05:00+07:00"
  },
  "meta": {},
  "traceId": "tr_guest_012",
  "errors": []
}
~~~

### API 13 — Danh sách thông báo

~~~http
GET /api/v1/guest/notifications?kind=INITIAL_SURVEY_SCHEDULED&isRead=false&page=1&pageSize=20
Authorization: Bearer <accessToken>
~~~

Response data chứa GuestNotification; referenceType=VISIT_SCHEDULE dùng referenceId để mở lịch tương ứng.

### API 14 — Đánh dấu thông báo đã đọc

~~~http
POST /api/v1/guest/notifications/nt_701/read
Authorization: Bearer <accessToken>
Idempotency-Key: guest-notification-read-701
~~~

Response thành công dùng 200 · ML-NOTIFY-002 và trả GuestNotification có readAt do server ghi.

### Lỗi mẫu — Trùng feedback cho cùng buổi

~~~json
{
  "success": false,
  "businessCode": "ML-RESOURCE-002",
  "message": "Khách hàng đã đánh giá buổi làm việc này.",
  "data": null,
  "meta": {},
  "traceId": "tr_guest_err_001",
  "errors": [
    {
      "field": "siteVisitId",
      "code": "ML-RESOURCE-002",
      "message": "Mỗi khách hàng chỉ gửi một đánh giá cho một buổi công trình."
    }
  ]
}
~~~

## 10. Nguyên tắc triển khai

- Mọi truy vấn Guest dùng userId từ access token; không tin user ID, project ownership hoặc feedback owner từ client.
- Sale API liên kết Project với tài khoản CUSTOMER đã xác minh phone; Guest API chỉ đọc liên kết đó.
- Project detail và timeline lấy stage, lịch, SiteVisit và InstallationPlan từ nguồn nghiệp vụ hiện hành; Engineer API là nguồn ghi lịch, hiện trạng, báo cáo OH, tiến độ và lắp đặt.
- Guest API chỉ nhận feedback sau khi SiteVisit được công nhận. Feedback do Khách hàng tạo là bất biến; Admin chỉ đọc.
- Số điện thoại Kỹ thuật chỉ lộ cho Khách hàng của Project có assignment ACTIVE. Không trả lịch sử thay thế như thông tin liên hệ hiện hành.
- Dịch vụ gọi/media xử lý cuộc gọi, đồng ý ghi âm và audio bytes; Engineer API gắn audioRef vào TechnicalContact. API Guest không nhận audio bytes hoặc audioRef tùy ý.
- Các thao tác ghi có Idempotency-Key và audit. OTP, token, CCCD, tọa độ và dữ liệu riêng tư không ghi vào log ứng dụng.
- Hợp đồng này mô tả giao diện API; trạng thái runtime/deployment được xác định riêng bởi triển khai thực tế.

