# META LIFT — Đặc tả API Sale

- **DocID:** ML-API-SALE-01 · **Phiên bản:** 1.0
- **Trạng thái:** Tài liệu chuẩn API Sale
- **Ngày:** 2026-12-05
- **Căn cứ nghiệp vụ:** [BD](../../bd/0.bd.md); [UC V1.1](../../diagrams/UC/MetaLift_UseCase_v1.1.md), [AC V1.1](../../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md), [Class Diagram V1.1](../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md), [Sequence Diagram V1.1](../../diagrams/SD/MetaLift_SequenceDiagram_v1.1.md).
- **Chuẩn dùng chung:** [API Admin](admin.md), [API Kỹ thuật](engineer.md), [Request](../core/requests.md), [Response](../core/responses.md), [Business Code](../core/business_codes.md).

## 1. Mục tiêu và phạm vi

Tài liệu này quy định API cho Sale từ lúc tiếp nhận hồ sơ khách hàng đến chăm sóc, theo dõi kết quả phân tích, yêu cầu tạo hợp đồng, ghi nhận ký, liên kết khách với dự án, gửi yêu cầu bàn giao và theo dõi hỗ trợ đến khi khách kết nối được với Kỹ thuật.

API Sale đọc các resource do Sale hoặc luồng nghiệp vụ liên quan tạo; chỉ ghi dữ liệu do Sale chịu trách nhiệm. API Admin xử lý duyệt yêu cầu tạo hợp đồng và phân công. API Kỹ thuật tạo lịch, ghi nhận liên hệ, khảo sát và tiến độ. API Khách hàng xử lý đăng ký tài khoản và các thao tác của khách. Các API thuộc các vai trò khác không được lặp lại trong tài liệu này.

Sale API không cấp access token. Dịch vụ xác thực chung cấp token; client gọi phiên hiện tại qua endpoint Sale Session. Cuộc gọi do ứng dụng di động và dịch vụ tổng đài/cuộc gọi thực hiện; Sale API lưu nội dung chăm sóc và tham chiếu ghi âm đã được cấp. Tài liệu không định nghĩa giao thức riêng cho nhà cung cấp điện thoại, SMS hoặc Zalo.

### 1.1. Luồng nghiệp vụ được hỗ trợ

1. Sale tiếp nhận hoặc cập nhật Lead được gắn với tài khoản Sale hiện tại.
2. Sale ghi nhận cuộc gọi/tin nhắn. Sau khi bằng chứng được lưu, hệ thống đưa đánh giá chăm sóc và phân tích khách hàng vào xử lý bất đồng bộ.
3. Sale gửi yêu cầu tạo hợp đồng cho Admin. Chỉ yêu cầu được duyệt mới cho phép lập lịch ký.
4. Sale ghi nhận ký thực tế kèm ảnh hợp lệ. Khi xác nhận ký thành công, hệ thống tạo Project một lần cho hợp đồng.
5. Sale liên kết tài khoản Khách hàng đã đăng ký với Project, gửi ProjectRequest và theo dõi trạng thái phân công/hỗ trợ.
6. Kỹ thuật ghi nhận liên hệ thành công; hệ thống tự đóng HandoverSupport. Sale đọc trạng thái Project và nhận thông báo lịch khảo sát ban đầu.

### 1.2. Quy ước suy diễn được chốt

| Chủ đề | Quy tắc API Sale |
|---|---|
| Nguồn Lead | Sale gửi hồ sơ do nhân sự cung cấp qua POST Lead; server gắn Sale từ access token, không nhận saleId từ client. |
| Phạm vi dữ liệu | Sale chỉ đọc và ghi Lead, hợp đồng, Project, yêu cầu bàn giao, thông báo và minh chứng thuộc phạm vi của mình. |
| Chấm điểm và phân tích | Phân tích tự chạy sau khi ghi hội thoại. Sale không tạo hoặc sửa điểm/insight; kết quả có thể được ghi nhiều lần và hiển thị theo thời gian. |
| Duyệt hợp đồng | ContractCreationRequest là luồng duyệt riêng. Admin quyết định; duyệt không đồng nghĩa duyệt ProjectRequest. |
| Tạo Project | Project được tạo khi SigningRecord được xác nhận hợp lệ; mỗi hợp đồng đã ký tương ứng một Project. Project có thể chứa nhiều Site. |
| Đăng ký Khách hàng | Khách tự đăng ký qua API Khách hàng. Sale chỉ liên kết tài khoản đã đăng ký, đã xác minh số điện thoại khớp số điện thoại của Lead/chủ nhà. |
| Bàn giao | ProjectRequest được gửi thẳng vào hàng chờ Admin, không có bước duyệt ProjectRequest riêng. HandoverSupport bắt đầu khi ProjectRequest được gửi. |
| Kết thúc hỗ trợ | Khi Kỹ thuật ghi TechnicalContact với connected=true, hệ thống tự đóng HandoverSupport. Sale không có API đóng thủ công. |
| Nội dung liên hệ | API lưu nội dung Sale ghi nhận và tham chiếu nội dung/ghi âm. Không gọi trực tiếp nhà cung cấp SMS/Zalo/điện thoại. Ghi âm chỉ được gắn khi cuộc gọi qua app được phép ghi và đã ghi nhận đồng ý. |
| Lưu trữ media | Media dùng reference riêng tư; chính sách vòng đời do dịch vụ media dùng chung thực thi. API chỉ trả URL tải ngắn hạn khi người gọi có quyền. |

## 2. Quy ước API chung

### 2.1. Giao thức và kiểu dữ liệu

| Quy ước | Giá trị |
|---|---|
| Giao thức | HTTPS, REST, JSON UTF-8 |
| Base path Sale | /api/v1/sale |
| Định danh | Chuỗi opaque do server cấp; client không phân tích ID |
| Tên trường | camelCase; enum phân biệt chữ hoa/thường |
| Ngày | YYYY-MM-DD |
| Thời điểm | ISO 8601 có offset; lưu chuẩn UTC, hiển thị theo Asia/Ho_Chi_Minh |
| Phân trang | page mặc định 1; pageSize mặc định 20, tối đa 100; mặc định createdAt giảm dần |
| Query from/to | DateTime ISO 8601 có offset, bao gồm cả hai biên; from không sau to |

ID trong path và body phải thuộc quyền truy cập của Sale hiện tại. Không dùng client truyền saleId để chọn phạm vi hoặc thay đổi chủ sở hữu.

### 2.2. Xác thực, phân quyền và dữ liệu cá nhân

- Mọi endpoint yêu cầu Authorization: Bearer <accessToken> do dịch vụ xác thực chung cấp. Role API là SALE.
- Server lấy saleId từ token và kiểm tra quyền trên từng request. Client không thể tự đổi vai trò hoặc mở rộng phạm vi bằng query/body.
- Resource ngoài phạm vi được trả 403 ML-AUTH-005; resource không tồn tại hoặc không hiển thị trong phạm vi được trả 404 ML-RESOURCE-001 để không làm lộ ID.
- CCCD chỉ trả đầy đủ trong chi tiết yêu cầu hợp đồng của chính Sale. Danh sách trả nationalIdMasked. Lead/project summary không trả CCCD.
- Media access kiểm tra quyền trên resource cha và mục đích media. Không ghi downloadUrl vào log, không dùng URL làm định danh và không chia sẻ URL cho người khác.
- Ghi âm chỉ nhận audioRef do dịch vụ cuộc gọi dùng chung cấp cho cuộc gọi qua app được phép ghi. Body phải ghi nhận consentCaptured=true và consentedAt trước thời điểm ghi âm; không gửi audioRef khi chưa có đồng ý hợp lệ.

### 2.3. Request, Response và tính lặp an toàn

