## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --: | --- | --- | --- | --- |
| 01 | `ErrorDetail` | Class | Public | Định nghĩa cấu trúc dữ liệu của một lỗi kiểm tra hoặc lỗi nghiệp vụ. |
| 02 | `error_response` | Function | Public | Tạo HTTP JSONResponse theo envelope lỗi thống nhất, kèm HTTP status và trace header. |
| 03 | `success_response` | Function | Public | Tạo dictionary theo envelope phản hồi thành công thống nhất. |

Module định nghĩa một class kế thừa `BaseModel`, hai function đồng bộ và một hằng số cấp module. Không có middleware, exception handler, biến trạng thái theo request hoặc đối tượng HTTP response được khởi tạo sẵn tại thời điểm import. Các phương thức của `ErrorDetail` được kế thừa từ Pydantic; class không định nghĩa phương thức riêng.

## Đặc tả chi tiết từng element

### `ErrorDetail`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `ErrorDetail` |
| 2. Phân loại | Class — public; mô hình dữ liệu Pydantic kế thừa `BaseModel`. |
| 3. Đầu vào | Khi khởi tạo: `field` kiểu `str` hoặc `None`, mặc định `None` — tên trường liên quan đến lỗi; `code: str` — mã lỗi, bắt buộc; `message: str` — thông báo lỗi, bắt buộc. Các trường ngoài schema bị từ chối theo `model_config`. |
| 4. Đầu ra | Instance `ErrorDetail` chứa dữ liệu đã qua validation của Pydantic. Khi gọi `model_dump()`, trả dictionary chứa `field`, `code`, `message`; trường `field` có giá trị `None` vẫn được giữ theo cấu hình tuần tự hóa mặc định. |
| 5. Logic | ① Tiếp nhận dữ liệu thông qua cơ chế khởi tạo kế thừa từ `BaseModel`. ② Áp dụng schema kiểu dữ liệu của ba trường. ③ Sử dụng `None` cho `field` nếu không được cung cấp. ④ Yêu cầu `code` và `message` có mặt và hợp lệ theo schema. ⑤ Áp dụng `ConfigDict(extra="forbid")` để từ chối trường không được khai báo. ⑥ Tạo instance khi validation thành công; nếu dữ liệu không hợp lệ, Pydantic phát sinh `ValidationError`. ⑦ Khi được `error_response()` sử dụng, instance được chuyển thành dictionary thông qua `model_dump()`. Class không có validator tùy chỉnh, không kiểm tra danh mục mã lỗi, không áp đặt chuỗi không rỗng và không tự loại bỏ nội dung nhạy cảm trong các trường hợp lệ. |
| 6. Các thuộc tính | `field`: `str` hoặc `None`, mặc định `None`; `code: str`, bắt buộc; `message: str`, bắt buộc; `model_config = ConfigDict(extra="forbid")` — cấu hình cấp class, không phải trường dữ liệu của lỗi. |
| 7. Các phương thức | Không định nghĩa phương thức riêng. Các phương thức kế thừa được sử dụng trong phạm vi module: `__init__(**data)` — khởi tạo và validation dữ liệu; `model_dump()` — chuyển instance thành dictionary. |
| 8. Nhiệm vụ của hàm | Chuẩn hóa cấu trúc của từng lỗi chi tiết, giới hạn các trường dữ liệu được phép xuất hiện trong mô hình và cung cấp dữ liệu có cấu trúc để đưa vào `meta.fieldErrors` của envelope lỗi. Class không chịu trách nhiệm xác định HTTP status, trace ID hoặc tạo HTTP response. |

