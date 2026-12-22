# META LIFT — Danh mục Business Code

**DocID:** ML-CORE-BUSINESS-CODES-01 · **Phiên bản:** 1.0  
**Phạm vi:** API đồng bộ và kết quả nghiệp vụ bất đồng bộ toàn dự án  
**Response:** [`responses.md`](responses.md) · **Request:** [`requests.md`](requests.md)

## 1. Cách dùng mã

- Mã có dạng `ML-<DOMAIN>-<NNN>`, viết hoa và ổn định theo hợp đồng API. Không tái sử dụng mã đã phát hành cho ý nghĩa khác.
- `businessCode` là mã cấp response. Khi response thất bại, từng phần tử `errors[]` có thể mang cùng mã hoặc mã lỗi trường cụ thể trong danh mục.
- Client rẽ nhánh theo `businessCode`, không theo `message`. `message` tiếng Việt là nội dung hiển thị và có thể được biên tập.
- Quyết định nghiệp vụ hợp lệ như từ chối, yêu cầu bổ sung hoặc duyệt ngoại lệ trả `success=true` và mã kết quả domain. Lỗi validation, quyền hoặc trạng thái trả `success=false`.
- `HTTP` là status chuẩn. Nếu một mã có nhiều HTTP status, response vẫn giữ cùng business code khi cùng nguyên nhân và cùng cách xử lý.
- `Retry` chỉ khuyến nghị retry khi cùng mã có ghi “có”; thao tác ghi tuân thủ `Idempotency-Key` theo [`requests.md`](requests.md).

## 2. Mã response chung

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-COM-000` | 200 | Có | Đọc thành công, cập nhật thường, kết quả không cần tạo resource mới. | Đọc `data`; danh sách rỗng vẫn là thành công. |
| `ML-COM-001` | 201 | Có | Resource mới được tạo đồng bộ. | Đọc resource trong `data`; có thể theo `Location`. |
| `ML-COM-002` | 202 | Có | Tác vụ nền đã được nhận, chưa hoàn tất. | Theo dõi `operationId` trong `data`. |

## 3. Request, authentication và resource dùng chung

| Business code | HTTP | Success | Tình huống | Retry / hướng xử lý |
|---|---:|---:|---|---|
| `ML-REQ-001` | 400 | Không | JSON hỏng hoặc body không đúng cấu trúc parse được. | Sửa JSON; không retry nguyên trạng. |
| `ML-REQ-002` | 422 | Không | Thiếu trường bắt buộc hoặc gửi `null` cho trường không nullable. | Bổ sung đúng trường theo schema. |
| `ML-REQ-003` | 422 | Không | Kiểu, độ dài, enum, định dạng hoặc giá trị trường không hợp lệ. | Sửa các `errors[].field` được trả về. |
| `ML-REQ-004` | 400 | Không | Path/query sai cú pháp, filter không hỗ trợ hoặc phân trang ngoài giới hạn. | Sửa tham số theo [`requests.md`](requests.md). |
| `ML-REQ-005` | 415 | Không | `Content-Type` hoặc media type tệp không được endpoint hỗ trợ. | Gửi kiểu nội dung endpoint chấp nhận. |
| `ML-REQ-006` | 413 | Không | Body hoặc tệp lớn hơn giới hạn endpoint. | Giảm payload/tệp; giới hạn được trả trong `errors` nếu biết. |
| `ML-REQ-007` | 409 | Không | Idempotency key đã dùng với payload khác. | Tạo key mới cho ý định mới; không đổi payload khi dùng lại key cũ. |
| `ML-REQ-008` | 429 | Không | Vượt giới hạn request. | Tôn trọng `Retry-After`; retry có backoff. |
| `ML-REQ-009` | 400 | Không | Thiếu `Idempotency-Key` trên thao tác ghi yêu cầu key. | Gửi key duy nhất cho command. |
| `ML-REQ-010` | 405 | Không | HTTP method không được endpoint hỗ trợ. | Dùng method được endpoint công bố; response có thể kèm `Allow`. |
| `ML-REQ-011` | 406 | Không | `Accept` không có media type mà endpoint có thể trả. | Gửi `Accept: application/json`. |
| `ML-REQ-012` | 408 | Không | Server hết thời gian nhận đủ request body. | Gửi lại theo quy tắc idempotency nếu đây là thao tác ghi. |
| `ML-AUTH-001` | 401 | Không | Thiếu access token trên endpoint cần xác thực. | Đăng nhập/cấp token rồi gửi lại. |
| `ML-AUTH-002` | 401 | Không | Token sai, hết hạn hoặc đã bị thu hồi. | Cấp token hợp lệ; không retry token cũ. |
| `ML-AUTH-003` | 401 | Không | Tài khoản bị vô hiệu hóa hoặc không còn phiên hợp lệ. | Liên hệ quản trị tài khoản. |
| `ML-AUTH-004` | 403 | Không | Role/permission không cho phép thao tác. | Đăng nhập bằng tài khoản có quyền; không retry tự động. |
| `ML-AUTH-005` | 403 | Không | Resource nằm ngoài phạm vi dữ liệu được giao. | Chọn resource trong phạm vi; không dò ID ngoài quyền. |
| `ML-AUTH-006` | 401 | Không | Thông tin đăng nhập không hợp lệ hoặc tài khoản không thể đăng nhập. | Kiểm tra thông tin đăng nhập. |
| `ML-RESOURCE-001` | 404 | Không | Endpoint hoặc resource không tồn tại/không hiển thị trong phạm vi caller. | Kiểm tra ID và quyền truy cập. |
| `ML-RESOURCE-002` | 409 | Không | Resource duy nhất đã tồn tại hoặc request bị gửi trùng theo quy tắc nghiệp vụ. | Đọc resource hiện có hoặc dùng command cập nhật được hỗ trợ. |
| `ML-RESOURCE-003` | 409 | Không | Trạng thái hiện tại không cho phép command hoặc bản ghi đã xử lý. | Tải trạng thái mới; không retry cùng command. |
| `ML-RESOURCE-004` | 409 | Không | Xung đột phiên bản khi nhiều client cập nhật đồng thời. | Đọc lại phiên bản mới và tạo request mới. |
| `ML-SYS-001` | 500 | Không | Lỗi nội bộ không phân loại được. | Gửi `traceId` cho vận hành; retry chỉ khi endpoint/idempotency cho phép. |
| `ML-SYS-002` | 503 | Không | Dịch vụ Meta Lift hoặc dịch vụ phụ thuộc tạm không sẵn sàng. | Retry theo `Retry-After`/backoff. |
| `ML-SYS-003` | 502 | Không | Dịch vụ phụ thuộc trả lỗi hoặc phản hồi không hợp lệ. | Retry có giới hạn; gửi trace khi lặp lại. |
| `ML-SYS-004` | 504 | Không | Dịch vụ phụ thuộc hết thời gian phản hồi. | Với ghi, tra trạng thái bằng idempotency key trước khi gửi command mới. |

## 4. Mã nghiệp vụ theo miền

### 4.1. Hồ sơ khách hàng — `LEAD`

Truy vết: BD A; UC-A01; CL-02.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-LEAD-001` | 201 | Có | Hồ sơ khách mới được tiếp nhận. | Dùng `leadId` trả về cho các luồng chăm sóc. |
| `ML-LEAD-002` | 200 | Có | Hồ sơ khách được cập nhật. | Đọc hồ sơ mới từ `data`. |