- Mọi response dùng envelope, HTTP status và error body tại responses.md. API đọc trả ML-COM-000 trừ khi danh mục ghi rõ mã miền; API tạo resource trả ML-COM-001 trừ khi danh mục ghi rõ mã miền.
- Mọi response có traceId và errors. Response danh sách có meta.pagination. Response thành công không có resource dùng HTTP 200 và data=null; không dùng 204.
- Request JSON dùng Content-Type: application/json; charset=utf-8 và Accept: application/json. Tải ảnh dùng multipart/form-data; client tự tạo boundary.
- Mọi thao tác ghi gửi Idempotency-Key. Server giữ kết quả command 24 giờ; cùng key/cùng payload trả lại kết quả đã lưu, cùng key/khác payload trả 409 ML-REQ-007.
- Audit event bất biến cho mọi thao tác ghi có actorId, actorRole, action, entityType, entityId, occurredAt và reason nếu có. Thời điểm audit do server tạo.
- Client xử lý theo HTTP status và businessCode, không rẽ nhánh theo message. Không retry tự động lỗi 409/422.

## 3. Danh mục API

Trong cột Request, Path là tham số đường dẫn, Query là tham số truy vấn, Body là JSON; multipart là tải tệp theo chuẩn Request chung. Dấu — nghĩa là không có body.

### 3.1. Phiên, tổng quan và hồ sơ khách hàng

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 1 | Lấy phiên Sale hiện tại | GET /api/v1/sale/session | 200 · ML-COM-000 · SaleSession | Không có body | Trả Sale hiện tại và quyền hiệu lực để client dựng giao diện trong đúng phạm vi. |
| 2 | Lấy tổng quan công việc Sale | GET /api/v1/sale/overview | 200 · ML-COM-000 · SaleOverview | Không có body | Trả số Lead theo tiềm năng, yêu cầu hợp đồng cần Admin/Sale xử lý, lịch ký, hỗ trợ bàn giao và thông báo chưa đọc. |
| 3 | Danh sách Lead được giao | GET /api/v1/sale/leads | 200 · ML-COM-000 · Page<LeadSummary> | Query: q?, potential?, lastActivityFrom?, lastActivityTo?, page?, pageSize? | Tìm và lọc hồ sơ thuộc Sale hiện tại; không trả Lead của Sale khác. |
| 4 | Tiếp nhận hồ sơ khách hàng | POST /api/v1/sale/leads | 201 · ML-LEAD-001 · LeadDetail | Body: phone, fullName, age, address, objective, initialPotential | Ghi nhận hồ sơ do nhân sự cung cấp và gắn với Sale hiện tại. |
| 5 | Chi tiết Lead | GET /api/v1/sale/leads/{leadId} | 200 · ML-COM-000 · LeadDetail | Path: leadId | Xem hồ sơ, hoạt động gần nhất và insight mới nhất trong phạm vi Sale. |
| 6 | Cập nhật Lead | PATCH /api/v1/sale/leads/{leadId} | 200 · ML-LEAD-002 · LeadDetail | Path: leadId; Body: một hoặc nhiều trường Lead được phép cập nhật | Cập nhật thông tin nguồn; không ghi đè kết quả phân tích AI. |

### 3.2. Hội thoại, đánh giá chăm sóc và insight

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 7 | Danh sách hội thoại của Lead | GET /api/v1/sale/leads/{leadId}/conversations | 200 · ML-COM-000 · Page<ConversationSummary> | Path: leadId; Query: kind?, channel?, from?, to?, page?, pageSize? | Xem lịch sử gọi/nhắn tin và trạng thái phân tích. |
| 8 | Ghi nhận hội thoại chăm sóc | POST /api/v1/sale/leads/{leadId}/conversations | 202 · ML-CARE-003 · ConversationAccepted | Path: leadId; Body: kind, channel, occurredAt, contentText?, audioRef?, consentCaptured?, consentedAt? | Lưu bằng chứng chăm sóc và đưa đánh giá/phân tích vào xử lý nền. |
| 9 | Chi tiết hội thoại | GET /api/v1/sale/conversations/{conversationId} | 200 · ML-COM-000 · ConversationDetail | Path: conversationId | Đọc nội dung, media reference và trạng thái xử lý của hội thoại thuộc Lead Sale. |
| 10 | Trạng thái xử lý phân tích | GET /api/v1/sale/operations/{operationId} | 200 · ML-COM-000 · AnalysisOperation | Path: operationId | Theo dõi công việc đánh giá/insight đã được nhận xử lý nền. |
| 11 | Danh sách đánh giá chăm sóc | GET /api/v1/sale/leads/{leadId}/care-evaluations | 200 · ML-COM-000 · Page<CareEvaluation> | Path: leadId; Query: conversationId?, from?, to?, page?, pageSize? | Xem điểm, kết quả đạt và minh chứng theo tiêu chí Q03. |
| 12 | Chi tiết đánh giá chăm sóc | GET /api/v1/sale/care-evaluations/{evaluationId} | 200 · ML-COM-000 · CareEvaluation | Path: evaluationId | Xem đầy đủ tiêu chí và evidenceRef thuộc đánh giá của Sale hiện tại. |
| 13 | Danh sách phân tích khách hàng | GET /api/v1/sale/leads/{leadId}/insights | 200 · ML-COM-000 · Page<CustomerInsight> | Path: leadId; Query: conversationId?, from?, to?, page?, pageSize? | Xem lịch sử tiềm năng, cảm xúc và gợi ý tiếp cận do hệ thống phân tích. |
| 14 | Chi tiết phân tích khách hàng | GET /api/v1/sale/insights/{insightId} | 200 · ML-COM-000 · CustomerInsight | Path: insightId | Xem nội dung phân tích và bằng chứng nguồn của insight. |

### 3.3. Media và minh chứng ký

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 15 | Lấy quyền tải media | GET /api/v1/media/{mediaRef}/access | 200 · ML-COM-000 · MediaAccess | Path: mediaRef | Cấp downloadUrl riêng tư, thời hạn ngắn cho nội dung người gọi được phép xem/nghe. Đây là dịch vụ media dùng chung. |
| 16 | Tải ảnh minh chứng ký | POST /api/v1/sale/signing-records/{recordId}/photos | 201 · ML-COM-001 · SigningPhoto | Path: recordId; multipart: file + metadata JSON gồm capturedAt | Tải ảnh chụp khi ký và gắn ảnh với nhật ký ký. Chỉ nhận JPEG, PNG hoặc WebP, tối đa 10 MiB mỗi ảnh. |

### 3.4. Yêu cầu tạo hợp đồng và nhật ký ký

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 17 | Danh sách yêu cầu tạo hợp đồng | GET /api/v1/sale/contract-creation-requests | 200 · ML-COM-000 · Page<ContractRequestSummary> | Query: status?, leadId?, from?, to?, page?, pageSize? | Theo dõi yêu cầu do Sale hiện tại gửi; mặc định chỉ trả PENDING. |
| 18 | Gửi yêu cầu tạo hợp đồng | POST /api/v1/sale/contract-creation-requests | 201 · ML-COM-001 · ContractRequestSummary | Body: leadId, customer{fullName, age, nationalId, address, serviceName} | Gửi hồ sơ đã chốt cho Admin duyệt trước khi lập lịch ký. |
| 19 | Chi tiết yêu cầu tạo hợp đồng | GET /api/v1/sale/contract-creation-requests/{requestId} | 200 · ML-COM-000 · ContractRequest | Path: requestId | Xem trạng thái, dữ liệu đã gửi và phản hồi Admin của yêu cầu thuộc Sale hiện tại. |
| 20 | Bổ sung và gửi lại yêu cầu hợp đồng | POST /api/v1/sale/contract-creation-requests/{requestId}/resubmissions | 200 · ML-COM-000 · ContractRequestSummary | Path: requestId; Body: customer{fullName, age, nationalId, address, serviceName} | Cập nhật đầy đủ dữ liệu và chuyển NEEDS_INFO về PENDING sau khi Admin yêu cầu bổ sung. |
| 21 | Danh sách nhật ký ký | GET /api/v1/sale/signing-records | 200 · ML-COM-000 · Page<SigningRecordSummary> | Query: leadId?, status?, from?, to?, page?, pageSize? | Theo dõi lịch ký và trạng thái xác nhận của hồ sơ Sale. |
| 22 | Lập lịch ký | POST /api/v1/sale/contract-creation-requests/{requestId}/signing-records | 200 · ML-SIGN-001 · SigningRecord | Path: requestId; Body: plannedDate | Ghi ngày ký dự kiến khi yêu cầu hợp đồng đã APPROVED. |
| 23 | Chi tiết nhật ký ký | GET /api/v1/sale/signing-records/{recordId} | 200 · ML-COM-000 · SigningRecord | Path: recordId | Xem lịch ký, ảnh đã tải và trạng thái ký của hồ sơ thuộc Sale hiện tại. |
| 24 | Xác nhận đã ký hợp đồng | POST /api/v1/sale/signing-records/{recordId}/confirm | 200 · ML-SIGN-002 · SigningConfirmationResult | Path: recordId; Body: signedAt, photoIds[] | Xác nhận ký thực tế sau khi có ít nhất một ảnh hợp lệ; tạo Project cho hợp đồng đã ký. |

