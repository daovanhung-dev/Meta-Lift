# META LIFT — Đặc tả API Kỹ thuật

**DocID:** ML-API-ENGINEER-01 · **Phiên bản:** 1.0  
**Trạng thái:** Tài liệu chuẩn API Kỹ thuật  
**Ngày:** 2026-12-05  
**Căn cứ nghiệp vụ:** [BD](../../bd.md); [UC V1.1](../../diagrams/UC/MetaLift_UseCase_v1.1.md), [AC V1.1](../../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md), [Class Diagram V1.1](../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md), [Sequence Diagram V1.1](../../diagrams/SD/MetaLift_SequenceDiagram_v1.1.md).

## 1. Mục tiêu và phạm vi

Tài liệu này xác định REST API cho vai trò Kỹ thuật từ khi nhận dự án đã được Admin phân công, lên lịch khảo sát, ghi nhận buổi đến công trình, cập nhật số đo/hiện trạng, hoàn thành báo cáo OH, theo dõi và chốt lắp đặt, đến nhận lịch nhắc bảo trì/bảo hành.

API Engineer đọc dữ liệu dự án, công trình, lịch và phân công do các luồng khác tạo; chỉ ghi dữ liệu do Kỹ thuật chịu trách nhiệm. Phân công, duyệt đổi/hủy lịch, duyệt ngoại lệ GPS, cấu hình checklist, đánh giá của Khách hàng, quản lý tài khoản và cấp access token thuộc API hoặc quy trình của vai trò/dịch vụ khác.

Các quyết định được chốt trong tài liệu này để client và server triển khai thống nhất. API dùng path base /api/v1/engineer; role=TECHNICIAN là giá trị API cho vai trò Kỹ thuật.

## 2. Quy ước API chung

### 2.1. Giao thức và kiểu dữ liệu

| Quy ước | Giá trị |
|---|---|
| Giao thức | HTTPS, REST, JSON UTF-8 |
| Base path | /api/v1 |
| Định danh | Chuỗi opaque do server cấp; client không phân tích cấu trúc ID |
| Ngày | YYYY-MM-DD |
| Thời điểm | ISO 8601 có offset; lưu UTC, hiển thị theo Asia/Ho_Chi_Minh |
| Phân trang | page mặc định 1; pageSize mặc định 20, tối đa 100; mặc định sắp xếp createdAt giảm dần nếu resource có thời điểm tạo |
| Tên trường | camelCase; enum phân biệt chữ hoa/thường |

Query from và to là DateTime ISO 8601 có offset, bao gồm cả hai biên; from không được sau to. Danh sách dùng meta.pagination theo chuẩn Response toàn dự án.

### 2.2. Xác thực và phạm vi dữ liệu

- Mọi endpoint yêu cầu Authorization: Bearer <accessToken> do dịch vụ xác thực chung của Meta Lift cấp. Tài liệu này không định nghĩa đăng nhập, cấp mới token hoặc thu hồi tài khoản.
- Server lấy technicianId từ token; client không được truyền technicianId để chọn danh tính hoặc mở rộng phạm vi.
- Người dùng phải có role=TECHNICIAN. Quyền đọc/ghi được kiểm tra cho từng request ở server.
- Kỹ thuật được đọc dự án đang có phân công ACTIVE. Dự án từng được phân công cho người gọi được đọc ở chế độ chỉ xem để tra lịch sử; mọi thao tác ghi yêu cầu phân công hiện tại còn ACTIVE.
- Resource không thuộc phạm vi được trả 403 ML-AUTH-005; resource không tồn tại hoặc không hiển thị trong phạm vi được phép trả 404 ML-RESOURCE-001.
- Thông tin chủ nhà chỉ gồm thông tin liên hệ cần cho khảo sát/dịch vụ. API Kỹ thuật không trả CCCD hoặc hồ sơ hợp đồng nhạy cảm.

### 2.3. Request, Response và tính lặp an toàn

- Mọi response dùng envelope, HTTP status và error body tại [responses.md](../core/responses.md); headers, path/query/body, phân trang, thời gian và retry theo [requests.md](../core/requests.md).
- API đọc trả ML-COM-000; API tạo resource dùng ML-COM-001 hoặc business code miền nếu được ghi rõ trong danh mục. Response danh sách có meta.pagination; mọi response có traceId và errors.
- Request ghi gửi Content-Type: application/json; charset=utf-8, Accept: application/json và Idempotency-Key. Server lưu kết quả command theo idempotency key trong 24 giờ; cùng key/cùng payload trả lại kết quả đã lưu, cùng key/khác payload trả 409 ML-REQ-007.
- Thao tác ghi được ghi vào audit event bất biến với actor, vai trò, hành động, resource, thời điểm và lý do nếu có. Thời gian ghi do server tạo; thời gian thiết bị gửi lên chỉ dùng cho thời điểm nghiệp vụ có nêu rõ.
- Các response thành công không có resource vẫn trả envelope 200 với data: null; API không dùng 204.

### 2.4. Các quy tắc mặc định cho luồng Kỹ thuật

| Chủ đề | Quy tắc chuẩn |
|---|---|
| Loại lịch | INITIAL_SURVEY, PIT, CONSTRUCTION_CHECK; mọi lịch gắn một Project, một Site và phân công Kỹ thuật hiện hành. |
| Lịch khảo sát ban đầu | Engineer tạo lịch và hệ thống gửi thông báo lịch độc lập cho Sale và chủ nhà. Loại lịch này không tạo chuỗi nhắc ba ngày. |
| Lịch PIT/kiểm tra | Tạo một chuỗi nhắc cho mỗi lịch, gửi lúc 09:00 theo Asia/Ho_Chi_Minh vào D−3, D−2 và D−1; mỗi ngày tối đa một thông báo, không gửi thêm ngày D. Ngày nhắc đã qua hoặc đã qua 09:00 lúc tạo chuỗi được bỏ qua, không gửi bù. |
| Đổi/hủy lịch | Engineer chỉ tạo yêu cầu. Admin duyệt/từ chối; khi duyệt đổi lịch, Admin quyết định giờ mới, lịch cũ thành SUPERSEDED và chuỗi nhắc cũ dừng. Khi duyệt hủy, lịch cũ thành CANCELLED. |
| Buổi công trình | Mỗi lịch có tối đa một SiteVisit. Tạo SiteVisit trước khi gửi LocationCheck. Lịch khảo sát ban đầu không bắt buộc LocationCheck. |
| GPS | Áp dụng cho lịch PIT và CONSTRUCTION_CHECK. Sai lệch không quá 50 m được tự công nhận nếu độ chính xác thiết bị không quá 50 m. Sai lệch lớn hơn, GPS thiếu hoặc độ chính xác kém cần Kỹ thuật xác nhận phù hợp và Admin duyệt; chỉ Admin được ghi đè. |
| Số đo | Không áp đặt bộ đo theo loại thang. Mỗi số đo dùng tên, giá trị số và đơn vị; ghi chú hiện trạng dùng trường văn bản riêng. |
| Kế hoạch lắp đặt | Một InstallationPlan cấp Project; milestone có thể gắn Site. Checklist được nạp từ template có phiên bản khi tạo plan; Engineer chỉ đọc và hoàn thành item. |
| Điều hướng | API trả địa chỉ và tọa độ đích. Ứng dụng Kỹ thuật mở ứng dụng bản đồ native của thiết bị; API không chọn hoặc phụ thuộc nhà cung cấp bản đồ. |
| Bảo trì/bảo hành | API Engineer đọc lịch dịch vụ và nhận thông báo nhắc. Không ghi nhận hoàn tất dịch vụ vì luồng nghiệp vụ hiện hành chỉ đặc tả nhắc lịch. |
| Đánh giá khách hàng | Khách hàng gửi đánh giá sau buổi; Admin chỉ đọc. Engineer API không tạo, sửa hoặc xóa VisitFeedback. |

## 3. Danh mục API

Trong cột Request, Path là tham số đường dẫn, Query là tham số truy vấn, Body là JSON gửi lên; dấu — nghĩa là không có body. Các schema được mô tả tại mục 4. API list/detail chỉ trả resource trong phạm vi dự án của người gọi.