### 4.2. Chăm sóc, hội thoại và phân tích — `CARE`

Truy vết: BD B.1–B.4; UC-B01–UC-B09; BR-02–BR-03; CL-05–CL-08.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-CARE-001` | 201 | Có | Hội thoại/bằng chứng chăm sóc đã lưu. | Dùng conversation ID trả về. |
| `ML-CARE-002` | 200 | Có | Đánh giá chăm sóc đã tạo; `passed=false` vẫn là kết quả hợp lệ. | Hiển thị điểm và evidence refs. |
| `ML-CARE-003` | 202 | Có | Phân tích tiềm năng/cảm xúc đã được đưa vào xử lý nền. | Theo dõi operation; không giả định kết quả đã có. |
| `ML-CARE-101` | 422 | Không | Không có nội dung/evidence nguồn để chấm điểm hoặc phân tích. | Lưu bằng chứng hợp lệ rồi gửi lại. |
| `ML-CARE-102` | 409 | Không | Phân tích chưa hoàn tất hoặc chưa có kết quả để đọc. | Tải lại trạng thái; retry GET sau. |

### 4.3. Ghi âm và liên hệ kỹ thuật — `CONTACT`

Truy vết: BD C.4–C.5; UC-C04, UC-C07–UC-C09; BR-06–BR-07; CL-13–CL-14.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-CONTACT-001` | 201 | Có | Liên hệ khách–kỹ thuật đã được ghi nhận. | Dùng contact ID trả về. |
| `ML-CONTACT-002` | 201 | Có | Bản ghi âm cuộc gọi trong app đã lưu. | Dùng audio reference trả về; quyền xem/nghe vẫn áp dụng. |
| `ML-CONTACT-101` | 422 | Không | Yêu cầu ghi âm không thuộc cuộc gọi qua app được phép ghi. | Chỉ gửi bản ghi theo kênh được hỗ trợ và có điều kiện đồng ý phù hợp. |