### `error_response`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `error_response` |
| 2. Phân loại | Function — public, đồng bộ; HTTP error response factory. |
| 3. Đầu vào | Tất cả tham số là keyword-only: `status_code: int = status.HTTP_500_INTERNAL_SERVER_ERROR` (500); `business_code: str = "INTERNAL_SERVER_ERROR"`; `message: str = INTERNAL_ERROR_MESSAGE`; `trace_id` kiểu `str` hoặc `None`, mặc định `None`; `data: Any = None`; `meta` kiểu `Mapping[str, Any]` hoặc `None`, mặc định `None`; `errors: Sequence[ErrorDetail] = ()`; `headers` kiểu `Mapping[str, str]` hoặc `None`, mặc định `None`. |
| 4. Đầu ra | `JSONResponse` — HTTP response chứa status code được truyền vào, các header đã xử lý và JSON body theo envelope gồm `success`, `businessCode`, `message`, `data`, `meta`, `traceId`. Trường `success` luôn là `False`; trace ID xuất hiện trong cả body và header `X-Trace-Id`. |
| 5. Logic | ① Xác định `resolved_trace_id` bằng biểu thức `trace_id or get_current_trace_id() or create_trace_id()`; ưu tiên giá trị truthy do caller truyền, tiếp theo là giá trị trong ContextVar, cuối cùng là UUID mới. ② Tạo dictionary meta mới bằng `dict(meta or {})`. ③ Nếu `errors` có giá trị truthy, tuần tự hóa từng `ErrorDetail` bằng `model_dump()` và gán danh sách vào `response_meta["fieldErrors"]`, thay thế giá trị cùng khóa nếu đã có. Nếu `errors` rỗng, giữ nguyên meta đã sao chép, kể cả `fieldErrors` có sẵn. ④ Tạo dictionary header mới từ `headers` hoặc mapping rỗng; loại bỏ mọi khóa có `key.lower() == "x-trace-id"`. ⑤ Gán `response_headers["X-Trace-Id"] = resolved_trace_id`. ⑥ Dựng envelope lỗi với sáu trường chuẩn. ⑦ Chuyển envelope thành dữ liệu tương thích JSON bằng `jsonable_encoder()`. ⑧ Tạo và trả `JSONResponse(status_code=status_code, headers=response_headers, content=...)`. Không tự kiểm tra định dạng trace ID, phân loại exception, ghi log, giới hạn status code theo nhóm 4xx/5xx hoặc bắt ngoại lệ phát sinh trong quá trình dựng response. |
| 6. Các thuộc tính | Biến cục bộ `resolved_trace_id: str` — trace ID được chọn theo luồng ưu tiên; `response_meta: dict[str, Any]` — bản sao nông của meta; `response_headers: dict[str, str]` — header mới đã loại trace header cũ và bổ sung trace header chính thức; `detail` và `key`, `value` — biến lặp trong các comprehension. Không có cache hoặc trạng thái riêng được lưu giữa các lần gọi. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Tập trung việc dựng phản hồi lỗi HTTP theo một cấu trúc thống nhất; duy trì tính nhất quán của trace ID giữa body và header tại thời điểm tạo response; hỗ trợ lỗi chi tiết theo trường, metadata nghiệp vụ và HTTP header do caller cung cấp. Caller chịu trách nhiệm lựa chọn nội dung lỗi được phép trả về client. |

### `success_response`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `success_response` |
| 2. Phân loại | Function — public, đồng bộ; success envelope factory. |
| 3. Đầu vào | Tất cả tham số là keyword-only: `business_code: str` — mã nghiệp vụ, bắt buộc; `message: str` — thông báo, bắt buộc; `trace_id: str` — trace ID, bắt buộc; `data: Any = None` — dữ liệu nghiệp vụ; `meta` kiểu `Mapping[str, Any]` hoặc `None`, mặc định `None` — metadata bổ sung. |
| 4. Đầu ra | `dict[str, Any]` — dictionary gồm sáu trường `success`, `businessCode`, `message`, `data`, `meta`, `traceId`; `success` luôn là `True`. Không trả đối tượng `JSONResponse`. |
| 5. Logic | ① Gán `success=True`. ② Gán `businessCode` từ `business_code`. ③ Gán `message` từ tham số cùng tên. ④ Gán `data` trực tiếp từ dữ liệu đầu vào, mặc định `None`. ⑤ Tạo dictionary meta mới bằng `dict(meta or {})`; không sao chép sâu các giá trị lồng nhau. ⑥ Gán `traceId` trực tiếp từ `trace_id`. ⑦ Trả dictionary hoàn chỉnh. Hàm không đọc ContextVar, không tạo hoặc chuẩn hóa trace ID, không gọi `jsonable_encoder()`, không thiết lập HTTP status hoặc header và không tạo HTTP response trực tiếp. |
| 6. Các thuộc tính | Không có trạng thái riêng; dictionary envelope và dictionary meta được tạo trực tiếp trong biểu thức `return`. Dữ liệu `data` được giữ nguyên tham chiếu; meta được sao chép ở cấp mapping ngoài cùng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp cấu trúc phản hồi thành công dùng chung cho các endpoint và lớp nghiệp vụ; tách việc dựng payload khỏi việc tuần tự hóa và tạo HTTP response của framework hoặc caller. |

## Hằng số cấp module

