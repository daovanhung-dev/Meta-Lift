# META LIFT — Chuẩn Request toàn dự án

**DocID:** ML-CORE-REQUEST-01 · **Phiên bản:** 1.0
**Phạm vi:** Tất cả API HTTP của Meta Lift
**Response:** [`responses.md`](responses.md) · **Business code:** [`business_codes.md`](business_codes.md)

## 1. Quy ước chung

| Thuộc tính                      | Quy tắc                                                                                                       |
| --------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Giao thức                        | HTTPS; base path `/api/v1`; JSON UTF-8 cho request body thông thường.                                     |
| Tên trường                     | `camelCase`; tên path/query thống nhất với tên trường JSON tương ứng.                              |
| Định danh                       | Chuỗi opaque do server cấp; client coi là giá trị không thể phân tích.                                |
| Ngày                             | `YYYY-MM-DD`.                                                                                                |
| Thời điểm                      | ISO 8601 có offset, ví dụ `2026-12-05T09:30:00+07:00`; server chuẩn hóa lưu UTC.                       |
| Múi giờ nghiệp vụ mặc định | `Asia/Ho_Chi_Minh` khi client hiển thị hoặc tạo lịch mà API cho phép dùng ngày giờ địa phương. |
| Giá trị enum                    | Gửi đúng chuỗi enum được endpoint công bố; phân biệt chữ hoa/thường.                             |
| Số thập phân                   | JSON number, không gửi chuỗi định dạng theo dấu phẩy thập phân.                                      |

## 2. HTTP method và body

| Method     | Ý nghĩa                                                                                 | Quy tắc body                                                                           |
| ---------- | ----------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `GET`    | Đọc resource hoặc danh sách; không thay đổi trạng thái.                          | Không gửi body. Bộ lọc và phân trang đặt trong query.                           |
| `POST`   | Tạo resource hoặc thực hiện command nghiệp vụ như duyệt, phân công, xác nhận. | Gửi object JSON; endpoint công bố schema cụ thể.                                   |
| `PUT`    | Thay toàn bộ biểu diễn resource khi endpoint định nghĩa thao tác thay thế.       | Gửi đầy đủ các trường thay thế bắt buộc.                                     |
| `PATCH`  | Cập nhật một phần resource.                                                           | Trường bị bỏ qua giữ nguyên; trường nullable gửi `null` để xóa giá trị. |
| `DELETE` | Xóa resource chỉ khi endpoint công bố rõ thao tác này.                             | Không gửi body theo chuẩn chung. Xóa mềm/vĩnh viễn do endpoint quy định.       |

API nghiệp vụ ưu tiên command `POST` cho quyết định có điều kiện trạng thái; client không dùng `PUT`/`PATCH` để tự thay đổi trạng thái nếu endpoint không định nghĩa.

## 3. Header