### 3.5. Dự án, liên kết khách và bàn giao

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 25 | Danh sách dự án của Sale | GET /api/v1/sale/projects | 200 · ML-COM-000 · Page<SaleProjectSummary> | Query: stage?, q?, handoverStatus?, page?, pageSize? | Tìm dự án đã ký/bàn giao thuộc Sale hiện tại và xem giai đoạn xử lý. |
| 26 | Chi tiết dự án của Sale | GET /api/v1/sale/projects/{projectId} | 200 · ML-COM-000 · SaleProjectDetail | Path: projectId | Xem khách, công trình, phân công hiện tại, lịch sắp tới và trạng thái hỗ trợ bàn giao. |
| 27 | Liên kết tài khoản Khách hàng với dự án | POST /api/v1/sale/projects/{projectId}/customer-links | 201 · ML-PROJECT-001 · CustomerProjectLink | Path: projectId; Body: customerAccountId | Liên kết tài khoản Khách hàng đã đăng ký, có số điện thoại xác minh khớp hồ sơ. |
| 28 | Danh sách yêu cầu bàn giao | GET /api/v1/sale/project-requests | 200 · ML-COM-000 · Page<ProjectRequestSummary> | Query: status?, projectId?, from?, to?, page?, pageSize? | Theo dõi yêu cầu đã gửi Admin và kết quả phân công Kỹ thuật. |
| 29 | Gửi yêu cầu bàn giao dự án | POST /api/v1/sale/project-requests | 201 · ML-PROJECT-002 · ProjectRequest | Body: projectId, ownerDetails | Gửi thông tin chủ nhà/công trình tới Admin sau khi hợp đồng đã ký và tài khoản khách đã liên kết. |
| 30 | Chi tiết yêu cầu bàn giao | GET /api/v1/sale/project-requests/{requestId} | 200 · ML-COM-000 · ProjectRequest | Path: requestId | Xem hồ sơ đã gửi, trạng thái SUBMITTED/ASSIGNED và phân công hiện hành nếu có. |

### 3.6. Thông báo Sale

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 31 | Danh sách thông báo Sale | GET /api/v1/sale/notifications | 200 · ML-COM-000 · Page<SaleNotification> | Query: kind?, isRead?, from?, to?, page?, pageSize? | Đọc thông báo phân tích chăm sóc, quyết định hợp đồng và lịch khảo sát ban đầu. |
| 32 | Đánh dấu thông báo đã đọc | POST /api/v1/sale/notifications/{notificationId}/read | 200 · ML-NOTIFY-002 · SaleNotification | Path: notificationId; không có body | Ghi readAt cho thông báo; thao tác đọc không chặn nghiệp vụ khác. |

## 4. Cấu trúc Request và Response

Các object dưới đây nằm trong data của response envelope chung. ID là opaque string. Trường nullable được trả rõ bằng null. Mảng rỗng biểu thị không có kết quả. Query list dùng meta.pagination.

### 4.1. Phiên và tổng quan

~~~text
SaleSession {
  userId: Identifier,
  displayName: String,
  role: "SALE",
  permissions: String[]
}

SaleOverview {
  leadCounts: {
    total: Integer,
    HOT: Integer,
    WARM: Integer,
    COOL: Integer,
    COLD: Integer,
    UNKNOWN: Integer,
    NOT_INTERESTED: Integer
  },
  pendingContractRequests: Integer,
  needsInfoContractRequests: Integer,
  upcomingSigningRecords: Integer,
  openHandoverSupports: Integer,
  unreadNotifications: Integer,
  asOf: DateTime
}
~~~

`leadCounts` phân nhóm theo latestPotential; Lead chưa có insight được tính vào `UNKNOWN`. `pendingContractRequests` đếm yêu cầu `PENDING`; `needsInfoContractRequests` đếm yêu cầu `NEEDS_INFO`. `upcomingSigningRecords` đếm lịch `SCHEDULED` từ `asOf` đến hết bảy ngày lịch tiếp theo theo Asia/Ho_Chi_Minh.

### 4.2. Lead, hội thoại, đánh giá và insight

~~~text
LeadSummary {
  leadId: Identifier,
  phone: String,
  fullName: String,
  age: Integer,
  address: String,
  objective: String,
  initialPotential: String,
  latestPotential: "HOT | WARM | COOL | COLD | UNKNOWN | NOT_INTERESTED" | null,
  lastActivityAt: DateTime | null
}

LeadDetail extends LeadSummary {
  saleId: Identifier,
  createdAt: DateTime,
  updatedAt: DateTime,
  lastConversationAt: DateTime | null,
  latestInsight: CustomerInsightSummary | null
}

CreateLeadRequest {
  phone: String,
  fullName: String,
  age: Integer,
  address: String,
  objective: String,
  initialPotential: String
}

UpdateLeadRequest {
  phone?: String,
  fullName?: String,
  age?: Integer,
  address?: String,
  objective?: String,
  initialPotential?: String
}

ConversationSummary {
  conversationId: Identifier,
  leadId: Identifier,
  saleId: Identifier,
  kind: "CALL | MESSAGE",
  channel: "PHONE | SMS | ZALO | IN_APP_CALL",
  occurredAt: DateTime,
  contentPreview: String | null,
  contentRef: String | null,
  audioRef: String | null,
  analysisStatus: "QUEUED | RUNNING | SUCCEEDED | FAILED",
  createdAt: DateTime
}

ConversationDetail extends ConversationSummary {
  contentText: String | null,
  consentCaptured: Boolean,
  consentedAt: DateTime | null
}

CreateConversationRequest {
  kind: "CALL | MESSAGE",
  channel: "PHONE | SMS | ZALO | IN_APP_CALL",
  occurredAt: DateTime,
  contentText?: String | null,
  audioRef?: String | null,
  consentCaptured?: Boolean,
  consentedAt?: DateTime | null
}

ConversationAccepted {
  conversation: ConversationSummary,
  operationId: Identifier
}

AnalysisOperation {
  operationId: Identifier,
  conversationId: Identifier,
  status: "QUEUED | RUNNING | SUCCEEDED | FAILED",
  createdAt: DateTime,
  completedAt: DateTime | null,
  evaluationId: Identifier | null,
  insightId: Identifier | null,
  failureCode: String | null
}

EvidenceRef {
  contentRef: String,
  excerpt: String | null,
  occurredAt: DateTime | null
}

CareEvaluation {
  evaluationId: Identifier,
  leadId: Identifier,
  conversationId: Identifier,
  saleId: Identifier,
  score: Decimal,
  maxScore: Decimal,
  passed: Boolean,
  evaluatedAt: DateTime,
  criteria: [
    {
      criterionId: String,
      score: Decimal,
      evidenceRefs: EvidenceRef[]
    }
  ]
}

CustomerInsightSummary {
  insightId: Identifier,
  conversationId: Identifier,
  potential: "HOT | WARM | COOL | COLD | UNKNOWN | NOT_INTERESTED",
  sentiment: String,
  analyzedAt: DateTime
}