| Tên element | Phân loại | Kiểu dữ liệu | Giá trị | Nhiệm vụ |
| --- | --- | --- | --- | --- |
| `INTERNAL_ERROR_MESSAGE` | Constant — public | `str` | `"Đã xảy ra lỗi nội bộ hệ thống."` | Cung cấp giá trị mặc định cho tham số `message` của `error_response()`. Không tự thay thế thông báo do caller truyền vào. |

## Hợp đồng cấu trúc dữ liệu phản hồi

| Trường | Kiểu dữ liệu theo giao diện | `success_response()` | `error_response()` | Ý nghĩa |
| --- | --- | --- | --- | --- |
| `success` | `bool` | `True` | `False` | Trạng thái thành công hoặc thất bại của nghiệp vụ theo loại envelope. |
| `businessCode` | `str` | Bắt buộc truyền | Mặc định `INTERNAL_SERVER_ERROR` | Mã nghiệp vụ hoặc mã lỗi cấp envelope, độc lập với HTTP status. |
| `message` | `str` | Bắt buộc truyền | Mặc định `INTERNAL_ERROR_MESSAGE` | Thông báo của phản hồi. |
| `data` | `Any` | Mặc định `None` | Mặc định `None`, tuần tự hóa thành JSON `null` | Dữ liệu nghiệp vụ hoặc dữ liệu kèm theo lỗi. |
| `meta` | `dict[str, Any]` trước khi tuần tự hóa | Bản sao nông của meta đầu vào; mặc định `{}` | Bản sao nông của meta đầu vào; mặc định `{}`; bổ sung hoặc thay thế `fieldErrors` nếu `errors` không rỗng | Metadata bổ sung của phản hồi. |
| `traceId` | `str` | Giá trị caller truyền trực tiếp | Giá trị caller truyền, ContextVar hoặc UUID mới theo thứ tự ưu tiên truthy | Mã theo dõi request hoặc phản hồi. |

Các kiểu dữ liệu trên là hợp đồng theo annotation và cấu trúc được dựng bởi các hàm. Hai function không thực hiện validation tham số bằng Pydantic; `error_response()` thực hiện chuyển đổi dữ liệu bằng `jsonable_encoder()` trước khi tạo HTTP response.

### Cấu trúc `meta.fieldErrors`

| Trường | Kiểu dữ liệu | Bắt buộc khi tạo `ErrorDetail` | Nhiệm vụ |
| --- | --- | --- | --- |
| `field` | `str` hoặc `None` | Không; mặc định `None` | Xác định trường dữ liệu liên quan đến lỗi. |
| `code` | `str` | Có | Xác định mã của lỗi chi tiết. |
| `message` | `str` | Có | Mô tả lỗi chi tiết. |

`fieldErrors` được `error_response()` tạo thành danh sách dictionary theo thứ tự các phần tử trong `errors`. Nếu `errors` rỗng, hàm không tự bổ sung khóa `fieldErrors`; khóa này vẫn có thể tồn tại nếu đã được caller cung cấp trong `meta`. Không có cơ chế tự kiểm tra schema của `fieldErrors` được truyền trực tiếp qua `meta`.

### Hợp đồng HTTP và trace ID

| Thành phần | `success_response()` | `error_response()` |
| --- | --- | --- |
| HTTP status | Không thiết lập; do caller hoặc framework quyết định. | Sử dụng `status_code`; mặc định 500. |
| HTTP response | Không tạo; trả dictionary. | Tạo `JSONResponse`. |
| HTTP headers | Không xử lý. | Sao chép các header caller cung cấp, loại khóa trace ID không phân biệt hoa thường, sau đó gán `X-Trace-Id`. |
| JSON serialization | Không thực hiện tại hàm. | Sử dụng `jsonable_encoder()` rồi truyền content vào `JSONResponse`. |
| Nguồn trace ID | Caller cung cấp bắt buộc. | Caller cung cấp nếu truthy → ContextVar nếu truthy → `create_trace_id()`. |
| Validation trace ID | Không thực hiện. | Không thực hiện; chỉ lựa chọn theo truthiness. |
| Thay đổi trace context | Không thực hiện. | Không ghi trace ID mới vào ContextVar hoặc `request.state`. |

## Đối tượng phụ thuộc và hợp đồng sử dụng