### 3.1. Phiên, tổng quan và dự án

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 1 | Lấy phiên Kỹ thuật hiện tại | GET /api/v1/engineer/session | 200 · ML-COM-000 · EngineerSession | Không có body | Trả tài khoản, vai trò và phân công hiện hành để client dựng đúng phạm vi công việc. |
| 2 | Lấy tổng quan công việc Kỹ thuật | GET /api/v1/engineer/overview | 200 · ML-COM-000 · EngineerOverview | Không có body | Trả số dự án theo giai đoạn, lịch sắp tới, báo cáo OH cần hoàn tất, tiến độ lắp đặt và thông báo chưa đọc. |
| 3 | Danh sách dự án được phân công | GET /api/v1/engineer/projects | 200 · ML-COM-000 · EngineerProjectSummary[] | Query: stage?, q?, assignmentStatus?, page?, pageSize? | Tìm dự án hiện tại hoặc lịch sử phân công; mặc định chỉ trả phân công ACTIVE. |
| 4 | Chi tiết dự án Kỹ thuật | GET /api/v1/engineer/projects/{projectId} | 200 · ML-COM-000 · EngineerProjectDetail | Path: projectId | Xem chủ nhà, các công trình, phân công, lịch gần nhất, trạng thái bàn giao và tóm tắt lắp đặt trong phạm vi dự án. |
| 5 | Lấy vị trí công trình để chỉ đường | GET /api/v1/engineer/projects/{projectId}/sites/{siteId}/location | 200 · ML-COM-000 · SiteLocation | Path: projectId, siteId | Lấy địa chỉ/tọa độ đích để Kỹ thuật mở ứng dụng bản đồ native. |
| 6 | Cập nhật vị trí đã khảo sát của công trình | PATCH /api/v1/engineer/projects/{projectId}/sites/{siteId}/location | 200 · ML-COM-000 · SiteLocation | Path: projectId, siteId; Body: address, latitude, longitude, reason | Ghi địa chỉ và tọa độ công trình sau khi xác minh tại thực địa; lưu audit và lịch sử vị trí. |

### 3.2. Lịch, buổi khảo sát và công trình

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 7 | Danh sách lịch khảo sát/kiểm tra | GET /api/v1/engineer/projects/{projectId}/visit-schedules | 200 · ML-COM-000 · VisitSchedule[] | Path: projectId; Query: siteId?, purpose?, status?, from?, to?, page?, pageSize? | Xem lịch ban đầu, lịch PIT và các lần kiểm tra thuộc dự án. |
| 8 | Tạo lịch khảo sát/kiểm tra | POST /api/v1/engineer/projects/{projectId}/visit-schedules | 201 · ML-SCHEDULE-001 · VisitSchedule | Path: projectId; Body: siteId, scheduledAt, purpose | Tạo lịch mới cho Site được phân công; lịch ban đầu phát thông báo cho Sale/chủ nhà, lịch PIT/kiểm tra tạo chuỗi nhắc. Lịch PIT/kiểm tra yêu cầu Site đã có tọa độ đích. |
| 9 | Chi tiết lịch khảo sát/kiểm tra | GET /api/v1/engineer/visit-schedules/{scheduleId} | 200 · ML-COM-000 · VisitScheduleDetail | Path: scheduleId | Xem lịch, Site, trạng thái nhắc, yêu cầu đổi/hủy và SiteVisit đã ghi nếu có. |
| 10 | Gửi yêu cầu đổi/hủy lịch | POST /api/v1/engineer/visit-schedules/{scheduleId}/change-requests | 201 · ML-COM-001 · ScheduleChangeRequest | Path: scheduleId; Body: requestedAction, reason, requestedDateTime? | Gửi yêu cầu tới hàng chờ Admin; không thay đổi lịch hiện tại trước khi Admin quyết định. |
| 11 | Ghi nhận Kỹ thuật đến công trình | POST /api/v1/engineer/visit-schedules/{scheduleId}/site-visits | 201 · ML-VISIT-001 · SiteVisit | Path: scheduleId; Body: visitedAt? | Tạo SiteVisit gắn lịch trước khi ghi GPS, số đo hoặc hiện trạng. |
| 12 | Chi tiết buổi công trình | GET /api/v1/engineer/site-visits/{siteVisitId} | 200 · ML-COM-000 · SiteVisitDetail | Path: siteVisitId | Đọc lịch gốc, trạng thái xác minh vị trí, số đo/hiện trạng và báo cáo OH thuộc buổi. |
| 13 | Gửi xác minh vị trí GPS | POST /api/v1/engineer/site-visits/{siteVisitId}/location-checks | 201 · ML-COM-001 · LocationCheckResult | Path: siteVisitId; Body: vị trí GPS hoặc xác nhận GPS không khả dụng | Ghi tọa độ và kết quả khoảng cách; chuyển ngoại lệ tới Admin duyệt theo quy tắc 50 m. |
| 14 | Ghi/cập nhật số đo và hiện trạng | PUT /api/v1/engineer/site-visits/{siteVisitId}/condition | 201 · ML-CONSTRUCTION-001 khi tạo; 200 · ML-COM-000 khi cập nhật | Path: siteVisitId; Body: measurements, conditionNotes | Ghi hiện trạng cho đúng SiteVisit; cho phép sửa trong khi buổi còn xử lý, không sửa sau khi buổi đã chốt. |
| 15 | Hoàn thành báo cáo xây dựng OH | POST /api/v1/engineer/site-visits/{siteVisitId}/construction-report | 200 · ML-CONSTRUCTION-002 · ConstructionReport | Path: siteVisitId; Body: ohCompletedAt, reportContent | Ghi báo cáo hoàn thiện OH; là điều kiện chuyển Project sang giai đoạn lắp đặt. |

### 3.3. Liên hệ khách và lắp đặt

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 16 | Ghi nhận liên hệ khách–Kỹ thuật | POST /api/v1/engineer/projects/{projectId}/technical-contacts | 201 · ML-CONTACT-001 · TechnicalContact | Path: projectId; Body: channel, viaApp, occurredAt, connected, audioRef? | Lưu kết quả liên hệ thực tế; khi connected=true, hệ thống đóng HandoverSupport tương ứng. |
| 17 | Lấy kế hoạch lắp đặt và checklist | GET /api/v1/engineer/projects/{projectId}/installation-plan | 200 · ML-COM-000 · InstallationPlan | Path: projectId | Xem thời gian thỏa thuận, các milestone, checklist bắt buộc và tiến độ hiện tại. |
| 18 | Ghi nhận thời gian lắp đặt đã thỏa thuận | PUT /api/v1/engineer/projects/{projectId}/installation-plan/agreement | 201 · ML-COM-001 khi tạo; 200 · ML-COM-000 khi cập nhật | Path: projectId; Body: agreedStart, agreedDays | Tạo hoặc cập nhật thỏa thuận thời gian lắp đặt của Project. |
| 19 | Ghi cập nhật tiến độ lắp đặt | POST /api/v1/engineer/installation-plans/{installationPlanId}/progress-updates | 201 · ML-INSTALL-001 · ProgressUpdate | Path: installationPlanId; Body: details | Lưu diễn biến tiến độ theo thời điểm server ghi nhận. |
| 20 | Hoàn thành chỉ mục checklist | POST /api/v1/engineer/installation-milestones/{milestoneId}/checklist-items/{itemId}/completion | 200 · ML-INSTALL-002 · ChecklistItem | Path: milestoneId, itemId; không có body | Đánh dấu item đã hoàn tất; server đóng dấu completedAt. |
| 21 | Xác nhận hoàn thành milestone | POST /api/v1/engineer/installation-milestones/{milestoneId}/completion | 200 · ML-INSTALL-003 · InstallationMilestone | Path: milestoneId; không có body | Xác nhận milestone khi mọi checklist item bắt buộc đã hoàn tất. |
| 22 | Chốt hoàn thành lắp đặt | POST /api/v1/engineer/installation-plans/{installationPlanId}/completion | 200 · ML-INSTALL-004 · InstallationPlan | Path: installationPlanId; không có body | Ghi thời điểm hoàn thành thực tế sau khi mọi milestone bắt buộc đã hoàn thành. |