CustomerInsight extends CustomerInsightSummary {
  leadId: Identifier,
  approachAdvice: Text,
  evidenceRefs: EvidenceRef[]
}
~~~

ConversationCreate yêu cầu contentText hoặc audioRef. Tin nhắn dùng channel SMS hoặc ZALO và bắt buộc có contentText. Cuộc gọi dùng channel PHONE hoặc IN_APP_CALL; cuộc gọi không có audioRef phải có contentText. Khi không gửi trường đồng ý mà không có audioRef, server lưu consentCaptured=false và consentedAt=null. Ghi âm chỉ hợp lệ với channel=IN_APP_CALL, consentCaptured=true và consentedAt không sau occurredAt; audioRef phải do dịch vụ cuộc gọi dùng chung cấp. contentRef do server tạo khi lưu nội dung và chỉ được trả trong response. CareEvaluation chỉ được xuất bản khi có ít nhất một evidenceRef hợp lệ; nếu thiếu bằng chứng nguồn, operation kết thúc FAILED và không tạo đánh giá. Dữ liệu AI là hỗ trợ nghiệp vụ, không phải kết luận chắc chắn về tâm lý khách. Kết quả chỉ được tạo từ nội dung đã lưu.

### 4.3. Media, yêu cầu hợp đồng và nhật ký ký

~~~text
MediaAccess {
  mediaRef: Identifier,
  contentType: String,
  sizeBytes: Integer,
  downloadUrl: String,
  expiresAt: DateTime
}

SigningPhoto {
  photoId: Identifier,
  recordId: Identifier,
  mediaRef: Identifier,
  contentType: "image/jpeg | image/png | image/webp",
  sizeBytes: Integer,
  capturedAt: DateTime,
  uploadedAt: DateTime
}

ContractRequestSummary {
  requestId: Identifier,
  leadId: Identifier,
  customerName: String,
  nationalIdMasked: String,
  serviceName: String,
  status: "PENDING | APPROVED | REJECTED | NEEDS_INFO",
  submittedAt: DateTime,
  updatedAt: DateTime
}

ContractCustomer {
  fullName: String,
  age: Integer,
  nationalId: String,
  address: String,
  serviceName: String
}

CreateContractRequest {
  leadId: Identifier,
  customer: ContractCustomer
}

ContractDecision {
  decision: "APPROVE | REJECT | REQUEST_CHANGES" | null,
  reason: String | null,
  decidedBy: Identifier | null,
  decidedAt: DateTime | null
}

ContractRequest extends ContractRequestSummary {
  customer: ContractCustomer,
  decision: ContractDecision
}

ContractResubmissionRequest {
  customer: ContractCustomer
}

SigningRecordSummary {
  recordId: Identifier,
  requestId: Identifier,
  leadId: Identifier,
  plannedDate: Date,
  signedAt: DateTime | null,
  confirmedAt: DateTime | null,
  status: "SCHEDULED | CONFIRMED"
}

SigningRecord extends SigningRecordSummary {
  saleId: Identifier,
  photos: SigningPhoto[]
}

SigningScheduleRequest {
  plannedDate: Date
}

ConfirmSigningRequest {
  signedAt: DateTime,
  photoIds: Identifier[]
}

SigningConfirmationResult {
  signingRecord: SigningRecord,
  projectId: Identifier
}
~~~

Danh sách yêu cầu chỉ trả nationalIdMasked; chi tiết chỉ trả CCCD đầy đủ cho Sale sở hữu Lead. Yêu cầu NEEDS_INFO được gửi lại bằng toàn bộ ContractCustomer để lưu một snapshot đầy đủ. REJECTED là kết thúc; Sale tạo yêu cầu mới nếu tiếp tục quy trình. Ảnh đã tải được giữ lại khi xác nhận; ít nhất một photoId phải thuộc đúng SigningRecord.

### 4.4. Dự án, bàn giao và thông báo

~~~text
CustomerProjectLink {
  linkId: Identifier,
  projectId: Identifier,
  customerAccountId: Identifier,
  customerDisplayName: String,
  linkedAt: DateTime
}

OwnerDetailsInput {
  fullName: String,
  phone: String,
  address: String,
  age?: Integer | null,
  nationalId?: String | null,
  serviceName?: String | null,
  notes?: String | null
}

OwnerDetails {
  fullName: String,
  phone: String,
  address: String,
  age: Integer | null,
  nationalIdMasked: String | null,
  serviceName: String | null,
  notes: String | null
}

ProjectRequestSummary {
  requestId: Identifier,
  projectId: Identifier,
  ownerName: String,
  address: String,
  status: "SUBMITTED | ASSIGNED",
  submittedAt: DateTime,
  activeTechnician: {
    technicianId: Identifier,
    displayName: String
  } | null
}

ProjectRequest extends ProjectRequestSummary {
  saleId: Identifier,
  ownerDetails: OwnerDetails,
  customerProjectLink: CustomerProjectLink
}

CreateProjectRequest {
  projectId: Identifier,
  ownerDetails: OwnerDetailsInput
}

SaleProjectSummary {
  projectId: Identifier,
  stage: "HANDOVER | INITIAL_SURVEY | CONSTRUCTION_TO_OH | INSTALLATION | COMPLETED",
  ownerName: String,
  address: String,
  activeTechnician: {
    technicianId: Identifier,
    displayName: String
  } | null,
  handoverStatus: "OPEN | COMPLETED | null",
  nextVisitSchedule: {
    scheduleId: Identifier,
    scheduledAt: DateTime,
    purpose: "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
    status: "SCHEDULED | CANCELLED | SUPERSEDED"
  } | null,
  updatedAt: DateTime
}

SaleProjectDetail extends SaleProjectSummary {
  ownerDetails: OwnerDetails,
  customerLinks: CustomerProjectLink[],
  sites: [
    {
      siteId: Identifier,
      address: String,
      latitude: Decimal | null,
      longitude: Decimal | null
    }
  ],
  handoverSupport: {
    supportId: Identifier,
    status: "OPEN | COMPLETED",
    startedAt: DateTime,
    endedAt: DateTime | null
  } | null,
  latestTechnicalContact: {
    contactId: Identifier,
    technicianId: Identifier,
    occurredAt: DateTime,
    connected: Boolean
  } | null,
  projectRequests: ProjectRequestSummary[]
}

SaleNotification {
  notificationId: Identifier,
  kind: "CARE_INSIGHT | CONTRACT_REQUEST_DECISION | INITIAL_SURVEY_SCHEDULED",
  message: String,
  createdAt: DateTime,
  sentAt: DateTime | null,
  readAt: DateTime | null,
  referenceType: "LEAD | CONVERSATION | CONTRACT_REQUEST | PROJECT | VISIT_SCHEDULE" | null,
  referenceId: Identifier | null
}
~~~

ProjectRequest.status dùng cùng giá trị SUBMITTED/ASSIGNED mà API Admin đọc. Khi Kỹ thuật ghi TechnicalContact với connected=true, Engineer API cập nhật HandoverSupport thành COMPLETED; Sale chỉ đọc trạng thái đó trong SaleProjectDetail.

Trong `OwnerDetailsInput`, `fullName`, `phone` và `address` bắt buộc; `age`, `nationalId`, `serviceName` và `notes` có thể bỏ qua hoặc gửi `null`. Response luôn trả đủ trường nullable trong `OwnerDetails`; nationalId chỉ được trả ở dạng che.

## 5. Tham số và quy tắc theo endpoint