| Header              |                                                                      Bắt buộc | Quy tắc                                                                                                                                                                   |
| ------------------- | ------------------------------------------------------------------------------: | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Authorization`   |                                                          Với endpoint bảo vệ | `Bearer <accessToken>`. Endpoint đăng nhập/cấp token công khai được miễn theo hợp đồng endpoint.                                                             |
| `Accept`          |                                                                             Có | `application/json`.                                                                                                                                                      |
| `Content-Type`    |                                                                    Khi có body | `application/json; charset=utf-8`; tải file dùng `multipart/form-data` với boundary do HTTP client tạo.                                                            |
| `X-Trace-Id`      |                                                                          Không | Client có thể truyền mã tương quan. Nếu bỏ trống, server tạo mã mới; response luôn trả `traceId` và header `X-Trace-Id`.                                |
| `Idempotency-Key` | Có với `POST`, `PUT` hoặc `PATCH` tạo resource hay đổi trạng thái | Chuỗi duy nhất cho một ý định ghi. Cùng key và cùng payload trong 24 giờ nhận lại kết quả đã lưu; cùng key nhưng payload khác trả `409 ML-REQ-007`. |

API đăng nhập `POST /api/v1/auth/login` cấp access token mới mỗi lần xác thực thành công và không yêu cầu `Idempotency-Key`.

Không gửi `Content-Type` khi request không có body. Không đưa token, CCCD, mật khẩu hoặc nội dung nhạy cảm vào `X-Trace-Id`, query string hay `Idempotency-Key`.
Endpoint JSON yêu cầu `Accept: application/json`; gửi media type không được hỗ trợ trả `406 ML-REQ-011`. Gọi route với method không được công bố trả `405 ML-REQ-010`; server có thể nêu các method hợp lệ trong header `Allow`.

## 4. Path và query

### 4.1. Path parameter

- Mỗi `{id}` trong endpoint là một path parameter bắt buộc và được URL-encode theo chuẩn URI.
- Path parameter phải là định danh opaque hợp lệ. Sai cú pháp trả `400 ML-REQ-004`; định danh không tồn tại trong phạm vi người gọi nhìn thấy trả `404 ML-RESOURCE-001`.
- Không truyền định danh hoặc dữ liệu cá nhân trong query nếu có thể dùng path hoặc body.

### 4.2. Query parameter

| Tham số phổ biến             | Kiểu    | Mặc định/giới hạn                                                                                                                          |
| ------------------------------- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `page`                        | integer  | Mặc định `1`; tối thiểu `1`.                                                                                                           |
| `pageSize`                    | integer  | Mặc định `20`; tối thiểu `1`, tối đa `100`.                                                                                        |
| `q`                           | string   | Từ khóa; trim khoảng trắng đầu/cuối; chuỗi rỗng được xem như không truyền.                                                       |
| `from`, `to`                | DateTime | ISO 8601 có offset; bao gồm cả hai biên; `from` không được sau `to`.                                                                |
| `sort`                        | string   | `field:asc` hoặc `field:desc`; chỉ nhận field cho phép của endpoint. Mặc định `createdAt:desc` nếu có trường thời gian tạo. |
| `status`, `kind`, `stage` | enum     | Chỉ nhận các giá trị endpoint công bố.                                                                                                   |

Query lặp để lọc nhiều giá trị dùng cùng một key nhiều lần, ví dụ `?status=PENDING&status=NEEDS_INFO`. Endpoint có thể giới hạn filter theo một giá trị; khi đó gửi lặp trả `400 ML-REQ-004`. Không truyền page/pageSize âm, thập phân hoặc rỗng.

## 5. JSON body và trường

| Trường hợp                 | Quy tắc                                                                                                                                   |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Trường bắt buộc           | Phải có và không được `null`, trừ khi schema ghi rõ nullable. Thiếu trường trả `422 ML-REQ-002`.                          |
| Trường tùy chọn           | Có thể bỏ qua. Với `POST`, server áp dụng mặc định nghiệp vụ được công bố; không tự suy ra giá trị từ chuỗi rỗng. |
| Nullable                      | Schema ghi `T                                                                                                                              |
| Trường không được phép | Không gửi field ngoài schema. Field lạ trả `422 ML-REQ-003`, trừ khi endpoint cho phép metadata mở rộng.                        |
| Chuỗi                        | UTF-8; trim đầu/cuối với trường định danh/tìm kiếm; giữ nguyên nội dung ghi chú nếu endpoint công bố.                     |
| Số nguyên                   | JSON integer, không gửi dạng chuỗi.                                                                                                    |
| Boolean                       | JSON `true`/`false`, không gửi `0`, `1`, `"true"` hoặc `"false"`.                                                           |
| Mảng                         | Gửi `[]` nếu muốn chỉ rõ danh sách rỗng; bỏ trường nếu schema cho phép bỏ qua.                                              |
| Ngày giờ                    | Có offset bắt buộc với DateTime; giá trị lịch trong quá khứ bị từ chối nếu quy tắc endpoint yêu cầu ngày tương lai.     |

Với `PATCH`, bỏ trường nghĩa là giữ nguyên; gửi `null` chỉ xóa giá trị nếu trường được định nghĩa nullable. Với `PUT`, body là biểu diễn đầy đủ; trường bắt buộc bị bỏ sẽ trả validation error.