### 4.4. Nhật ký ký và ảnh minh chứng — `SIGN`

Truy vết: BD B.5; UC-B03–UC-B05; BR-04; CL-03–CL-04.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-SIGN-001` | 200 | Có | Ngày ký dự kiến đã được ghi nhận sau khi yêu cầu tạo hợp đồng được duyệt. | Tiếp tục luồng ký theo lịch. |
| `ML-SIGN-002` | 200 | Có | Đã xác nhận ký thực tế với `signedAt` và ảnh hợp lệ. | Có thể chuyển sang bàn giao dự án. |
| `ML-SIGN-101` | 409 | Không | Xác nhận khi chưa ký thực tế. | Chỉ xác nhận sau khi ký. |
| `ML-SIGN-102` | 422 | Không | Thiếu ảnh minh chứng lúc ký. | Tải ít nhất một ảnh rồi xác nhận. |
| `ML-SIGN-103` | 422 | Không | Ảnh không đọc được hoặc không đạt kiểu media/metadata. | Gửi ảnh hợp lệ; nhật ký chưa chuyển sang đã ký. |
| `ML-SIGN-104` | 422 | Không | `confirmedAt` trước `signedAt` hoặc thời điểm ký sai. | Gửi thời gian đúng thứ tự. |

### 4.5. Yêu cầu hợp đồng — `CONTRACT`

Truy vết: BD B.5; UC-B03; AC-03; Q05.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-CONTRACT-001` | 200 | Có | Admin duyệt yêu cầu tạo hợp đồng. | Sale được phép lập lịch ký. |
| `ML-CONTRACT-002` | 200 | Có | Admin từ chối yêu cầu. Đây là kết quả nghiệp vụ đã ghi, không phải lỗi HTTP. | Xem `reason`; trạng thái từ chối kết thúc yêu cầu đó. |
| `ML-CONTRACT-003` | 200 | Có | Admin yêu cầu Sale bổ sung thông tin. | Sale cập nhật và gửi lại yêu cầu. |
| `ML-CONTRACT-101` | 409 | Không | Yêu cầu không còn ở trạng thái chờ quyết định. | Tải lại yêu cầu trước khi xử lý. |
| `ML-CONTRACT-102` | 422 | Không | Thiếu lý do khi từ chối hoặc yêu cầu bổ sung. | Gửi `reason` không rỗng. |

### 4.6. Dự án và liên kết khách — `PROJECT`

Truy vết: BD C.1–C.2; UC-C01–UC-C03; BR-05; CL-09–CL-11.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-PROJECT-001` | 201 | Có | Tài khoản khách đã liên kết với dự án. | Dùng project link trả về để theo dõi. |
| `ML-PROJECT-002` | 201 | Có | Sale đã gửi yêu cầu bàn giao cho Admin. | Theo dõi yêu cầu bằng request ID. |
| `ML-PROJECT-101` | 422 | Không | `ownerDetails` chưa đủ trường bắt buộc để bàn giao. | Bổ sung họ tên, số điện thoại và địa chỉ chủ nhà. |
| `ML-PROJECT-102` | 409 | Không | Dự án chưa đạt điều kiện ký/xác nhận để bàn giao. | Hoàn tất bước ký trước khi gửi bàn giao. |

### 4.7. Phân công kỹ thuật — `ASSIGN`

Truy vết: BD C.2; UC-C03; Q06; BR-05; CL-12.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-ASSIGN-001` | 201 | Có | Kỹ thuật được phân công lần đầu. | Thông báo kỹ thuật nhận dự án. |
| `ML-ASSIGN-002` | 201 | Có | Phân công kỹ thuật được thay đổi; lịch sử cũ vẫn được giữ. | Dùng assignment mới làm phân công hiện hành. |
| `ML-ASSIGN-101` | 404 | Không | Tài khoản kỹ thuật không tồn tại. | Chọn tài khoản có role Kỹ thuật. |
| `ML-ASSIGN-102` | 422 | Không | Tài khoản được chọn không có role Kỹ thuật. | Chọn đúng role. |
| `ML-ASSIGN-103` | 409 | Không | Yêu cầu bàn giao chưa được gửi hoặc không thể phân công. | Dùng yêu cầu đã gửi ở trạng thái hợp lệ. |