| STT | Query hoặc Path | Body / dữ liệu gửi lên | Điều kiện kiểm tra chính |
|---:|---|---|---|
| 1 | Không có | — | Token phải có role SALE. |
| 2 | Không có | — | Snapshot theo Sale hiện tại; asOf do server tạo. |
| 3 | q?, potential?, lastActivityFrom?, lastActivityTo?, page?, pageSize? | — | q tìm theo tên, số điện thoại hoặc địa chỉ; potential là HOT, WARM, COOL, COLD, UNKNOWN hoặc NOT_INTERESTED; ngày lọc có offset. |
| 4 | — | Sáu trường Lead đều bắt buộc; phone chuẩn hóa E.164; age là số nguyên từ 0 đến 120. | phone trùng Lead đang hoạt động của cùng Sale trả 409 ML-RESOURCE-002; không tự gộp Lead. |
| 5 | leadId | — | Chỉ trả Lead của Sale hiện tại. |
| 6 | leadId | Chỉ nhận các trường được khai báo trong UpdateLeadRequest; gửi một hoặc nhiều trường. | Không nhận saleId, latestPotential, CustomerInsight hoặc trạng thái hợp đồng. |
| 7 | leadId; kind?, channel?, from?, to?, page?, pageSize? | — | from/to bao gồm hai biên; list rỗng trả 200. |
| 8 | leadId | kind, channel, occurredAt; contentText hoặc audioRef; consentCaptured/consentedAt theo điều kiện ghi âm. | CALL chỉ nhận PHONE/IN_APP_CALL; MESSAGE chỉ nhận SMS/ZALO. Nội dung chữ bắt buộc nếu không có audioRef; occurredAt không sau thời gian server nhận request; ghi âm chỉ hợp lệ cho IN_APP_CALL có consent. Lưu hội thoại xong mới enqueue AI; contentRef do server tạo. |
| 9 | conversationId | — | Chỉ trả hội thoại thuộc Lead hiện có của Sale. |
| 10 | operationId | — | Operation phải được tạo từ Conversation thuộc Lead của Sale. |
| 11 | leadId; conversationId?, from?, to?, page?, pageSize? | — | Kết quả có thể lặp qua nhiều lần phân tích. |
| 12 | evaluationId | — | evidenceRefs chỉ trỏ nội dung người gọi có quyền xem. |
| 13 | leadId; conversationId?, from?, to?, page?, pageSize? | — | Trả lịch sử insight mới nhất trước; không gộp các lần phân tích. |
| 14 | insightId | — | CustomerInsight phải thuộc Lead của Sale. |
| 15 | mediaRef | — | mediaRef phải được người gọi quyền xem; URL hết hạn sau 5 phút. |
| 16 | recordId | multipart: file; metadata JSON gồm capturedAt | Chỉ JPEG/PNG/WebP, tối đa 10 MiB; capturedAt không sau thời gian server nhận request; record thuộc Sale và chưa CONFIRMED. |
| 17 | status?, leadId?, from?, to?, page?, pageSize? | — | status là PENDING, APPROVED, REJECTED, NEEDS_INFO; mặc định PENDING. |
| 18 | — | leadId và ContractCustomer | Lead thuộc Sale; nationalId gồm 9 hoặc 12 chữ số; age là số nguyên 0–120; mỗi Lead chỉ có một yêu cầu PENDING/APPROVED tại một thời điểm. |
| 19 | requestId | — | Chi tiết có CCCD đầy đủ chỉ khi Sale sở hữu Lead. |
| 20 | requestId | ContractCustomer đầy đủ | Chỉ khi status=NEEDS_INFO; nationalId gồm 9 hoặc 12 chữ số; gửi lại chuyển status về PENDING và lưu snapshot mới. |
| 21 | leadId?, status?, from?, to?, page?, pageSize? | — | status là SCHEDULED hoặc CONFIRMED. |
| 22 | requestId | plannedDate | Yêu cầu hợp đồng phải APPROVED; ngày ký không ở quá khứ; mỗi request tối đa một SigningRecord. |
| 23 | recordId | — | Đọc ảnh đã gắn; không trả byte tệp hoặc URL công khai. |
| 24 | recordId | signedAt và photoIds[] | signedAt không sau thời gian server nhận request; phải có ít nhất một photo hợp lệ thuộc record; confirmedAt do server tạo sau signedAt. |
| 25 | stage?, q?, handoverStatus?, page?, pageSize? | — | q tìm mã dự án, tên chủ nhà hoặc địa chỉ; kết quả thuộc Sale hiện tại. |
| 26 | projectId | — | SaleProjectDetail bao gồm handoverSupport và latestTechnicalContact để Sale theo dõi kết nối. |
| 27 | projectId | customerAccountId | Tài khoản phải role CUSTOMER, hoạt động, xác minh phone và trùng phone của Lead gắn Project; mỗi Project chỉ liên kết một tài khoản Customer. |
| 28 | status?, projectId?, from?, to?, page?, pageSize? | — | status là SUBMITTED hoặc ASSIGNED; mặc định SUBMITTED. |
| 29 | — | projectId và OwnerDetails | Project thuộc Sale, ký đã CONFIRMED, có CustomerProjectLink hợp lệ; fullName, phone E.164, address bắt buộc; nationalId nếu có phải gồm 9 hoặc 12 chữ số; mỗi Project chỉ có một ProjectRequest. |
| 30 | requestId | — | Sale chỉ đọc yêu cầu do mình gửi. |
| 31 | kind?, isRead?, from?, to?, page?, pageSize? | — | kind chỉ nhận ba loại trong SaleNotification; mặc định không lọc isRead. |
| 32 | notificationId | — | Notification thuộc Sale hiện tại; đánh dấu đọc lặp an toàn. |

## 6. Trạng thái và lỗi nghiệp vụ

### 6.1. Trạng thái

| Resource | Trạng thái / quy tắc |
|---|---|
| Lead | Tạo từ sáu trường nguồn; Sale hiện tại là chủ sở hữu. initialPotential là dữ liệu ban đầu do người cung cấp/Sale ghi; latestPotential chỉ đọc từ CustomerInsight. |
| Conversation | Lưu thành công rồi tạo operation phân tích. Cuộc gọi và tin nhắn vẫn là hai loại riêng; lịch sử không bị ghi đè khi thêm hội thoại mới. |
| AnalysisOperation | QUEUED → RUNNING → SUCCEEDED hoặc FAILED. Operation không xóa Conversation; kết quả thành công tạo CareEvaluation và CustomerInsight riêng. |
| ContractCreationRequest | PENDING → APPROVED, REJECTED hoặc NEEDS_INFO. Chỉ NEEDS_INFO được resubmit. APPROVED cho phép lập lịch ký; REJECTED kết thúc yêu cầu. |
| SigningRecord | SCHEDULED → CONFIRMED. Lỗi thiếu ảnh/ảnh không hợp lệ không chuyển trạng thái; Sale có thể tải ảnh hợp lệ rồi gửi lại confirm. |
| Project | Được tạo khi xác nhận ký hợp lệ; một hợp đồng/một Project. Một Project có thể có nhiều Site. |
| ProjectRequest | Tạo ở SUBMITTED; Admin phân công chuyển thành ASSIGNED. Không có trạng thái duyệt riêng. |
| HandoverSupport | Bắt đầu OPEN khi gửi ProjectRequest; Engineer API chuyển COMPLETED khi có TechnicalContact đúng Project và connected=true. Sale không ghi trạng thái này. |
| SaleNotification | readAt=null là chưa đọc; đánh dấu đọc không chặn ký, bàn giao hoặc khảo sát. |

### 6.2. Mã lỗi

Các response lỗi dùng envelope tại responses.md. API Sale tái sử dụng mã trong business_codes.md; không tạo mã mới trong tài liệu này.