### 3.4. Lịch dịch vụ và thông báo

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 23 | Danh sách lịch bảo trì/bảo hành được giao | GET /api/v1/engineer/service-schedules | 200 · ML-COM-000 · ServiceSchedule[] | Query: from?, to?, serviceKind?, page?, pageSize? | Xem lịch dịch vụ có Kỹ thuật hiện tại là người nhận nhắc. |
| 24 | Chi tiết lịch bảo trì/bảo hành | GET /api/v1/engineer/service-schedules/{serviceScheduleId} | 200 · ML-COM-000 · ServiceSchedule | Path: serviceScheduleId | Xem ngày, loại dịch vụ, công trình và thông tin liên hệ chủ nhà. |
| 25 | Danh sách thông báo Kỹ thuật | GET /api/v1/engineer/notifications | 200 · ML-COM-000 · EngineerNotification[] | Query: kind?, isRead?, from?, to?, page?, pageSize? | Đọc thông báo phân công, lịch khảo sát, nhắc kiểm tra, nhắc dịch vụ và kết quả xử lý liên quan. |
| 26 | Đánh dấu thông báo đã đọc | POST /api/v1/engineer/notifications/{notificationId}/read | 200 · ML-NOTIFY-002 · EngineerNotification | Path: notificationId; không có body | Lưu readAt; đọc thông báo không chặn lịch khảo sát hoặc tiến độ công việc. |

## 4. Cấu trúc Request và Response

Mọi object bên dưới nằm trong data của envelope chung. Trường null được trả rõ khi schema ghi nullable; ID là opaque string. Mọi response danh sách trả mảng object trong data và thông tin phân trang trong meta.pagination.

### 4.1. Phiên, tổng quan và dự án

~~~text
EngineerSession {
  userId: Identifier,
  displayName: String,
  role: "TECHNICIAN",
  activeAssignmentCount: Integer
}

EngineerOverview {
  projectCounts: {
    HANDOVER: Integer,
    INITIAL_SURVEY: Integer,
    CONSTRUCTION_TO_OH: Integer,
    INSTALLATION: Integer,
    COMPLETED: Integer
  },
  upcomingVisits: VisitScheduleSummary[],
  constructionReportsRequired: Integer,
  incompleteMilestones: Integer,
  unreadNotifications: Integer,
  asOf: DateTime
}

EngineerProjectSummary {
  projectId: Identifier,
  projectName: String,
  stage: "HANDOVER | INITIAL_SURVEY | CONSTRUCTION_TO_OH | INSTALLATION | COMPLETED",
  owner: OwnerContactSummary,
  siteCount: Integer,
  activeAssignment: TechnicalAssignmentSummary | null,
  nextVisit: VisitScheduleSummary | null,
  updatedAt: DateTime
}

EngineerProjectDetail extends EngineerProjectSummary {
  owner: OwnerContact,
  sites: SiteSummary[],
  handoverSupport: HandoverSupportSummary | null,
  recentTechnicalContacts: TechnicalContactSummary[],
  recentVisitSchedules: VisitScheduleSummary[],
  installationPlanSummary: InstallationPlanSummary | null
}

OwnerContactSummary {
  displayName: String,
  phone: String
}

OwnerContact extends OwnerContactSummary {
  address: String
}

TechnicalAssignmentSummary {
  assignmentId: Identifier,
  technicianId: Identifier,
  status: "ACTIVE | REPLACED",
  assignedAt: DateTime
}

SiteSummary {
  siteId: Identifier,
  address: String,
  latitude: Decimal | null,
  longitude: Decimal | null,
  locationVerifiedAt: DateTime | null
}

HandoverSupportSummary {
  supportId: Identifier,
  status: "OPEN | COMPLETED",
  startedAt: DateTime,
  endedAt: DateTime | null
}

SiteLocation {
  projectId: Identifier,
  siteId: Identifier,
  address: String,
  latitude: Decimal | null,
  longitude: Decimal | null,
  updatedAt: DateTime,
  updatedBy: Identifier
}
~~~

GET /projects nhận stage, q, assignmentStatus, page, pageSize; assignmentStatus nhận ACTIVE hoặc REPLACED, mặc định ACTIVE. q tìm theo mã/tên dự án, tên chủ nhà hoặc địa chỉ. GET /projects/{projectId} trả Site và tóm tắt lịch gần nhất; lịch sử chi tiết dùng endpoint lịch/SiteVisit riêng.

Nếu Site chưa có tọa độ, endpoint location vẫn trả address và hai tọa độ null; ứng dụng có thể mở bản đồ theo địa chỉ. Trước khi tạo lịch PIT hoặc CONSTRUCTION_CHECK, Kỹ thuật phải ghi tọa độ bằng PATCH location để có điểm đích xác minh.

Body đầy đủ của PATCH location:

~~~json
{
  "address": "12 Nguyễn Trãi, Quận 5, TP. Hồ Chí Minh",
  "latitude": 10.7541,
  "longitude": 106.6678,
  "reason": "Đã xác minh lại ghim vị trí khi khảo sát"
}
~~~

Latitude phải trong khoảng −90..90, longitude −180..180; reason không rỗng. Mỗi lần đổi vị trí tạo audit record. LocationCheck lưu snapshot tọa độ công trình tại thời điểm kiểm tra để việc đổi ghim không làm thay đổi kết quả lịch sử.

### 4.2. Lịch và yêu cầu đổi/hủy

~~~text
VisitSchedule {
  scheduleId: Identifier,
  projectId: Identifier,
  siteId: Identifier,
  technicianId: Identifier,
  scheduledAt: DateTime,
  purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  status: "SCHEDULED | CANCELLED | SUPERSEDED",
  replacesScheduleId: Identifier | null,
  reminderSeries: ReminderSeriesSummary | null,
  siteVisitId: Identifier | null,
  createdAt: DateTime
}

VisitScheduleSummary {
  scheduleId: Identifier,
  siteId: Identifier,
  siteAddress: String,
  scheduledAt: DateTime,
  purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  status: "SCHEDULED | CANCELLED | SUPERSEDED"
}

ReminderSeriesSummary {
  status: "ACTIVE | SUPERSEDED",
  dueLocalDates: Date[],
  sentLocalDates: Date[]
}

VisitScheduleDetail extends VisitSchedule {
  projectName: String,
  owner: OwnerContactSummary,
  changeRequests: ScheduleChangeRequestSummary[],
  siteVisit: SiteVisitSummary | null
}

ScheduleChangeRequestSummary {
  requestId: Identifier,
  scheduleId: Identifier,
  requestedAction: "RESCHEDULE | CANCEL",
  status: "PENDING | APPROVED | REJECTED",
  requestedAt: DateTime,
  requestedDateTime: DateTime | null,
  reason: String,
  decisionReason: String | null
}

ScheduleChangeRequest extends ScheduleChangeRequestSummary {
  projectId: Identifier,
  siteId: Identifier,
  originalSchedule: VisitSchedule
}
~~~

Body tạo lịch:

~~~json
{
  "siteId": "site_01J8K4",
  "scheduledAt": "2026-12-12T09:30:00+07:00",
  "purpose": "INITIAL_SURVEY"
}
~~~

scheduledAt phải là thời điểm tương lai. Project phải có phân công ACTIVE, Site thuộc Project và lịch phải nằm trong giai đoạn phù hợp. PIT và CONSTRUCTION_CHECK yêu cầu Site có tọa độ đích, tạo chuỗi nhắc; INITIAL_SURVEY không yêu cầu tọa độ và không tạo chuỗi nhắc. Nếu cùng Site đã có lịch SCHEDULED cùng purpose và scheduledAt, request trùng trả 409 ML-RESOURCE-002.

Body yêu cầu đổi/hủy:

~~~json
{
  "requestedAction": "RESCHEDULE",
  "reason": "Chủ nhà đề nghị dời lịch do công trình chưa sẵn sàng",
  "requestedDateTime": "2026-12-15T09:30:00+07:00"
}
~~~