## 6. Tệp và media

- Tải tệp dùng `multipart/form-data`; tên part file là `file`. Metadata nghiệp vụ gửi ở part `metadata` dạng JSON khi endpoint yêu cầu.
- Client để HTTP library tự tạo multipart boundary; không tự ghi header boundary bằng tay.
- Mỗi endpoint công bố loại media được nhận và giới hạn kích thước. Tệp vượt giới hạn trả `413 ML-REQ-006`; loại tệp không được nhận trả `415 ML-REQ-005` hoặc mã lỗi domain tương ứng.
- API trả media reference opaque (`mediaRef`, `audioRef`, `contentRef`); reference không mặc định là URL công khai. Khi được phép truy cập, API trả envelope JSON gồm `mediaRef`, `contentType`, `sizeBytes`, `downloadUrl` có thời hạn ngắn và `expiresAt`; client dùng URL này để tải byte qua kênh media riêng. Không đưa byte tệp vào JSON API response.
- Nếu URL media hết hạn, client xin quyền truy cập mới bằng media reference. Không dùng URL media như định danh bản ghi, không ghi URL vào log và không gửi URL cho người không có quyền xem nội dung.
- Không gửi binary base64 trong JSON trừ khi endpoint định nghĩa rõ.

## 7. Xử lý retry

- Client được retry `GET` khi lỗi mạng/tạm thời.
- Với thao tác ghi, retry cùng `Idempotency-Key` và cùng payload để tránh tạo lặp. Server lưu kết quả command trong 24 giờ.
- Không retry mù các lỗi `409`/`422`; đọc response để xử lý trạng thái hiện tại hoặc sửa dữ liệu.
- Khi nhận `408`, `429`, `503` hoặc `504`, tôn trọng `Retry-After` nếu có; nếu không, dùng exponential backoff có jitter. Với thao tác ghi, giữ nguyên idempotency key và payload khi gửi lại.

## 8. Ví dụ request

### 8.1. Đọc danh sách có phân trang

```http
GET /api/v1/admin/contract-creation-requests?status=PENDING&page=1&pageSize=20 HTTP/1.1
Host: api.metalift.example
Authorization: Bearer <accessToken>
Accept: application/json
X-Trace-Id: client-trace-001
```

### 8.2. Gửi command JSON

```http
POST /api/v1/admin/contract-creation-requests/cr_104/decision HTTP/1.1
Host: api.metalift.example
Authorization: Bearer <accessToken>
Accept: application/json
Content-Type: application/json; charset=utf-8
X-Trace-Id: client-trace-002
Idempotency-Key: 6c18ee2f-93ba-431d-8a14-32b06915456b

{"decision":"APPROVE","reason":null}
```

### 8.3. Tải ảnh minh chứng

```http
POST /api/v1/signing-records/sr_301/photos HTTP/1.1
Host: api.metalift.example
Authorization: Bearer <accessToken>
Accept: application/json
Idempotency-Key: 57f00e33-a809-4b0f-8884-72e874a3ba61
Content-Type: multipart/form-data; boundary=<generated-by-client>

--<generated-by-client>
Content-Disposition: form-data; name="file"; filename="signing.jpg"
Content-Type: image/jpeg

<binary file content>
--<generated-by-client>
Content-Disposition: form-data; name="metadata"
Content-Type: application/json

{"capturedAt":"2026-12-05T09:30:00+07:00"}
--<generated-by-client>--
```

## 9. Lỗi Request

Request errors trả theo envelope tại [`responses.md`](responses.md). Mã format/header/query nằm trong nhóm `ML-REQ-*`; lỗi xác thực và phạm vi trong `ML-AUTH-*`; lỗi trạng thái resource trong `ML-RESOURCE-*`; lỗi nghiệp vụ dùng code domain. Chi tiết mã và HTTP status được liệt kê tại [`business_codes.md`](business_codes.md).