| Business code | HTTP | Điều kiện |
|---|---:|---|
| ML-REQ-002 | 422 | Thiếu trường bắt buộc. |
| ML-REQ-003 | 422 | Sai kiểu, enum, độ dài, định dạng phone hoặc thời gian. |
| ML-REQ-004 | 400 | Path/query hoặc phân trang không hợp lệ. |
| ML-REQ-005 | 415 | Media type không được nhận. |
| ML-REQ-006 | 413 | Tệp hoặc body vượt giới hạn endpoint. |
| ML-REQ-007 | 409 | Idempotency-Key đã dùng với payload khác. |
| ML-REQ-008 | 429 | Vượt giới hạn request. |
| ML-REQ-009 | 400 | Thiếu Idempotency-Key trên request ghi. |
| ML-AUTH-001–003 | 401 | Token thiếu, sai, hết hạn hoặc tài khoản bị vô hiệu hóa. |
| ML-AUTH-004 | 403 | Role/permission không phù hợp. |
| ML-AUTH-005 | 403 | Resource ngoài phạm vi Sale. |
| ML-RESOURCE-001 | 404 | Resource không tồn tại hoặc không hiển thị trong phạm vi. |
| ML-RESOURCE-002 | 409 | Lead trùng phone trong phạm vi Sale; Lead đã có yêu cầu hợp đồng đang PENDING/APPROVED; Project đã có liên kết Customer hoặc ProjectRequest. |
| ML-RESOURCE-003 | 409 | Trạng thái resource không cho phép command. |
| ML-RESOURCE-004 | 409 | Xung đột phiên bản khi cập nhật đồng thời. |
| ML-CARE-101 | 422 | Hội thoại không có nội dung/evidence nguồn hợp lệ. |
| ML-CONTRACT-101 | 409 | Yêu cầu hợp đồng không ở trạng thái cho phép resubmit hoặc lập lịch ký. |
| ML-SIGN-101 | 409 | Xác nhận khi chưa ký thực tế hoặc lịch ký không hợp lệ. |
| ML-SIGN-102 | 422 | Không có ảnh minh chứng. |
| ML-SIGN-103 | 422 | Ảnh không đọc được hoặc media metadata không hợp lệ. |
| ML-SIGN-104 | 422 | `signedAt` không hợp lệ hoặc sau thời gian server nhận request; server tạo `confirmedAt` sau `signedAt`. |
| ML-PROJECT-101 | 422 | Thiếu fullName, phone hoặc address trong ownerDetails. |
| ML-PROJECT-102 | 409 | Project chưa ký CONFIRMED hoặc chưa có CustomerProjectLink hợp lệ. |
| ML-CONTACT-101 | 422 | audioRef không thuộc cuộc gọi qua app được phép ghi hoặc thiếu consent. |
| ML-NOTIFY-002 | 200 | Đánh dấu đọc thành công; lặp lại trả cùng notification đã đọc. |
| ML-SYS-001–004 | 500/502/503/504 | Lỗi hệ thống hoặc dịch vụ phụ thuộc; retry theo Retry-After và Idempotency-Key. |

Lỗi giao thức ML-REQ-001, ML-REQ-010–012 và status/retry dùng chung theo core. Mã miền trả HTTP và success semantics đúng business_codes.md.

## 7. Truy vết nghiệp vụ

| BD / UC / AC | API Sale |
|---|---|
| BD A; UC-A01; AC-02.01; SD-01.01–02 | 1–6 |
| BD B.1–B.4; UC-B01–B02, B06–B09; AC-02.02–08; SD-01, SD-02 | 7–14, 31–32 |
| BD B.5; UC-B03–B05; AC-03.01–05; SD-03 | 17–24 |
| BD C.1–C.2; UC-C01–C04; AC-04, AC-06; SD-04, SD-06 | 25–30 |
| BD C.4; UC-C06; AC-05.02–03; SD-05.03–05 | 25–26, 31–32 |
| BD F và các công việc Kỹ thuật D/E | Sale chỉ nhận thông báo cần thiết; mọi API ghi lịch, SiteVisit, GPS, OH, installation và service nằm trong engineer.md. |

SD-06.07–08 mô tả kết thúc hỗ trợ sau khi khách kết nối được với Kỹ thuật. Theo hợp đồng API Kỹ thuật, việc ghi TechnicalContact với `connected=true` tự chuyển HandoverSupport sang `COMPLETED`; Sale theo dõi kết quả qua API 26. Tài liệu Sale không tạo thêm lệnh đóng trạng thái trùng với sự kiện kết nối.

Sale API không tạo đánh giá SiteVisit, lịch kỹ thuật, GPS, báo cáo OH, checklist, tiến độ lắp đặt hoặc lịch bảo trì. Những thao tác đó thuộc API Khách hàng, Admin hoặc Kỹ thuật theo phân quyền.

## 8. Ví dụ Request và Response

Các ví dụ hiển thị HTTP status, businessCode và data quan trọng. Mọi response còn có message, meta, traceId và errors theo envelope chung. Header Authorization và Idempotency-Key được dùng theo mục 2. Ví dụ ID và thông tin cá nhân là dữ liệu giả.

### API 01 — Lấy phiên Sale hiện tại

Request: GET /api/v1/sale/session

Response 200 · ML-COM-000 · data: {"userId":"usr_sale_01","displayName":"Nguyễn An","role":"SALE","permissions":["leads:read","leads:write"]}

### API 02 — Lấy tổng quan công việc Sale

Request: GET /api/v1/sale/overview

Response 200 · ML-COM-000 · data: {"leadCounts":{"total":18,"HOT":2,"WARM":5,"COOL":4,"COLD":3,"UNKNOWN":2,"NOT_INTERESTED":2},"pendingContractRequests":3,"needsInfoContractRequests":1,"upcomingSigningRecords":2,"openHandoverSupports":1,"unreadNotifications":4,"asOf":"2026-12-05T09:00:00+07:00"}

### API 03 — Danh sách Lead được giao

Request: GET /api/v1/sale/leads?potential=HOT&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"leadId":"ld_901","phone":"+84901234567","fullName":"Trần Bình","age":42,"address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","objective":"Lắp thang máy gia đình","initialPotential":"Quan tâm cao","latestPotential":"HOT","lastActivityAt":"2026-12-04T15:10:00+07:00"}]; meta.pagination={page:1,pageSize:20,total:1,totalPages:1}

### API 04 — Tiếp nhận hồ sơ khách hàng

Request: POST /api/v1/sale/leads; body={"phone":"+84901234567","fullName":"Trần Bình","age":42,"address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","objective":"Lắp thang máy gia đình","initialPotential":"Quan tâm cao"}

Response 201 · ML-LEAD-001 · data: {"leadId":"ld_901","phone":"+84901234567","fullName":"Trần Bình","age":42,"address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","objective":"Lắp thang máy gia đình","initialPotential":"Quan tâm cao","latestPotential":null,"saleId":"usr_sale_01"}

### API 05 — Chi tiết Lead

Request: GET /api/v1/sale/leads/ld_901

Response 200 · ML-COM-000 · data: {"leadId":"ld_901","phone":"+84901234567","fullName":"Trần Bình","age":42,"address":"12 Nguyễn Trãi, TP. Hồ Chí Minh","objective":"Lắp thang máy gia đình","initialPotential":"Quan tâm cao","latestPotential":"HOT","saleId":"usr_sale_01","lastConversationAt":"2026-12-04T15:00:00+07:00"}

### API 06 — Cập nhật Lead

Request: PATCH /api/v1/sale/leads/ld_901; body={"address":"15 Nguyễn Trãi, TP. Hồ Chí Minh"}

Response 200 · ML-LEAD-002 · data: {"leadId":"ld_901","address":"15 Nguyễn Trãi, TP. Hồ Chí Minh","updatedAt":"2026-12-05T09:10:00+07:00"}

### API 07 — Danh sách hội thoại của Lead

Request: GET /api/v1/sale/leads/ld_901/conversations?kind=CALL&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"conversationId":"cv_901","leadId":"ld_901","kind":"CALL","channel":"IN_APP_CALL","occurredAt":"2026-12-04T15:00:00+07:00","contentPreview":"Khách muốn khảo sát trong tháng này.","contentRef":"media_content_901","audioRef":"media_audio_901","analysisStatus":"SUCCEEDED"}]

### API 08 — Ghi nhận hội thoại chăm sóc

Request: POST /api/v1/sale/leads/ld_901/conversations; body={"kind":"MESSAGE","channel":"ZALO","occurredAt":"2026-12-05T09:15:00+07:00","contentText":"Khách đề nghị gửi thông tin về kích thước hố thang.","audioRef":null,"consentCaptured":false,"consentedAt":null}