Khi requestedAction=RESCHEDULE, requestedDateTime bắt buộc và phải ở tương lai. Khi CANCEL, bỏ requestedDateTime hoặc gửi null. Mỗi lịch chỉ có một yêu cầu đang PENDING; Engineer không sửa trực tiếp lịch hoặc chuỗi nhắc.

### 4.3. SiteVisit, GPS, hiện trạng và báo cáo OH

~~~text
SiteVisitSummary {
  siteVisitId: Identifier,
  scheduleId: Identifier,
  visitedAt: DateTime,
  status: "IN_PROGRESS | PENDING_LOCATION_REVIEW | COMPLETED | REJECTED",
  locationReviewStatus: "NOT_REQUIRED | NOT_SUBMITTED | APPROVED | PENDING | REJECTED | OVERRIDDEN"
}

SiteVisitDetail extends SiteVisitSummary {
  projectId: Identifier,
  siteId: Identifier,
  purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  technicianId: Identifier,
  latestLocationCheck: LocationCheckSummary | null,
  condition: SiteCondition | null,
  constructionReport: ConstructionReport | null
}

LocationCheckSummary {
  locationCheckId: Identifier,
  capturedAt: DateTime | null,
  latitude: Decimal | null,
  longitude: Decimal | null,
  accuracyMeters: Decimal | null,
  targetLatitude: Decimal,
  targetLongitude: Decimal,
  distanceMeters: Integer | null,
  technicianConfirmedUnavailable: Boolean,
  reviewStatus: "APPROVED | PENDING | REJECTED | OVERRIDDEN"
}

LocationCheckRequest {
  capturedAt: DateTime | null,
  latitude: Decimal | null,
  longitude: Decimal | null,
  accuracyMeters: Decimal | null,
  gpsUnavailableReason: String | null,
  technicianConfirmedUnavailable: Boolean
}

LocationCheckResult extends LocationCheckSummary {
  siteVisitId: Identifier,
  reviewedAt: DateTime | null,
  reviewReason: String | null
}

Measurement {
  name: String,
  value: Decimal,
  unit: String
}

SiteCondition {
  conditionId: Identifier,
  siteVisitId: Identifier,
  measurements: Measurement[],
  conditionNotes: String,
  recordedAt: DateTime,
  updatedAt: DateTime
}

ConstructionReport {
  reportId: Identifier,
  projectId: Identifier,
  siteId: Identifier,
  siteVisitId: Identifier,
  ohCompletedAt: DateTime,
  reportContent: String,
  completedAt: DateTime,
  technicianId: Identifier
}
~~~

Body tạo SiteVisit:

~~~json
{"visitedAt":"2026-12-12T09:34:00+07:00"}
~~~

Nếu bỏ visitedAt, server dùng thời gian nhận request. Không cho tạo SiteVisit thứ hai cho cùng VisitSchedule. Buổi được tạo trước LocationCheck và ban đầu ở IN_PROGRESS. Với PIT/CONSTRUCTION_CHECK, locationReviewStatus ban đầu là NOT_SUBMITTED; với INITIAL_SURVEY là NOT_REQUIRED.

Body LocationCheck khi có GPS:

~~~json
{
  "capturedAt": "2026-12-12T09:35:00+07:00",
  "latitude": 10.7542,
  "longitude": 106.6679,
  "accuracyMeters": 12.5
}
~~~

Body khi không lấy được GPS:

~~~json
{
  "gpsUnavailableReason": "Thiết bị không nhận được tín hiệu GPS trong nhà",
  "technicianConfirmedUnavailable": true
}
~~~

LocationCheckRequest có hai dạng hợp lệ. GPS đáng tin cậy cần capturedAt, latitude, longitude, accuracyMeters không lớn hơn 50; gpsUnavailableReason phải null và technicianConfirmedUnavailable=false. Nếu không có GPS hoặc accuracyMeters lớn hơn 50, gpsUnavailableReason không rỗng và technicianConfirmedUnavailable=true; có thể gửi kèm tọa độ/độ chính xác kém để lưu bằng chứng, nhưng không được tự công nhận. Latitude và longitude phải cùng có hoặc cùng null. Server tính khoảng cách bằng Haversine so với snapshot tọa độ Site. Với GPS đáng tin cậy, khoảng cách ≤50 m tự đặt reviewStatus=APPROVED; khoảng cách lớn hơn 50 m đặt PENDING. GPS thiếu hoặc kém tin cậy cũng đặt PENDING. Engineer không có endpoint phê duyệt hoặc ghi đè.

Có thể gửi thêm LocationCheck khi trạng thái hiện hành còn PENDING; mọi lần gửi được giữ bất biến và lần hợp lệ mới nhất quyết định trạng thái hiện hành. Sau khi Admin quyết định hoặc vị trí được tự công nhận, không nhận thêm LocationCheck. SiteVisit bị REJECTED là trạng thái kết thúc; muốn khảo sát lại, Kỹ thuật tạo lịch mới.

Body ghi số đo/hiện trạng:

~~~json
{
  "measurements": [
    {"name": "Chiều rộng hố pit", "value": 1500, "unit": "mm"},
    {"name": "Chiều sâu hố pit", "value": 1400, "unit": "mm"}
  ],
  "conditionNotes": "Đã kiểm tra kích thước thực tế và ghi nhận hiện trạng thành hố."
}
~~~

measurements cần ít nhất một phần tử; name và unit không rỗng; value là số hữu hạn. conditionNotes bắt buộc. Client gửi toàn bộ biểu diễn hiện trạng trong PUT; cập nhật chỉ được chấp nhận khi SiteVisit còn IN_PROGRESS hoặc PENDING_LOCATION_REVIEW. Khi vị trí đã được chấp nhận và có SiteCondition, server đặt SiteVisit thành COMPLETED; nếu location review còn PENDING, SiteVisit chỉ chuyển sang COMPLETED sau khi Admin duyệt.

Body báo cáo OH:

~~~json
{
  "ohCompletedAt": "2027-01-08T15:00:00+07:00",
  "reportContent": "Công trình hoàn thiện điểm gác máy; các hạng mục xây dựng đã được kiểm tra."
}
~~~

Báo cáo gắn đúng SiteVisit của Site, mỗi Site có tối đa một ConstructionReport. Chỉ cho tạo khi SiteVisit ở trạng thái COMPLETED, có SiteCondition hợp lệ, lịch thuộc loại CONSTRUCTION_CHECK và báo cáo OH chưa tồn tại. ohCompletedAt không được sau thời điểm tạo báo cáo. Sau khi lưu, report không bị xóa; sửa chữa nghiệp vụ được ghi thành audit event. Project chỉ chuyển sang INSTALLATION sau khi từng Site thuộc Project có báo cáo OH.

### 4.4. Liên hệ khách và lắp đặt

~~~text
TechnicalContact {
  contactId: Identifier,
  projectId: Identifier,
  customerId: Identifier,
  technicianId: Identifier,
  channel: "IN_APP_CALL | PHONE | MESSAGE | OTHER",
  viaApp: Boolean,
  occurredAt: DateTime,
  connected: Boolean,
  audioRef: String | null,
  createdAt: DateTime
}

InstallationPlanSummary {
  installationPlanId: Identifier,
  projectId: Identifier,
  agreedStart: Date | null,
  agreedDays: Integer | null,
  completedAt: DateTime | null,
  completedMilestoneCount: Integer,
  requiredMilestoneCount: Integer
}

InstallationPlan extends InstallationPlanSummary {
  checklistTemplateVersion: String,
  milestones: InstallationMilestone[],
  progressUpdates: ProgressUpdate[]
}

InstallationMilestone {
  milestoneId: Identifier,
  siteId: Identifier | null,
  scopeLabel: String | null,
  name: String,
  required: Boolean,
  completedAt: DateTime | null,
  checklistItems: ChecklistItem[]
}

ChecklistItem {
  itemId: Identifier,
  code: String,
  description: String,
  required: Boolean,
  applicable: Boolean,
  completedAt: DateTime | null
}