Các đối tượng dưới đây được import từ thư viện hoặc module trace; không phải class hoặc function được định nghĩa trong `responses.py`. Phạm vi mô tả giới hạn ở thuộc tính và phương thức Response Core sử dụng.

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `BaseModel` | Class — Pydantic | Cơ chế khởi tạo và validation; `model_dump()` được kế thừa bởi `ErrorDetail` | Cung cấp nền tảng khai báo schema và tuần tự hóa mô hình lỗi. |
| `ConfigDict` | Đối tượng cấu hình — Pydantic | `ConfigDict(extra="forbid")` | Từ chối trường ngoài schema `ErrorDetail` trong quá trình validation. |
| `JSONResponse` | Class — Starlette | Constructor nhận `status_code`, `headers`, `content` | Tạo HTTP response có nội dung JSON. |
| `jsonable_encoder` | Function — FastAPI | `jsonable_encoder(content)` | Chuyển envelope lỗi thành cấu trúc dữ liệu tương thích JSON trước khi dựng response. |
| `status` | Module — FastAPI | `HTTP_500_INTERNAL_SERVER_ERROR` | Cung cấp HTTP status 500 mặc định cho phản hồi lỗi. |
| `Mapping` | Abstract base class/generic — `collections.abc` | `Mapping[str, Any]`, `Mapping[str, str]`; chuyển đổi bằng `dict()`; `items()` đối với header | Khai báo giao diện mapping cho meta và header đầu vào. |
| `Sequence` | Abstract base class/generic — `collections.abc` | `Sequence[ErrorDetail]`; kiểm tra truthiness và duyệt phần tử | Khai báo tập hợp lỗi chi tiết có thứ tự. |
| `Any` | Kiểu annotation — `typing` | `Any`, `dict[str, Any]`, `Mapping[str, Any]` | Cho phép khai báo dữ liệu nghiệp vụ và giá trị meta đa dạng. |
| `get_current_trace_id` | Function — `app.core.trace` | `get_current_trace_id()` → `str` hoặc `None` | Đọc trace ID từ ContextVar hiện tại khi caller không cung cấp trace ID truthy. |
| `create_trace_id` | Function — `app.core.trace` | `create_trace_id()` → `str` | Tạo UUID phiên bản 4 dạng chuỗi canonical khi không có trace ID truthy từ hai nguồn ưu tiên. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Khởi tạo mô hình lỗi | `ErrorDetail(field=..., code=..., message=...)` → validation của `BaseModel` theo schema và `extra="forbid"` → instance hợp lệ hoặc `ValidationError`. |
| Dựng envelope thành công | `success_response(...)` → sao chép meta → dựng dictionary sáu trường → trả dictionary cho caller. |
| Dựng envelope lỗi | `error_response(...)` → xác định trace ID → sao chép meta → tuần tự hóa lỗi chi tiết nếu có → chuẩn hóa header → dựng envelope → `jsonable_encoder(...)` → `JSONResponse(...)`. |
| Lựa chọn trace ID lỗi | `trace_id` truthy → sử dụng trực tiếp; nếu không → `get_current_trace_id()`; nếu kết quả không truthy → `create_trace_id()`. |
| Xử lý lỗi theo trường | `errors: Sequence[ErrorDetail]` → `detail.model_dump()` cho từng phần tử → danh sách dictionary → gán `response_meta["fieldErrors"]`. |
| Chuẩn hóa header lỗi | `headers` hoặc mapping rỗng → duyệt `items()` → bỏ khóa trace ID không phân biệt hoa thường → gán `X-Trace-Id` từ `resolved_trace_id`. |
| Tích hợp exception handler | Handler trong `middleware.py` xác định HTTP status, business code, message và trace ID; handler validation tạo `ErrorDetail` → gọi `error_response(...)` → trả `JSONResponse`. |
| Tích hợp endpoint thành công | Endpoint hoặc lớp nghiệp vụ cung cấp business code, message, trace ID, data và meta → gọi `success_response(...)` → trả dictionary; khi endpoint trả dictionary theo cơ chế mặc định của FastAPI, framework xử lý response HTTP. |
| Tích hợp trace middleware | `TraceIdMiddleware.dispatch()` thiết lập trace ID trong request state và ContextVar → xử lý downstream → gắn header `X-Trace-Id` cho response trả về từ downstream → reset ContextVar trong `finally`. Đối với lỗi chưa xử lý truyền ra ngoài middleware, exception handler cấp ứng dụng sử dụng `error_response()` để tạo trace header trực tiếp. |

## Nguồn đặc tả

| Thành phần | Mã nguồn tham chiếu |
| --- | --- |
| Phiên bản | Study2Work — commit `22921db1d0e0a3e8cd4f40212c13c0fcef8434ba` |
| Module chính | [`app/core/responses.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/responses.py) |
| Trace context | [`app/core/trace.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/trace.py) |
| Exception handler và middleware | [`app/core/middleware.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/middleware.py) |
| Composition root | [`app/main.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/main.py) |