Response 202 · ML-CARE-003 · data: {"conversation":{"conversationId":"cv_902","leadId":"ld_901","kind":"MESSAGE","channel":"ZALO","analysisStatus":"QUEUED"},"operationId":"op_902"}

### API 09 — Chi tiết hội thoại

Request: GET /api/v1/sale/conversations/cv_901

Response 200 · ML-COM-000 · data: {"conversationId":"cv_901","leadId":"ld_901","kind":"CALL","channel":"IN_APP_CALL","occurredAt":"2026-12-04T15:00:00+07:00","contentRef":"media_content_901","audioRef":"media_audio_901","analysisStatus":"SUCCEEDED","contentText":"Khách muốn khảo sát trong tháng này.","consentCaptured":true,"consentedAt":"2026-12-04T14:59:00+07:00"}

### API 10 — Trạng thái xử lý phân tích

Request: GET /api/v1/sale/operations/op_902

Response 200 · ML-COM-000 · data: {"operationId":"op_902","conversationId":"cv_902","status":"RUNNING","createdAt":"2026-12-05T09:15:01+07:00","completedAt":null,"evaluationId":null,"insightId":null,"failureCode":null}

### API 11 — Danh sách đánh giá chăm sóc

Request: GET /api/v1/sale/leads/ld_901/care-evaluations?conversationId=cv_901&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"evaluationId":"ce_301","leadId":"ld_901","conversationId":"cv_901","score":86,"maxScore":100,"passed":true,"evaluatedAt":"2026-12-04T15:10:00+07:00","criteria":[{"criterionId":"C01","score":8,"evidenceRefs":[{"contentRef":"media_content_901","excerpt":"Khách xác nhận cần khảo sát","occurredAt":"2026-12-04T15:00:00+07:00"}]}]}]

### API 12 — Chi tiết đánh giá chăm sóc

Request: GET /api/v1/sale/care-evaluations/ce_301

Response 200 · ML-COM-000 · data: {"evaluationId":"ce_301","leadId":"ld_901","conversationId":"cv_901","score":86,"maxScore":100,"passed":true,"criteria":[{"criterionId":"C01","score":8,"evidenceRefs":[{"contentRef":"media_content_901","excerpt":"Khách xác nhận cần khảo sát","occurredAt":"2026-12-04T15:00:00+07:00"}]}],"evaluatedAt":"2026-12-04T15:10:00+07:00"}

### API 13 — Danh sách phân tích khách hàng

Request: GET /api/v1/sale/leads/ld_901/insights?conversationId=cv_901&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"insightId":"ins_301","conversationId":"cv_901","potential":"HOT","sentiment":"Tích cực","analyzedAt":"2026-12-04T15:10:00+07:00","approachAdvice":"Gửi thông tin khảo sát và xác nhận nhu cầu lắp đặt.","evidenceRefs":[]}]

### API 14 — Chi tiết phân tích khách hàng

Request: GET /api/v1/sale/insights/ins_301

Response 200 · ML-COM-000 · data: {"insightId":"ins_301","leadId":"ld_901","conversationId":"cv_901","potential":"HOT","sentiment":"Tích cực","approachAdvice":"Gửi thông tin khảo sát và xác nhận nhu cầu lắp đặt.","analyzedAt":"2026-12-04T15:10:00+07:00","evidenceRefs":[]}

### API 15 — Lấy quyền tải media

Request: GET /api/v1/media/media_content_901/access

Response 200 · ML-COM-000 · data: {"mediaRef":"media_content_901","contentType":"text/plain","sizeBytes":48,"downloadUrl":"https://media.metalift.example/access/opaque-token","expiresAt":"2026-12-05T09:20:00+07:00"}

### API 16 — Tải ảnh minh chứng ký

Request: POST /api/v1/sale/signing-records/sr_301/photos; multipart file=signing.jpg, metadata={"capturedAt":"2026-12-12T11:00:00+07:00"}

Response 201 · ML-COM-001 · data: {"photoId":"sp_301","recordId":"sr_301","mediaRef":"media_sign_301","contentType":"image/jpeg","sizeBytes":284100,"capturedAt":"2026-12-12T11:00:00+07:00"}

### API 17 — Danh sách yêu cầu tạo hợp đồng

Request: GET /api/v1/sale/contract-creation-requests?status=PENDING&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"requestId":"cr_104","leadId":"ld_901","customerName":"Trần Bình","nationalIdMasked":"********8912","serviceName":"Thang máy gia đình","status":"PENDING","submittedAt":"2026-12-05T09:30:00+07:00"}]

### API 18 — Gửi yêu cầu tạo hợp đồng

Request: POST /api/v1/sale/contract-creation-requests; body={"leadId":"ld_901","customer":{"fullName":"Trần Bình","age":42,"nationalId":"012345678912","address":"15 Nguyễn Trãi, TP. Hồ Chí Minh","serviceName":"Thang máy gia đình"}}

Response 201 · ML-COM-001 · data: {"requestId":"cr_104","leadId":"ld_901","customerName":"Trần Bình","nationalIdMasked":"********8912","serviceName":"Thang máy gia đình","status":"PENDING","submittedAt":"2026-12-05T09:30:00+07:00"}

### API 19 — Chi tiết yêu cầu tạo hợp đồng

Request: GET /api/v1/sale/contract-creation-requests/cr_104

Response 200 · ML-COM-000 · data: {"requestId":"cr_104","leadId":"ld_901","status":"NEEDS_INFO","customer":{"fullName":"Trần Bình","age":42,"nationalId":"012345678912","address":"15 Nguyễn Trãi, TP. Hồ Chí Minh","serviceName":"Thang máy gia đình"},"decision":{"decision":"REQUEST_CHANGES","reason":"Bổ sung địa chỉ số nhà","decidedBy":"usr_admin_01","decidedAt":"2026-12-05T10:00:00+07:00"}}

### API 20 — Bổ sung và gửi lại yêu cầu hợp đồng

Request: POST /api/v1/sale/contract-creation-requests/cr_104/resubmissions; body={"customer":{"fullName":"Trần Bình","age":42,"nationalId":"012345678912","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","serviceName":"Thang máy gia đình"}}

Response 200 · ML-COM-000 · data: {"requestId":"cr_104","leadId":"ld_901","status":"PENDING","updatedAt":"2026-12-05T10:10:00+07:00"}

### API 21 — Danh sách nhật ký ký

Request: GET /api/v1/sale/signing-records?leadId=ld_901&status=SCHEDULED&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"recordId":"sr_301","requestId":"cr_104","leadId":"ld_901","plannedDate":"2026-12-12","signedAt":null,"confirmedAt":null,"status":"SCHEDULED"}]

### API 22 — Lập lịch ký

Request: POST /api/v1/sale/contract-creation-requests/cr_104/signing-records; body={"plannedDate":"2026-12-12"}

Response 200 · ML-SIGN-001 · data: {"recordId":"sr_301","requestId":"cr_104","leadId":"ld_901","plannedDate":"2026-12-12","signedAt":null,"confirmedAt":null,"status":"SCHEDULED","photos":[]}

### API 23 — Chi tiết nhật ký ký

Request: GET /api/v1/sale/signing-records/sr_301

Response 200 · ML-COM-000 · data: {"recordId":"sr_301","requestId":"cr_104","leadId":"ld_901","plannedDate":"2026-12-12","signedAt":null,"confirmedAt":null,"status":"SCHEDULED","photos":[{"photoId":"sp_301","mediaRef":"media_sign_301","contentType":"image/jpeg","capturedAt":"2026-12-12T11:00:00+07:00"}]}

### API 24 — Xác nhận đã ký hợp đồng

Request: POST /api/v1/sale/signing-records/sr_301/confirm; body={"signedAt":"2026-12-12T11:00:00+07:00","photoIds":["sp_301"]}