ProgressUpdate {
  progressUpdateId: Identifier,
  details: String,
  recordedAt: DateTime,
  technicianId: Identifier
}
~~~

Body ghi nhận liên hệ:

~~~json
{
  "channel": "IN_APP_CALL",
  "viaApp": true,
  "occurredAt": "2026-12-12T11:15:00+07:00",
  "connected": true,
  "audioRef": "media_01J8K9"
}
~~~

audioRef tùy chọn và chỉ chấp nhận khi viaApp=true, thuộc cuộc gọi được phép ghi âm và quyền truy cập media được kiểm tra. Khi connected=true, contact gắn với Project và phân công hiện hành; hệ thống đóng HandoverSupport đang mở. Ghi nhận liên hệ không tự tạo cuộc gọi hoặc thu âm. audioRef là tham chiếu opaque tới audio asset do dịch vụ media/cuộc gọi dùng chung cấp và phải gắn với đúng Project; Engineer API chỉ gắn tham chiếu vào TechnicalContact, không nhận byte âm thanh.

Body ghi thỏa thuận lắp đặt:

~~~json
{"agreedStart":"2027-01-12","agreedDays":30}
~~~

Một Project có tối đa một InstallationPlan; plan bao quát Project và milestone có thể gắn Site qua siteId. agreedDays là số nguyên dương; agreedStart là ngày thỏa thuận với khách, không sớm hơn ngày hiện tại khi tạo. PUT agreement tạo plan lần đầu sau khi Project chuyển sang INSTALLATION; server gắn checklist template có phiên bản và milestone yêu cầu của Project. GET plan trả 404 ML-RESOURCE-001 trước khi plan được tạo. Các lần cập nhật thỏa thuận được audit; được cập nhật khi plan chưa hoàn tất, không cho đổi sau khi hoàn tất. API Engineer không sửa nội dung template.

Body cập nhật tiến độ:

~~~json
{"details":"Đã hoàn tất tập kết thiết bị và đang lắp ray dẫn hướng."}
~~~

details không rỗng. Server đóng dấu recordedAt và technicianId; tiến độ là nhật ký thêm mới, không ghi đè bản cũ.

Hoàn thành checklist item và milestone là command không có body. Server tự ghi completedAt. Item chỉ được hoàn thành một lần; lặp lại cùng idempotency key trả kết quả đã lưu. Milestone chỉ được hoàn thành khi checklist template tồn tại và tất cả item required=true đã hoàn tất. InstallationPlan chỉ được chốt khi mọi milestone required=true đã hoàn thành; không yêu cầu chữ ký hoặc nghiệm thu của Khách hàng.

### 4.5. Lịch dịch vụ và thông báo

~~~text
ServiceSchedule {
  serviceScheduleId: Identifier,
  projectId: Identifier,
  siteId: Identifier,
  technicianId: Identifier,
  serviceDate: Date,
  serviceKind: "MAINTENANCE | WARRANTY",
  status: "SCHEDULED | COMPLETED | CANCELLED",
  completedAt: DateTime | null,
  siteAddress: String,
  owner: OwnerContactSummary,
  reminderSeries: ReminderSeriesSummary | null
}

EngineerNotification {
  notificationId: Identifier,
  kind: "PROJECT_ASSIGNED | VISIT_SCHEDULED | VISIT_REMINDER | SCHEDULE_DECISION | LOCATION_REVIEW | SERVICE_REMINDER",
  message: String,
  createdAt: DateTime,
  sentAt: DateTime | null,
  readAt: DateTime | null,
  referenceType: "PROJECT | VISIT_SCHEDULE | SITE_VISIT | SERVICE_SCHEDULE | SCHEDULE_CHANGE_REQUEST" | null,
  referenceId: Identifier | null
}
~~~

GET service-schedules nhận from, to, serviceKind, page, pageSize; serviceKind nhận MAINTENANCE hoặc WARRANTY và chỉ trả lịch gắn Kỹ thuật hiện hành. GET notifications nhận kind, isRead, from, to, page, pageSize; mặc định không lọc isRead. Đánh dấu đọc không thay đổi trạng thái Project, lịch hoặc chuỗi nhắc.

## 5. Trạng thái và quy tắc xử lý

| Đối tượng | Quy tắc chuyển trạng thái |
|---|---|
| TechnicalAssignment | Engineer chỉ ghi khi assignment hiện hành là ACTIVE; assignment cũ REPLACED chỉ đọc lịch sử. |
| VisitSchedule | Tạo ở SCHEDULED; chỉ Admin quyết định yêu cầu đổi/hủy. Đổi đã duyệt tạo lịch mới, lịch cũ thành SUPERSEDED; hủy đã duyệt đặt CANCELLED; từ chối giữ lịch và nhắc hiện tại. |
| ScheduleChangeRequest | Một lịch có tối đa một yêu cầu PENDING. Nếu Admin từ chối, lịch gốc tiếp tục hoạt động và Engineer có thể gửi yêu cầu khác. Nếu Admin duyệt, Engineer chỉ thao tác trên lịch thay thế (nếu đổi) hoặc không thao tác tiếp trên lịch đã hủy. |
| ReminderSeries | PIT và CONSTRUCTION_CHECK có một chuỗi; khi lịch bị đổi/hủy, chuỗi cũ dừng và status thành SUPERSEDED. Chuỗi mới bắt đầu theo lịch thay thế đã được Admin duyệt. |
| SiteVisit | Tạo ở IN_PROGRESS. INITIAL_SURVEY có location review NOT_REQUIRED; PIT/CONSTRUCTION_CHECK bắt đầu NOT_SUBMITTED. GPS đạt ngưỡng hoặc ngoại lệ được Admin duyệt thì cho phép hoàn tất hiện trạng; SiteVisit thành COMPLETED khi có SiteCondition và vị trí đã được chấp nhận. GPS bị từ chối thì SiteVisit thành REJECTED và phải tạo lịch mới nếu cần khảo sát lại. |
| LocationCheck | Mỗi lần gửi tạo record bất biến. Trước khi được duyệt, lần gửi hợp lệ mới nhất là kết quả hiện hành; sau khi tự công nhận hoặc Admin quyết định thì khóa việc gửi thêm. Engineer không thể tự phê duyệt ngoại lệ hoặc ghi đè tọa độ. |
| SiteCondition | Một SiteVisit có tối đa một bản hiện trạng hiện hành; PUT tạo mới hoặc thay thế khi visit còn IN_PROGRESS hoặc PENDING_LOCATION_REVIEW. Khi location review đã chấp nhận và có SiteCondition, visit thành COMPLETED. Không cập nhật sau khi visit hoàn tất hoặc có báo cáo OH. |
| ConstructionReport | Một report cho mỗi Site; chỉ tạo sau buổi CONSTRUCTION_CHECK được công nhận và có SiteCondition. Project chuyển sang INSTALLATION sau khi mọi Site đều có report. |
| InstallationPlan | Tối đa một plan mỗi Project. Hoàn tất plan yêu cầu mọi milestone bắt buộc đã hoàn tất; không đóng khi template checklist bị thiếu hoặc còn item bắt buộc chưa xong. |
| ServiceSchedule | Read-only với Engineer; nguồn tạo/cập nhật lịch nằm ngoài API Engineer. API không xác nhận lịch dịch vụ đã hoàn thành. |
| Notification | readAt=null là chưa đọc; đánh dấu đọc là idempotent và không chặn công việc. |

## 6. Quy tắc lỗi theo nghiệp vụ

Lỗi dùng envelope và status tại [responses.md](../core/responses.md). Các mã dưới đây đã có trong [business_codes.md](../core/business_codes.md); Engineer API không tạo mã nghiệp vụ trùng hoặc tự đặt mã ngoài danh mục.