### 4.8. Lịch và nhắc lịch — `SCHEDULE`

Truy vết: BD C.3, C.6, D.1–D.3, F; UC-C05, UC-C11, UC-D01, UC-D06, UC-F01; BR-08, BR-11, BR-14; CL-16, CL-27–CL-28.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-SCHEDULE-001` | 201 | Có | Lịch khảo sát, hố pit hoặc kiểm tra mới được tạo. | Dùng schedule ID; chuỗi nhắc tuân quy tắc lịch tương ứng. |
| `ML-SCHEDULE-002` | 200 | Có | Yêu cầu đổi lịch được duyệt và lịch thay thế được tạo. | Lịch cũ superseded; chuỗi nhắc cũ dừng. |
| `ML-SCHEDULE-003` | 200 | Có | Yêu cầu hủy lịch được duyệt. | Lịch và chuỗi nhắc cũ kết thúc. |
| `ML-SCHEDULE-004` | 200 | Có | Yêu cầu đổi/hủy bị Admin từ chối. | Lịch gốc tiếp tục có hiệu lực. |
| `ML-SCHEDULE-101` | 409 | Không | Yêu cầu đổi/hủy không còn chờ quyết định. | Tải lại hàng đợi. |
| `ML-SCHEDULE-102` | 422 | Không | Duyệt đổi lịch nhưng thiếu lịch thay thế. | Gửi `scheduledAt` và `purpose`. |
| `ML-SCHEDULE-103` | 422 | Không | Thời điểm lịch sai định dạng hoặc không hợp lệ. | Gửi ISO 8601 có offset và thời điểm tương lai. |

### 4.9. Buổi khảo sát, GPS và phản hồi — `VISIT`

Truy vết: BD D.2–D.4; UC-D02–UC-D07; Q08–Q09; BR-09–BR-10; CL-17–CL-20.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-VISIT-001` | 201 | Có | SiteVisit được ghi nhận và gắn lịch. | Tiếp tục cập nhật số đo/hiện trạng. |
| `ML-VISIT-002` | 200 | Có | Admin duyệt ngoại lệ vị trí. | Buổi được công nhận theo kết quả trong `data`. |
| `ML-VISIT-003` | 200 | Có | Admin ghi đè kết quả GPS có lý do. | Kết quả và lý do được audit. |
| `ML-VISIT-004` | 200 | Có | Admin từ chối công nhận ngoại lệ vị trí. | SiteVisit không được tính là buổi hợp lệ. |
| `ML-VISIT-005` | 201 | Có | Đánh giá khách hàng cho buổi làm việc đã được lưu. | Rating hợp lệ từ 1 đến 5. |
| `ML-VISIT-101` | 409 | Không | Buổi có ngoại lệ GPS nhưng chưa được Admin duyệt. | Hoàn thành duyệt trước khi công nhận buổi. |
| `ML-VISIT-102` | 409 | Không | GPS thiếu nhưng Kỹ thuật chưa xác nhận. | Yêu cầu Kỹ thuật xác nhận rồi gửi Admin duyệt. |
| `ML-VISIT-103` | 422 | Không | Ghi đè GPS nhưng thiếu lý do. | Gửi lý do không rỗng. |
| `ML-VISIT-104` | 422 | Không | Rating ngoài khoảng 1–5. | Gửi một số nguyên từ 1 đến 5. |

### 4.10. Hiện trạng và báo cáo OH — `CONSTRUCTION`

Truy vết: BD C.6, D.2–D.4; UC-C10, UC-D04, UC-D08; BR-09, BR-11; CL-19, CL-21.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-CONSTRUCTION-001` | 201 | Có | Số đo/hiện trạng công trình đã được ghi. | Kết quả gắn đúng SiteVisit và Site. |
| `ML-CONSTRUCTION-002` | 200 | Có | Báo cáo hoàn thành xây dựng OH đã được ghi. | Có thể chuyển sang luồng lắp đặt. |
| `ML-CONSTRUCTION-101` | 409 | Không | Báo cáo OH chưa hoàn tất nhưng đang yêu cầu chuyển lắp đặt. | Hoàn tất báo cáo OH trước. |

### 4.11. Lắp đặt — `INSTALL`

Truy vết: BD E.1–E.3; UC-E01–UC-E04; BR-12–BR-13; CL-23–CL-26.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-INSTALL-001` | 201 | Có | Tiến độ lắp đặt đã được ghi. | Đọc update mới nhất. |
| `ML-INSTALL-002` | 200 | Có | Chỉ mục checklist được hoàn thành. | Tiếp tục đến khi đủ checklist của mốc. |
| `ML-INSTALL-003` | 200 | Có | Mốc được xác nhận hoàn thành sau khi checklist đủ. | Theo dõi mốc kế tiếp. |
| `ML-INSTALL-004` | 200 | Có | Hoàn tất lắp đặt được chốt vào hệ thống. | Dùng `completedAt` làm thời điểm hoàn thành. |
| `ML-INSTALL-101` | 409 | Không | Mốc chưa có checklist hợp lệ được cấu hình. | Cấu hình checklist trước khi xác nhận mốc. |
| `ML-INSTALL-102` | 409 | Không | Còn mục checklist chưa hoàn thành. | Hoàn thành các mục bắt buộc. |
| `ML-INSTALL-103` | 409 | Không | Còn mốc yêu cầu chưa hoàn tất khi chốt lắp đặt. | Hoàn tất tất cả mốc trước khi chốt. |