Response 200 · ML-SIGN-002 · data: {"signingRecord":{"recordId":"sr_301","requestId":"cr_104","leadId":"ld_901","plannedDate":"2026-12-12","signedAt":"2026-12-12T11:00:00+07:00","confirmedAt":"2026-12-12T11:03:00+07:00","status":"CONFIRMED","photos":[{"photoId":"sp_301","mediaRef":"media_sign_301"}]},"projectId":"pj_701"}

### API 25 — Danh sách dự án của Sale

Request: GET /api/v1/sale/projects?stage=HANDOVER&handoverStatus=OPEN&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"projectId":"pj_701","stage":"HANDOVER","ownerName":"Trần Bình","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","activeTechnician":{"technicianId":"usr_tech_01","displayName":"Lê Minh"},"handoverStatus":"OPEN","nextVisitSchedule":{"scheduleId":"sch_701","scheduledAt":"2026-12-20T09:00:00+07:00","purpose":"INITIAL_SURVEY","status":"SCHEDULED"},"updatedAt":"2026-12-12T11:03:00+07:00"}]

### API 26 — Chi tiết dự án của Sale

Request: GET /api/v1/sale/projects/pj_701

Response 200 · ML-COM-000 · data: {"projectId":"pj_701","stage":"INITIAL_SURVEY","ownerDetails":{"fullName":"Trần Bình","phone":"+84901234567","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","nationalIdMasked":"********8912"},"handoverSupport":{"supportId":"hs_701","status":"OPEN","startedAt":"2026-12-12T11:10:00+07:00","endedAt":null},"latestTechnicalContact":null,"sites":[{"siteId":"site_701","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","latitude":10.7541,"longitude":106.6678}]}

### API 27 — Liên kết tài khoản Khách hàng với dự án

Request: POST /api/v1/sale/projects/pj_701/customer-links; body={"customerAccountId":"usr_customer_01"}

Response 201 · ML-PROJECT-001 · data: {"linkId":"lnk_701","projectId":"pj_701","customerAccountId":"usr_customer_01","customerDisplayName":"Trần Bình","linkedAt":"2026-12-12T11:05:00+07:00"}

### API 28 — Danh sách yêu cầu bàn giao

Request: GET /api/v1/sale/project-requests?status=SUBMITTED&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"requestId":"pr_701","projectId":"pj_701","ownerName":"Trần Bình","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","status":"SUBMITTED","submittedAt":"2026-12-12T11:10:00+07:00","activeTechnician":null}]

### API 29 — Gửi yêu cầu bàn giao dự án

Request: POST /api/v1/sale/project-requests; body={"projectId":"pj_701","ownerDetails":{"fullName":"Trần Bình","phone":"+84901234567","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","age":42,"nationalId":"012345678912","serviceName":"Thang máy gia đình","notes":"Ưu tiên liên hệ sau 18:00."}}

Response 201 · ML-PROJECT-002 · data: {"requestId":"pr_701","projectId":"pj_701","ownerName":"Trần Bình","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","status":"SUBMITTED","submittedAt":"2026-12-12T11:10:00+07:00","activeTechnician":null,"saleId":"usr_sale_01","ownerDetails":{"fullName":"Trần Bình","phone":"+84901234567","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","age":42,"nationalIdMasked":"********8912","serviceName":"Thang máy gia đình","notes":"Ưu tiên liên hệ sau 18:00."},"customerProjectLink":{"linkId":"lnk_701","projectId":"pj_701","customerAccountId":"usr_customer_01","customerDisplayName":"Trần Bình","linkedAt":"2026-12-12T11:05:00+07:00"}}

### API 30 — Chi tiết yêu cầu bàn giao

Request: GET /api/v1/sale/project-requests/pr_701

Response 200 · ML-COM-000 · data: {"requestId":"pr_701","projectId":"pj_701","ownerName":"Trần Bình","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","status":"ASSIGNED","submittedAt":"2026-12-12T11:10:00+07:00","activeTechnician":{"technicianId":"usr_tech_01","displayName":"Lê Minh"},"saleId":"usr_sale_01","ownerDetails":{"fullName":"Trần Bình","phone":"+84901234567","address":"15/2 Nguyễn Trãi, TP. Hồ Chí Minh","age":42,"nationalIdMasked":"********8912","serviceName":"Thang máy gia đình","notes":"Ưu tiên liên hệ sau 18:00."},"customerProjectLink":{"linkId":"lnk_701","projectId":"pj_701","customerAccountId":"usr_customer_01","customerDisplayName":"Trần Bình","linkedAt":"2026-12-12T11:05:00+07:00"}}

### API 31 — Danh sách thông báo Sale

Request: GET /api/v1/sale/notifications?kind=INITIAL_SURVEY_SCHEDULED&isRead=false&page=1&pageSize=20

Response 200 · ML-COM-000 · data: [{"notificationId":"nt_701","kind":"INITIAL_SURVEY_SCHEDULED","message":"Đã có lịch khảo sát ban đầu cho dự án pj_701.","createdAt":"2026-12-12T11:20:00+07:00","sentAt":"2026-12-12T11:20:01+07:00","readAt":null,"referenceType":"VISIT_SCHEDULE","referenceId":"sch_701"}]

### API 32 — Đánh dấu thông báo đã đọc

Request: POST /api/v1/sale/notifications/nt_701/read

Response 200 · ML-NOTIFY-002 · data: {"notificationId":"nt_701","kind":"INITIAL_SURVEY_SCHEDULED","message":"Đã có lịch khảo sát ban đầu cho dự án pj_701.","readAt":"2026-12-12T11:25:00+07:00","referenceType":"VISIT_SCHEDULE","referenceId":"sch_701"}

### Lỗi nghiệp vụ mẫu

Lập lịch ký khi Admin chưa duyệt yêu cầu:

~~~json
{
  "success": false,
  "businessCode": "ML-CONTRACT-101",
  "message": "Yêu cầu hợp đồng chưa được duyệt để lập lịch ký.",
  "data": null,
  "meta": {},
  "traceId": "tr_err_001",
  "errors": [{"field":"requestId","code":"ML-CONTRACT-101","message":"Trạng thái hiện tại không cho phép lập lịch ký."}]
}
~~~

Xác nhận ký khi chưa tải ảnh minh chứng:

~~~json
{
  "success": false,
  "businessCode": "ML-SIGN-102",
  "message": "Cần ít nhất một ảnh minh chứng ký.",
  "data": null,
  "meta": {},
  "traceId": "tr_err_002",
  "errors": [{"field":"photoIds","code":"ML-SIGN-102","message":"Tải ít nhất một ảnh hợp lệ thuộc nhật ký ký."}]
}
~~~

## 9. Nguyên tắc triển khai

- Server lấy Sale identity từ token; không tin saleId gửi từ client.
- Ghi Lead, Conversation, contract request, signing photo/confirmation, customer link, ProjectRequest và notification read phải hỗ trợ idempotency và audit.
- Không ghi đè CareEvaluation, CustomerInsight, Conversation hoặc lịch sử SigningRecord; mỗi lần phân tích/chăm sóc/ký được lưu thành resource có định danh riêng.
- Không trả CCCD trong list, overview hoặc Project response; chỉ trả đầy đủ trong chi tiết contract request của Sale sở hữu Lead. ProjectRequest dùng CCCD đã che.
- Chỉ xử lý kết quả AI sau khi nội dung được lưu; Sale không tự chấm điểm, gán potential hoặc xác nhận AI result.
- Không cho Sale phân công Kỹ thuật, lập lịch khảo sát, xác minh GPS, cập nhật công trình, đánh giá SiteVisit, cập nhật checklist/lắp đặt hoặc cấu hình lịch bảo trì.
- Khi customer contact được Kỹ thuật, trạng thái HandoverSupport do Engineer flow tự cập nhật; Sale API chỉ phản ánh trạng thái đó.
- API media dùng reference riêng tư. MediaAccess URL sống 5 phút; khi hết hạn client gọi lại access bằng mediaRef. DownloadUrl không dùng làm ID hay ghi log.
- API này là hợp đồng cho client/server, không khẳng định các dịch vụ ngoài hệ thống đã triển khai hoặc kết nối vận hành.