| Business code | HTTP | Điều kiện áp dụng |
|---|---:|---|
| ML-AUTH-001–003 | 401 | Token thiếu, sai, hết hạn hoặc bị thu hồi. |
| ML-AUTH-004 | 403 | Caller không có role Kỹ thuật hoặc endpoint yêu cầu quyền cao hơn. |
| ML-AUTH-005 | 403 | Project/resource ngoài phạm vi phân công được phép. |
| ML-REQ-002 | 422 | Thiếu field bắt buộc như reason, gpsUnavailableReason hoặc conditionNotes. |
| ML-REQ-003 | 422 | Sai enum, kiểu dữ liệu, tọa độ, thời gian hoặc nội dung field. |
| ML-REQ-004 | 400 | Path/query sai cú pháp, filter không hỗ trợ hoặc pagination ngoài giới hạn. |
| ML-REQ-007 | 409 | Idempotency key được gửi lại với payload khác. |
| ML-RESOURCE-001 | 404 | Resource không tồn tại hoặc không hiển thị trong phạm vi caller. |
| ML-RESOURCE-003 | 409 | Resource đã chốt, lịch đã đổi/hủy, visit đã tạo, Site chưa có tọa độ đích cho lịch PIT/kiểm tra hoặc trạng thái không cho phép command. |
| ML-SCHEDULE-103 | 422 | scheduledAt/requestedDateTime không hợp lệ hoặc không ở tương lai khi tạo lịch/yêu cầu đổi. |
| ML-VISIT-101 | 409 | Buổi có ngoại lệ vị trí nhưng chưa được Admin duyệt. |
| ML-VISIT-102 | 409 | GPS thiếu nhưng Kỹ thuật chưa xác nhận trước khi gửi Admin duyệt. |
| ML-CONTACT-101 | 422 | audioRef không hợp lệ hoặc gắn với contact không qua app/không được phép ghi âm. |
| ML-CONSTRUCTION-101 | 409 | Chưa hoàn tất báo cáo OH nhưng đang chuyển sang lắp đặt. |
| ML-INSTALL-101 | 409 | Milestone chưa có checklist template hợp lệ. |
| ML-INSTALL-102 | 409 | Còn checklist item bắt buộc chưa hoàn thành. |
| ML-INSTALL-103 | 409 | Còn milestone bắt buộc chưa hoàn thành khi chốt lắp đặt. |

Các lỗi giao thức dùng mã chung ML-REQ-001, ML-REQ-005–012; lỗi hệ thống/phụ thuộc dùng ML-SYS-001–004; HTTP status, retry và mã chi tiết theo hai tài liệu core đã dẫn ở trên.

## 7. Truy vết nghiệp vụ

| Nhóm API | Truy vết |
|---|---|
| Phiên, tổng quan, dự án và Site | BD C.2–C.6; UC-C03–UC-C11; AC-04–AC-06; SD-04–SD-06; CL-09–CL-16 |
| Lịch, nhắc lịch, SiteVisit và GPS | BD D.1–D.3; UC-D01–UC-D06; AC-07; SD-07–SD-08; CL-16–CL-18, CL-28–CL-29 |
| Hiện trạng, feedback và OH | BD C.6, D.2–D.4; UC-C10, UC-D04, UC-D07–UC-D08; AC-05, AC-07; SD-05, SD-08; CL-19–CL-21 |
| Liên hệ khách–Kỹ thuật | BD C.4–C.5; UC-C04, UC-C07–UC-C09; AC-06; SD-06; CL-13–CL-14 |
| Kế hoạch, checklist và tiến độ lắp đặt | BD E.1–E.3; UC-E01–UC-E04; AC-08; SD-09; CL-23–CL-26 |
| Lịch dịch vụ và thông báo | BD F; UC-F01; AC-09; SD-10; CL-27–CL-30 |

## 8. Ví dụ Request và Response

Ví dụ dưới đây rút gọn field không bắt buộc nhưng giữ đúng envelope và business code. Request ghi phải gửi Idempotency-Key; mọi ví dụ dùng access token minh họa, không phải credential thật.

### API 01 — Phiên Kỹ thuật

~~~http
GET /api/v1/engineer/session HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"userId":"usr_tech_01","displayName":"Nguyễn An","role":"TECHNICIAN","activeAssignmentCount":4},"meta":{},"traceId":"tr_001","errors":[]}
~~~

### API 02 — Tổng quan công việc

~~~http
GET /api/v1/engineer/overview HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"projectCounts":{"HANDOVER":1,"INITIAL_SURVEY":2,"CONSTRUCTION_TO_OH":3,"INSTALLATION":1,"COMPLETED":4},"upcomingVisits":[],"constructionReportsRequired":1,"incompleteMilestones":2,"unreadNotifications":3,"asOf":"2026-12-05T09:00:00+07:00"},"meta":{},"traceId":"tr_002","errors":[]}
~~~

### API 03 — Danh sách dự án

~~~http
GET /api/v1/engineer/projects?stage=CONSTRUCTION_TO_OH&page=1&pageSize=20 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":[{"projectId":"prj_01","projectName":"Thang máy Nguyễn Trãi","stage":"CONSTRUCTION_TO_OH","owner":{"displayName":"Trần Bình","phone":"+84901234567"},"siteCount":1,"activeAssignment":{"assignmentId":"asg_01","technicianId":"usr_tech_01","status":"ACTIVE","assignedAt":"2026-12-01T10:00:00+07:00"},"nextVisit":null,"updatedAt":"2026-12-04T16:00:00+07:00"}],"meta":{"pagination":{"page":1,"pageSize":20,"total":1,"totalPages":1}},"traceId":"tr_003","errors":[]}
~~~

### API 04 — Chi tiết dự án

~~~http
GET /api/v1/engineer/projects/prj_01 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"projectId":"prj_01","projectName":"Thang máy Nguyễn Trãi","stage":"CONSTRUCTION_TO_OH","owner":{"displayName":"Trần Bình","phone":"+84901234567","address":"12 Nguyễn Trãi, TP. Hồ Chí Minh"},"siteCount":1,"activeAssignment":{"assignmentId":"asg_01","technicianId":"usr_tech_01","status":"ACTIVE","assignedAt":"2026-12-01T10:00:00+07:00"},"nextVisit":null,"updatedAt":"2026-12-04T16:00:00+07:00","sites":[{"siteId":"site_01","address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","latitude":10.7541,"longitude":106.6678,"locationVerifiedAt":null}],"handoverSupport":{"supportId":"hs_01","status":"OPEN","startedAt":"2026-12-01T10:00:00+07:00","endedAt":null},"recentTechnicalContacts":[],"recentVisitSchedules":[],"installationPlanSummary":null},"meta":{},"traceId":"tr_004","errors":[]}
~~~

### API 05 — Vị trí công trình

~~~http
GET /api/v1/engineer/projects/prj_01/sites/site_01/location HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"projectId":"prj_01","siteId":"site_01","address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","latitude":10.7541,"longitude":106.6678,"updatedAt":"2026-12-01T10:00:00+07:00","updatedBy":"usr_admin_01"},"meta":{},"traceId":"tr_005","errors":[]}
~~~

### API 06 — Cập nhật vị trí công trình

~~~http
PATCH /api/v1/engineer/projects/prj_01/sites/site_01/location HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-site-location-001

{"address":"12 Nguyễn Trãi, Quận 5, TP. Hồ Chí Minh","latitude":10.7541,"longitude":106.6678,"reason":"Đã xác minh lại ghim vị trí khi khảo sát"}
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Đã cập nhật vị trí công trình.","data":{"projectId":"prj_01","siteId":"site_01","address":"12 Nguyễn Trãi, Quận 5, TP. Hồ Chí Minh","latitude":10.7541,"longitude":106.6678,"updatedAt":"2026-12-12T09:40:00+07:00","updatedBy":"usr_tech_01"},"meta":{},"traceId":"tr_006","errors":[]}
~~~

### API 07 — Danh sách lịch

~~~http
GET /api/v1/engineer/projects/prj_01/visit-schedules?siteId=site_01&status=SCHEDULED&page=1&pageSize=20 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":[{"scheduleId":"sch_01","siteId":"site_01","siteAddress":"12 Nguyễn Trãi, TP. Hồ Chí Minh","scheduledAt":"2026-12-15T09:30:00+07:00","purpose":"CONSTRUCTION_CHECK","status":"SCHEDULED"}],"meta":{"pagination":{"page":1,"pageSize":20,"total":1,"totalPages":1}},"traceId":"tr_007","errors":[]}
~~~