### 4.12. Bảo trì/bảo hành — `SERVICE`

Truy vết: BD F; UC-F01; BR-14; CL-27–CL-28.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-SERVICE-001` | 201 | Có | Lịch dịch vụ/chuỗi nhắc đã được thiết lập từ lịch có sẵn. | Theo dõi lịch và người nhận nhắc. |
| `ML-SERVICE-002` | 200 | Có | Nhắc lịch dịch vụ đã được phát tới kỹ thuật. | Mỗi chuỗi tối đa một nhắc nghiệp vụ/ngày. |
| `ML-SERVICE-101` | 409 | Không | Không có ServiceSchedule hợp lệ để tạo nhắc. | Tạo/xác nhận lịch dịch vụ trước. |

### 4.13. Thông báo — `NOTIFY`

Truy vết: BD B.3, C.4, G; UC-B09, UC-C06, UC-G01; CL-29–CL-30.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-NOTIFY-001` | 201 | Có | Notification được tạo/gửi tới một người nhận. | Dùng notification ID và nguồn liên quan. |
| `ML-NOTIFY-002` | 200 | Có | Người nhận đánh dấu notification đã đọc. | Response trả `readAt`; đọc không chặn nghiệp vụ. |

### 4.14. Trợ lý AI — `AI`

Truy vết: BD G; UC-G01–UC-G02; BR-15; CL-32–CL-35.

| Business code | HTTP | Success | Tình huống | Hướng xử lý |
|---|---:|---:|---|---|
| `ML-AI-001` | 201 | Có | Tình hình/finding được lưu từ lượt rà soát. | Admin có thể xem finding. |
| `ML-AI-002` | 201 | Có | Yêu cầu chỉ thị được tạo và chuyển sang chờ Admin. | Admin trả lời bằng một instruction. |
| `ML-AI-003` | 201 | Có | Chỉ thị Admin được lưu và chuyển cho AIReviewService tiếp nhận. | Yêu cầu sang `ANSWERED`; không đồng nghĩa AI đã thực thi. |
| `ML-AI-101` | 404 | Không | Instruction request không tồn tại hoặc không hiển thị cho caller. | Kiểm tra request ID và quyền. |
| `ML-AI-102` | 409 | Không | Request không còn chờ hoặc đã có instruction. | Không gửi chỉ thị lần hai; tải trạng thái mới. |
| `ML-AI-103` | 422 | Không | Nội dung chỉ thị rỗng. | Gửi nội dung không rỗng. |

## 5. Quy tắc thêm mã

- Mã mới dùng domain hiện có nếu cùng nghiệp vụ; chỉ thêm domain mới khi có miền nghiệp vụ độc lập.
- Số `000` chỉ dành cho mã kết quả chung đã nêu. Với domain nghiệp vụ (`LEAD` đến `AI`), dải `001–099` dành cho kết quả hợp lệ và `101–199` dành cho lỗi nghiệp vụ. Các domain kỹ thuật dùng chung (`REQ`, `AUTH`, `RESOURCE`, `SYS`) cấp mã theo danh mục vận hành và các mã này đều mô tả lỗi. Không đổi HTTP status hoặc success semantics của mã đã phát hành.
- Mỗi mã mới phải có mô tả, HTTP status, `success`, điều kiện phát sinh, cách xử lý client và truy vết BD/UC/AC/SD/BR trước khi endpoint sử dụng.
- Không tạo mã cho từng câu chữ message hoặc từng giá trị dữ liệu thông thường; dùng `data.status` cho trạng thái resource.