### API 08 — Tạo lịch

~~~http
POST /api/v1/engineer/projects/prj_01/visit-schedules HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-schedule-001

{"siteId":"site_01","scheduledAt":"2026-12-15T09:30:00+07:00","purpose":"CONSTRUCTION_CHECK"}
~~~

~~~json
{"success":true,"businessCode":"ML-SCHEDULE-001","message":"Đã tạo lịch kiểm tra.","data":{"scheduleId":"sch_02","projectId":"prj_01","siteId":"site_01","technicianId":"usr_tech_01","scheduledAt":"2026-12-15T09:30:00+07:00","purpose":"CONSTRUCTION_CHECK","status":"SCHEDULED","replacesScheduleId":null,"reminderSeries":{"status":"ACTIVE","dueLocalDates":["2026-12-12","2026-12-13","2026-12-14"],"sentLocalDates":[]},"siteVisitId":null,"createdAt":"2026-12-05T10:00:00+07:00"},"meta":{},"traceId":"tr_008","errors":[]}
~~~

### API 09 — Chi tiết lịch

~~~http
GET /api/v1/engineer/visit-schedules/sch_02 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"scheduleId":"sch_02","projectId":"prj_01","siteId":"site_01","technicianId":"usr_tech_01","scheduledAt":"2026-12-15T09:30:00+07:00","purpose":"CONSTRUCTION_CHECK","status":"SCHEDULED","replacesScheduleId":null,"reminderSeries":{"status":"ACTIVE","dueLocalDates":["2026-12-12","2026-12-13","2026-12-14"],"sentLocalDates":[]},"siteVisitId":null,"createdAt":"2026-12-05T10:00:00+07:00","projectName":"Thang máy Nguyễn Trãi","owner":{"displayName":"Trần Bình","phone":"+84901234567"},"changeRequests":[],"siteVisit":null},"meta":{},"traceId":"tr_009","errors":[]}
~~~

### API 10 — Yêu cầu đổi lịch

~~~http
POST /api/v1/engineer/visit-schedules/sch_02/change-requests HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-schedule-change-001

{"requestedAction":"RESCHEDULE","reason":"Chủ nhà đề nghị dời lịch","requestedDateTime":"2026-12-16T09:30:00+07:00"}
~~~

~~~json
{"success":true,"businessCode":"ML-COM-001","message":"Đã gửi yêu cầu đổi lịch cho Admin.","data":{"requestId":"scr_01","scheduleId":"sch_02","requestedAction":"RESCHEDULE","status":"PENDING","requestedAt":"2026-12-05T10:05:00+07:00","requestedDateTime":"2026-12-16T09:30:00+07:00","reason":"Chủ nhà đề nghị dời lịch","decisionReason":null,"projectId":"prj_01","siteId":"site_01"},"meta":{},"traceId":"tr_010","errors":[]}
~~~

### API 11 — Ghi nhận buổi công trình

~~~http
POST /api/v1/engineer/visit-schedules/sch_02/site-visits HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-site-visit-001

{"visitedAt":"2026-12-15T09:34:00+07:00"}
~~~

~~~json
{"success":true,"businessCode":"ML-VISIT-001","message":"Đã ghi nhận buổi công trình.","data":{"siteVisitId":"visit_01","scheduleId":"sch_02","visitedAt":"2026-12-15T09:34:00+07:00","status":"IN_PROGRESS","locationReviewStatus":"NOT_SUBMITTED"},"meta":{},"traceId":"tr_011","errors":[]}
~~~

### API 12 — Chi tiết buổi công trình

~~~http
GET /api/v1/engineer/site-visits/visit_01 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"siteVisitId":"visit_01","scheduleId":"sch_02","visitedAt":"2026-12-15T09:34:00+07:00","status":"IN_PROGRESS","locationReviewStatus":"NOT_SUBMITTED","projectId":"prj_01","siteId":"site_01","purpose":"CONSTRUCTION_CHECK","technicianId":"usr_tech_01","latestLocationCheck":null,"condition":null,"constructionReport":null},"meta":{},"traceId":"tr_012","errors":[]}
~~~

### API 13 — Gửi GPS

~~~http
POST /api/v1/engineer/site-visits/visit_01/location-checks HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-location-check-001

{"capturedAt":"2026-12-15T09:35:00+07:00","latitude":10.7542,"longitude":106.6679,"accuracyMeters":12.5}
~~~

~~~json
{"success":true,"businessCode":"ML-COM-001","message":"Đã ghi nhận vị trí công trình.","data":{"locationCheckId":"loc_01","siteVisitId":"visit_01","capturedAt":"2026-12-15T09:35:00+07:00","latitude":10.7542,"longitude":106.6679,"accuracyMeters":12.5,"targetLatitude":10.7541,"targetLongitude":106.6678,"distanceMeters":16,"technicianConfirmedUnavailable":false,"reviewStatus":"APPROVED","reviewedAt":null,"reviewReason":null},"meta":{},"traceId":"tr_013","errors":[]}
~~~

### API 14 — Ghi/cập nhật hiện trạng

~~~http
PUT /api/v1/engineer/site-visits/visit_01/condition HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-condition-001

{"measurements":[{"name":"Chiều rộng hố pit","value":1500,"unit":"mm"}],"conditionNotes":"Đã kiểm tra kích thước thực tế."}
~~~

~~~json
{"success":true,"businessCode":"ML-CONSTRUCTION-001","message":"Đã ghi nhận số đo và hiện trạng.","data":{"conditionId":"cond_01","siteVisitId":"visit_01","measurements":[{"name":"Chiều rộng hố pit","value":1500,"unit":"mm"}],"conditionNotes":"Đã kiểm tra kích thước thực tế.","recordedAt":"2026-12-15T10:00:00+07:00","updatedAt":"2026-12-15T10:00:00+07:00"},"meta":{},"traceId":"tr_014","errors":[]}
~~~

### API 15 — Báo cáo OH

~~~http
POST /api/v1/engineer/site-visits/visit_01/construction-report HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-oh-report-001

{"ohCompletedAt":"2027-01-08T15:00:00+07:00","reportContent":"Công trình hoàn thiện điểm gác máy; các hạng mục đã được kiểm tra."}
~~~

~~~json
{"success":true,"businessCode":"ML-CONSTRUCTION-002","message":"Đã hoàn thành báo cáo OH.","data":{"reportId":"report_01","projectId":"prj_01","siteId":"site_01","siteVisitId":"visit_01","ohCompletedAt":"2027-01-08T15:00:00+07:00","reportContent":"Công trình hoàn thiện điểm gác máy; các hạng mục đã được kiểm tra.","completedAt":"2027-01-08T15:10:00+07:00","technicianId":"usr_tech_01"},"meta":{},"traceId":"tr_015","errors":[]}
~~~

### API 16 — Ghi nhận liên hệ

~~~http
POST /api/v1/engineer/projects/prj_01/technical-contacts HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-contact-001

{"channel":"IN_APP_CALL","viaApp":true,"occurredAt":"2026-12-12T11:15:00+07:00","connected":true,"audioRef":"media_01J8K9"}
~~~

~~~json
{"success":true,"businessCode":"ML-CONTACT-001","message":"Đã ghi nhận liên hệ khách hàng.","data":{"contactId":"contact_01","projectId":"prj_01","customerId":"usr_customer_01","technicianId":"usr_tech_01","channel":"IN_APP_CALL","viaApp":true,"occurredAt":"2026-12-12T11:15:00+07:00","connected":true,"audioRef":"media_01J8K9","createdAt":"2026-12-12T11:16:00+07:00"},"meta":{},"traceId":"tr_016","errors":[]}
~~~

### API 17 — Kế hoạch lắp đặt

~~~http
GET /api/v1/engineer/projects/prj_01/installation-plan HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"installationPlanId":"iplan_01","projectId":"prj_01","agreedStart":"2027-01-12","agreedDays":30,"completedAt":null,"completedMilestoneCount":0,"requiredMilestoneCount":1,"checklistTemplateVersion":"2026.1","milestones":[{"milestoneId":"mile_01","siteId":"site_01","scopeLabel":null,"name":"Hố xây","required":true,"completedAt":null,"checklistItems":[{"itemId":"item_01","code":"PIT_DIMENSIONS","description":"Xác nhận kích thước hố pit","required":true,"completedAt":null}]}],"progressUpdates":[]},"meta":{},"traceId":"tr_017","errors":[]}
~~~

### API 18 — Thời gian lắp đặt đã thỏa thuận

~~~http
PUT /api/v1/engineer/projects/prj_01/installation-plan/agreement HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-install-agreement-001

{"agreedStart":"2027-01-12","agreedDays":30}
~~~

~~~json
{"success":true,"businessCode":"ML-COM-001","message":"Đã ghi nhận thời gian lắp đặt.","data":{"installationPlanId":"iplan_01","projectId":"prj_01","agreedStart":"2027-01-12","agreedDays":30,"completedAt":null,"completedMilestoneCount":0,"requiredMilestoneCount":3},"meta":{},"traceId":"tr_018","errors":[]}
~~~

### API 19 — Cập nhật tiến độ

~~~http
POST /api/v1/engineer/installation-plans/iplan_01/progress-updates HTTP/1.1
Authorization: Bearer <accessToken>
Content-Type: application/json; charset=utf-8
Accept: application/json
Idempotency-Key: eng-progress-001

{"details":"Đã hoàn tất tập kết thiết bị và đang lắp ray dẫn hướng."}
~~~

~~~json
{"success":true,"businessCode":"ML-INSTALL-001","message":"Đã ghi nhận tiến độ lắp đặt.","data":{"progressUpdateId":"progress_01","details":"Đã hoàn tất tập kết thiết bị và đang lắp ray dẫn hướng.","recordedAt":"2027-01-15T16:00:00+07:00","technicianId":"usr_tech_01"},"meta":{},"traceId":"tr_019","errors":[]}
~~~

### API 20 — Hoàn thành checklist item

~~~http
POST /api/v1/engineer/installation-milestones/mile_01/checklist-items/item_01/completion HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
Idempotency-Key: eng-checklist-001
~~~

~~~json
{"success":true,"businessCode":"ML-INSTALL-002","message":"Đã hoàn thành chỉ mục checklist.","data":{"itemId":"item_01","code":"PIT_DIMENSIONS","description":"Xác nhận kích thước hố pit","required":true,"completedAt":"2027-01-15T16:10:00+07:00"},"meta":{},"traceId":"tr_020","errors":[]}
~~~

### API 21 — Hoàn thành milestone

~~~http
POST /api/v1/engineer/installation-milestones/mile_01/completion HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
Idempotency-Key: eng-milestone-001
~~~

~~~json
{"success":true,"businessCode":"ML-INSTALL-003","message":"Đã xác nhận hoàn thành mốc lắp đặt.","data":{"milestoneId":"mile_01","siteId":"site_01","scopeLabel":null,"name":"Hố xây","required":true,"completedAt":"2027-01-15T16:15:00+07:00","checklistItems":[]},"meta":{},"traceId":"tr_021","errors":[]}
~~~

### API 22 — Chốt hoàn thành lắp đặt

~~~http
POST /api/v1/engineer/installation-plans/iplan_01/completion HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
Idempotency-Key: eng-install-close-001
~~~

~~~json
{"success":true,"businessCode":"ML-INSTALL-004","message":"Đã chốt hoàn thành lắp đặt.","data":{"installationPlanId":"iplan_01","projectId":"prj_01","agreedStart":"2027-01-12","agreedDays":30,"completedAt":"2027-02-10T17:00:00+07:00","completedMilestoneCount":3,"requiredMilestoneCount":3},"meta":{},"traceId":"tr_022","errors":[]}
~~~

### API 23 — Danh sách lịch dịch vụ

~~~http
GET /api/v1/engineer/service-schedules?from=2027-01-01T00:00:00%2B07:00&to=2027-01-31T23:59:59%2B07:00&page=1&pageSize=20 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":[{"serviceScheduleId":"svc_01","projectId":"prj_01","siteId":"site_01","technicianId":"usr_tech_01","serviceDate":"2027-01-20","serviceKind":"WARRANTY","siteAddress":"12 Nguyễn Trãi, TP. Hồ Chí Minh","owner":{"displayName":"Trần Bình","phone":"+84901234567"},"reminderSeries":{"status":"ACTIVE","dueLocalDates":["2027-01-17","2027-01-18","2027-01-19"],"sentLocalDates":[]}}],"meta":{"pagination":{"page":1,"pageSize":20,"total":1,"totalPages":1}},"traceId":"tr_023","errors":[]}
~~~

### API 24 — Chi tiết lịch dịch vụ

~~~http
GET /api/v1/engineer/service-schedules/svc_01 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":{"serviceScheduleId":"svc_01","projectId":"prj_01","siteId":"site_01","technicianId":"usr_tech_01","serviceDate":"2027-01-20","serviceKind":"WARRANTY","siteAddress":"12 Nguyễn Trãi, TP. Hồ Chí Minh","owner":{"displayName":"Trần Bình","phone":"+84901234567"},"reminderSeries":{"status":"ACTIVE","dueLocalDates":["2027-01-17","2027-01-18","2027-01-19"],"sentLocalDates":[]}},"meta":{},"traceId":"tr_024","errors":[]}
~~~

### API 25 — Danh sách thông báo

~~~http
GET /api/v1/engineer/notifications?kind=VISIT_REMINDER&isRead=false&page=1&pageSize=20 HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
~~~

~~~json
{"success":true,"businessCode":"ML-COM-000","message":"Thành công.","data":[{"notificationId":"ntf_01","kind":"VISIT_REMINDER","message":"Ngày mai có lịch kiểm tra công trình.","createdAt":"2026-12-14T09:00:00+07:00","sentAt":"2026-12-14T09:00:01+07:00","readAt":null,"referenceType":"VISIT_SCHEDULE","referenceId":"sch_02"}],"meta":{"pagination":{"page":1,"pageSize":20,"total":1,"totalPages":1}},"traceId":"tr_025","errors":[]}
~~~

### API 26 — Đánh dấu thông báo đã đọc

~~~http
POST /api/v1/engineer/notifications/ntf_01/read HTTP/1.1
Authorization: Bearer <accessToken>
Accept: application/json
Idempotency-Key: eng-notification-read-001
~~~

~~~json
{"success":true,"businessCode":"ML-NOTIFY-002","message":"Đã đánh dấu thông báo đã đọc.","data":{"notificationId":"ntf_01","kind":"VISIT_REMINDER","message":"Ngày mai có lịch kiểm tra công trình.","createdAt":"2026-12-14T09:00:00+07:00","sentAt":"2026-12-14T09:00:01+07:00","readAt":"2026-12-14T10:00:00+07:00","referenceType":"VISIT_SCHEDULE","referenceId":"sch_02"},"meta":{},"traceId":"tr_026","errors":[]}
~~~

## 9. Nguyên tắc triển khai

- Server phải kiểm tra role, assignment hiện hành, quyền trên Project/Site và trạng thái resource cho từng request; client không thể tự đặt technicianId, completedAt, readAt, distanceMeters hoặc kết quả phê duyệt.
- Các thao tác tạo lịch, SiteVisit, LocationCheck, hiện trạng, report, progress, checklist, milestone, contact và notification read phải hỗ trợ idempotency theo chuẩn chung.
- Không xóa lịch sử SiteVisit, LocationCheck, SiteCondition, ConstructionReport, ProgressUpdate, checklist completion hoặc assignment. Dữ liệu lịch sử phục vụ đối soát và audit.
- Không coi việc gửi thông báo là bằng chứng người nhận đã đọc; không yêu cầu xác nhận đọc để tiếp tục lịch hoặc công việc.
- API Kỹ thuật không quyết định phân công, không duyệt lịch đổi/hủy, không duyệt GPS, không sửa đánh giá khách hàng và không tự tạo lịch dịch vụ.
