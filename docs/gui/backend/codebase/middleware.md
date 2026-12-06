## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --: | --- | --- | --- | --- |
| 01 | `_is_design_contract_request` | Function | Internal | Xác định request thuộc nhóm endpoint áp dụng design contract. |
| 02 | `_validation_field` | Function | Internal | Chuẩn hóa vị trí lỗi validation thành tên trường. |
| 03 | `http_exception_handler` | Function (async) | Public | Chuyển HTTPException thành error envelope chuẩn. |
| 04 | `request_validation_exception_handler` | Function (async) | Public | Chuẩn hóa lỗi kiểm tra dữ liệu đầu vào thành HTTP 422. |
| 05 | `unhandled_exception_handler` | Function (async) | Public | Ghi log lỗi chưa xử lý và tạo phản hồi HTTP 500. |
| 06 | `TraceIdMiddleware` | Class | Public | Quản lý trace ID của request và response. |
| 07 | `TraceIdMiddleware.dispatch` | Function (async method) | Public | Thực thi luồng xử lý trace ID cho từng request. |

Module định nghĩa năm function cấp module, một class kế thừa `BaseHTTPMiddleware` và một phương thức được khai báo trực tiếp trong class. Hai đối tượng cấp module được khởi tạo tại thời điểm import là `logger` và `DESIGN_CONTRACT_PATHS`. Các class còn lại được import từ FastAPI, Starlette và module phản hồi nội bộ.

## Đặc tả chi tiết từng element

### `_is_design_contract_request`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_is_design_contract_request` |
| 2. Phân loại | Function — internal, đồng bộ; predicate function. |
| 3. Đầu vào | `request: Request` — request HTTP hiện tại; sử dụng `request.url.path` và `request.scope` để truy xuất thông tin routing. |
| 4. Đầu ra | `bool` — `True` nếu đường dẫn thực tế hoặc mẫu đường dẫn của route thuộc `DESIGN_CONTRACT_PATHS`; ngược lại trả `False`. |
| 5. Logic | ① Đọc route từ `request.scope.get("route")`. ② Sử dụng `getattr(route, "path", None)` để lấy route template; nếu không có route hoặc thuộc tính `path`, nhận `None`. ③ Kiểm tra `request.url.path in DESIGN_CONTRACT_PATHS`. ④ Nếu điều kiện thứ nhất không đúng, kiểm tra `route_path in DESIGN_CONTRACT_PATHS`. ⑤ Trả kết quả phép OR. So sánh membership chính xác, không sử dụng regex, so khớp tiền tố hoặc tự thay thế path parameter. Không phân biệt HTTP method và không xét query string. Đường dẫn có tham số được nhận diện bằng template khi thông tin route tương ứng đã có trong scope, trừ trường hợp đường dẫn thực tế tự khớp một phần tử của tập hợp. |
| 6. Các thuộc tính | Biến cục bộ `route_path` — thông thường là `str` hoặc `None`; sử dụng đối tượng cấp module `DESIGN_CONTRACT_PATHS: set[str]`. Không lưu kết quả phân loại vào request. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp cơ chế phân loại endpoint thống nhất cho validation handler và unhandled exception handler, phục vụ lựa chọn business code theo design contract. Không thực hiện routing, xác thực hoặc phân quyền. |

### `_validation_field`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_validation_field` |
| 2. Phân loại | Function — internal, đồng bộ; normalization helper. |
| 3. Đầu vào | `location: Sequence[Any]` — chuỗi các thành phần vị trí lỗi, thường lấy từ khóa `loc` của lỗi Pydantic/FastAPI; có thể chứa tên trường và chỉ số phần tử. |
| 4. Đầu ra | `str` hoặc `None` — tên trường được nối bằng dấu chấm; `None` nếu chuỗi kết quả rỗng. |
| 5. Logic | ① Khởi tạo `ignored_locations = {"body", "query", "path", "header", "cookie"}`. ② Duyệt từng phần tử trong `location`, chuyển sang `str` và loại bỏ phần tử có biểu diễn chuỗi thuộc tập hợp trên. ③ Lưu các thành phần còn lại vào `parts` theo thứ tự ban đầu. ④ Nối các phần tử bằng `".".join(parts)`. ⑤ Trả chuỗi kết quả hoặc `None` nếu chuỗi rỗng. Việc loại bỏ áp dụng cho mọi vị trí trong sequence, không chỉ phần tử đầu; so sánh phân biệt hoa thường. Ví dụ `("body", "items", 0, "name")` thành `items.0.name`; `("query",)` thành `None`. Hàm không kiểm tra schema hoặc truy xuất giá trị trường lỗi. |
| 6. Các thuộc tính | Biến cục bộ `ignored_locations: set[str]`, `parts: list[str]`; biến lặp `part` trong list comprehension. Không có trạng thái riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Chuyển vị trí lỗi kỹ thuật thành định danh trường có thể sử dụng trong `ErrorDetail.field`, thống nhất cách biểu diễn đường dẫn trường lồng nhau và phần tử danh sách. |

### `http_exception_handler`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `http_exception_handler` |
| 2. Phân loại | Function — public, bất đồng bộ; HTTP exception handler. |
| 3. Đầu vào | `request: Request` — request phát sinh lỗi; `exc: HTTPException` — exception của Starlette, cung cấp `status_code`, `detail` và `headers`. |
| 4. Đầu ra | `JSONResponse` — error envelope chuẩn; HTTP status lấy từ `exc.status_code`; header từ exception được chuyển tiếp qua `error_response()`, trong đó trace header được chuẩn hóa theo trace ID hiện tại. |
| 5. Logic | ① Nếu `exc.detail` là `dict`, sử dụng trực tiếp; nếu không, dùng dictionary rỗng. ② Xác định `has_error_envelope = detail.get("success") is False`; chỉ giá trị boolean `False` được chấp nhận. ③ Nếu là error envelope, lấy `meta` từ detail; nếu không, gán `None`. ④ Xác định business code: dùng `str(detail["businessCode"])` khi envelope hợp lệ theo điều kiện trên và giá trị truthy; nếu không, dùng `HTTP_ERROR`. ⑤ Xác định message tương tự: dùng `str(detail["message"])` khi đủ điều kiện, nếu không dùng `Yêu cầu không thể được xử lý.`. ⑥ Lấy trace ID qua `get_trace_id(request)`. ⑦ Chỉ chuyển tiếp `data` từ envelope đã nhận diện; với `meta`, chỉ chuyển khi là `dict`. ⑧ Gọi `error_response()` với status, business code, message, trace ID, data, meta và `exc.headers`. ⑨ Trả trực tiếp JSONResponse. Không sử dụng trace ID từ detail, không phản chiếu detail dạng chuỗi/danh sách hoặc dictionary không có `success is False`. Việc nhận diện không xác thực toàn bộ cấu trúc envelope hay lọc nội dung nhạy cảm bên trong các trường được chấp nhận. Không có nhánh chọn business code theo design contract tại handler này. |
| 6. Các thuộc tính | Biến cục bộ `detail: dict[str, Any]`, `has_error_envelope: bool`, `meta` — giá trị lấy từ detail hoặc `None`; không có cache hoặc trạng thái riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Chuẩn hóa HTTPException do ứng dụng hoặc framework phát sinh thành hợp đồng phản hồi lỗi thống nhất; bảo toàn HTTP status, chuyển tiếp header theo hợp đồng `error_response()` và hạn chế phản chiếu detail tùy ý ra client. |

### `request_validation_exception_handler`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `request_validation_exception_handler` |
| 2. Phân loại | Function — public, bất đồng bộ; request validation exception handler. |
| 3. Đầu vào | `request: Request` — request có dữ liệu không hợp lệ; `exc: RequestValidationError` — exception FastAPI cung cấp danh sách lỗi qua `errors()`. |
| 4. Đầu ra | `JSONResponse` — HTTP 422 (`status.HTTP_422_UNPROCESSABLE_CONTENT`); business code `DESIGN_VALIDATION_ERROR` hoặc `VALIDATION_ERROR`; message `Dữ liệu đầu vào không hợp lệ.`; các lỗi trường được biểu diễn trong `meta.fieldErrors` khi danh sách lỗi không rỗng. |
| 5. Logic | ① Gọi `exc.errors()` để lấy danh sách lỗi. ② Với từng dictionary `error`, gọi `_validation_field(error.get("loc", ()))` để tạo `field`. ③ Lấy `type`, mặc định `INVALID_FIELD` nếu khóa vắng mặt, chuyển thành chuỗi, viết hoa bằng `.upper()` rồi thay dấu chấm bằng dấu gạch dưới qua `.replace(".", "_")` để tạo `code`. ④ Lấy `msg`, mặc định `Giá trị không hợp lệ.` nếu khóa vắng mặt, chuyển thành chuỗi để tạo `message`. ⑤ Khởi tạo `ErrorDetail(field=..., code=..., message=...)` và tập hợp vào `errors` theo thứ tự ban đầu. ⑥ Gọi `_is_design_contract_request(request)`; chọn `DESIGN_VALIDATION_ERROR` nếu đúng, ngược lại chọn `VALIDATION_ERROR`. ⑦ Lấy trace ID qua `get_trace_id(request)`. ⑧ Gọi `error_response()` với HTTP 422, business code đã chọn, message cố định, trace ID và danh sách `errors`. ⑨ Trả JSONResponse. Không đưa trực tiếp `input`, `ctx`, `url` hoặc toàn bộ dictionary lỗi vào response; message của từng lỗi vẫn được lấy từ `msg` mà không qua bước che dữ liệu riêng. Không phân tích lại body hoặc thực thi validation lần thứ hai. |
| 6. Các thuộc tính | Biến cục bộ `errors: list[ErrorDetail]`; biến lặp `error` trong list comprehension. Không lưu dữ liệu validation ngoài vòng đời xử lý. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp hợp đồng HTTP 422 thống nhất cho lỗi validation request, chuẩn hóa tên trường và mã lỗi, đồng thời lựa chọn business code phù hợp với nhóm endpoint. |

### `unhandled_exception_handler`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `unhandled_exception_handler` |
| 2. Phân loại | Function — public, bất đồng bộ; generic exception handler. |
| 3. Đầu vào | `request: Request` — request phát sinh lỗi chưa được xử lý; `exc: Exception` — đối tượng exception được chuyển đến handler cấp ứng dụng. |
| 4. Đầu ra | `JSONResponse` — HTTP 500 (`status.HTTP_500_INTERNAL_SERVER_ERROR`); business code `DESIGN_INTERNAL_ERROR` hoặc `INTERNAL_SERVER_ERROR`; message `Đã xảy ra lỗi nội bộ hệ thống.`; kèm trace ID. |
| 5. Logic | ① Gọi `get_trace_id(request)` để lấy trace ID hợp lệ hoặc tạo mới và lưu vào request state khi cần. ② Gọi `logger.exception("Unhandled API error; trace_id=%s", trace_id, exc_info=exc)` để chuyển thông tin lỗi cùng trace ID vào hệ thống logging ở mức ERROR, kèm thông tin exception. ③ Gọi `_is_design_contract_request(request)` để xác định business code `DESIGN_INTERNAL_ERROR` hoặc `INTERNAL_SERVER_ERROR`. ④ Gọi `error_response()` với HTTP 500, business code, message cố định và trace ID. ⑤ Trả JSONResponse. Không đưa nội dung exception hoặc traceback vào response, không retry, rollback hoặc tự khắc phục lỗi nghiệp vụ. Việc handler được gọi và response có thể gửi tới client hay không phụ thuộc cơ chế xử lý lỗi của Starlette; response đã bắt đầu gửi không thể được thay thế bằng response HTTP 500 mới. |
| 6. Các thuộc tính | Biến cục bộ `trace_id: str`, `business_code: str`; sử dụng `logger` cấp module. Không có trạng thái riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Tách thông tin chẩn đoán nội bộ khỏi phản hồi client, liên kết bản ghi lỗi với request thông qua trace ID và chuẩn hóa phản hồi lỗi hệ thống chưa được xử lý. |

### `TraceIdMiddleware`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `TraceIdMiddleware` |
| 2. Phân loại | Class — public; HTTP middleware, kế thừa `starlette.middleware.base.BaseHTTPMiddleware`. |
| 3. Đầu vào | Khi khởi tạo qua constructor kế thừa: `app` — ASGI application tiếp theo; `dispatch` — callable tùy chọn theo hợp đồng của `BaseHTTPMiddleware`. Khi được đăng ký bằng `app.add_middleware(TraceIdMiddleware)`, framework truyền ASGI application và sử dụng phương thức `dispatch()` của class. |
| 4. Đầu ra | Instance `TraceIdMiddleware` có thể được framework sử dụng như ASGI middleware. Khi xử lý request theo luồng bình thường, trả response có header `X-Trace-Id`; khi có exception chưa xử lý, truyền exception lên lớp xử lý lỗi cấp trên. |
| 5. Logic | ① Kế thừa cơ chế khởi tạo, nhận ASGI scope và điều phối HTTP của `BaseHTTPMiddleware`. ② Với HTTP request, phương thức `dispatch()` xác minh trace ID từ header hoặc tạo mới. ③ Lưu trace ID vào request state và ContextVar. ④ Chuyển request cho lớp xử lý tiếp theo thông qua `call_next`. ⑤ Gắn trace header lên response nhận được. ⑥ Khôi phục ContextVar trong `finally` trước khi kết thúc `dispatch()`. Không ghi đè `__init__()` hoặc `__call__()`; không triển khai xử lý trace riêng cho WebSocket hoặc lifespan scope. |
| 6. Các thuộc tính | Không khai báo class attribute hoặc instance attribute riêng trong source. Các thuộc tính kế thừa phục vụ cơ chế middleware gồm `app` và `dispatch_func` theo `BaseHTTPMiddleware`. Trạng thái theo request được lưu ở `request.state.trace_id` và ContextVar của `app.core.trace`, không lưu trace ID trên instance middleware. |
| 7. Các phương thức | `dispatch(self, request: Request, call_next: RequestResponseEndpoint) -> Response` — phương thức async được override, đặc tả ở mục tiếp theo. `__init__()` và `__call__()` — kế thừa từ `BaseHTTPMiddleware`, không định nghĩa lại trong module. |
| 8. Nhiệm vụ của hàm | Trách nhiệm của class: cung cấp lớp middleware dùng chung để liên kết request, response và ngữ cảnh thực thi bằng trace ID; quản lý việc đặt và khôi phục trace context trong phạm vi `dispatch()`. |

### `TraceIdMiddleware.dispatch`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `TraceIdMiddleware.dispatch` |
| 2. Phân loại | Function — public, bất đồng bộ; instance method override của `BaseHTTPMiddleware`. |
| 3. Đầu vào | `self: TraceIdMiddleware` — instance middleware; `request: Request` — HTTP request hiện tại; `call_next: RequestResponseEndpoint` — callable bất đồng bộ nhận Request và trả Response khi được await. |
| 4. Đầu ra | `Response` — response nhận được từ `call_next(request)`, với `response.headers[TRACE_HEADER]` được đặt bằng trace ID đã chọn. Nếu có exception trong khối `try`, exception được truyền lên sau khi thực hiện `finally`, trừ khi việc reset tự phát sinh exception. |
| 5. Logic | ① Đọc `request.headers.get(TRACE_HEADER)`, với `TRACE_HEADER = "X-Trace-Id"`. ② Gọi `validate_trace_id()`; nếu trả chuỗi UUID hợp lệ đã chuẩn hóa, sử dụng chuỗi đó, nếu trả `None`, gọi `create_trace_id()` để tạo UUID v4. ③ Gán `request.state.trace_id = trace_id`. ④ Gọi `set_trace_id(trace_id)` và lưu token khôi phục vào `context_token`. ⑤ Đi vào `try`, gọi `response = await call_next(request)`. ⑥ Gán `response.headers[TRACE_HEADER] = trace_id`, ghi đè giá trị header cùng tên nếu có. ⑦ Trả response. ⑧ Trong `finally`, gọi `reset_trace_id(context_token)` để khôi phục giá trị ContextVar trước lần set, cả khi trả response bình thường lẫn khi khối `try` phát sinh lỗi. Không xóa `request.state.trace_id`, không bắt hoặc tự chuyển exception thành JSONResponse. Khối `try/finally` bắt đầu sau khi `set_trace_id()` thành công. Việc khôi phục diễn ra khi `dispatch()` kết thúc, không phải khi toàn bộ streaming response hoặc background task kết thúc. |
| 6. Các thuộc tính | Biến cục bộ `trace_id: str`, `context_token: Token[str hoặc None]`, `response: Response` (sau khi `call_next` trả thành công). Thuộc tính được ghi trên request: `request.state.trace_id`; header được ghi trên response: `X-Trace-Id`; sử dụng ContextVar nội bộ thông qua helper. Không lưu state trên `self`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Duy trì trace ID nhất quán trong luồng xử lý HTTP bình thường, cung cấp trace context cho downstream và khôi phục ngữ cảnh trước đó khi phương thức kết thúc; để exception chưa được xử lý tiếp tục đi đến handler cấp ứng dụng. |

## Đối tượng cấp module và hợp đồng phân loại endpoint

| Đối tượng | Phân loại | Giá trị/thuộc tính | Vai trò |
| --- | --- | --- | --- |
| `logger` | Instance — `logging.Logger` | Khởi tạo bằng `logging.getLogger(__name__)`; tên logger tương ứng module (thông thường `app.core.middleware`); sử dụng `exception()`. | Ghi log exception chưa xử lý và trace ID; không thiết lập log level, formatter, handler hoặc đích lưu trữ riêng trong module. |
| `DESIGN_CONTRACT_PATHS` | Object — `set[str]` cấp module | Tập hợp 52 đường dẫn hoặc route template được liệt kê dưới đây. Tên viết hoa thể hiện vai trò hằng số quy ước; kiểu `set` vẫn có thể thay đổi. | Làm nguồn phân loại design contract bằng membership chính xác, không phải danh sách đăng ký router hoặc danh sách cấp quyền. |

| Nhóm endpoint | Đường dẫn và route template |
| --- | --- |
| Authentication | `/api/v1/auth/register`, `/api/v1/auth/login`, `/api/v1/auth/refresh`, `/api/v1/auth/verify-email/send` |
| Categories và Courses | `/api/v1/categories`, `/api/v1/courses`, `/api/v1/courses/search` |
| Mentor — Courses | `/api/v1/mentor/courses`, `/api/v1/mentor/courses/{course_id}/lectures`, `/api/v1/mentor/courses/{course_id}/content`, `/api/v1/mentor/courses/{course_id}/students`, `/api/v1/mentor/courses/{course_id}/progress`, `/api/v1/mentor/courses/{course_id}/analytics`, `/api/v1/mentor/courses/{course_id}/students/{student_id}/progress` |
| Admin — Users | `/api/v1/admin/users`, `/api/v1/admin/users/{user_id}`, `/api/v1/admin/users/{user_id}/status` |
| Admin — Courses | `/api/v1/admin/courses`, `/api/v1/admin/courses/{course_id}`, `/api/v1/admin/courses/{course_id}/status` |
| Admin — Content | `/api/v1/admin/content/pending`, `/api/v1/admin/content/{content_id}`, `/api/v1/admin/content/{content_id}/approve`, `/api/v1/admin/content/{content_id}/reject` |
| Admin — Lessons | `/api/v1/admin/lessons`, `/api/v1/admin/lessons/{lesson_id}`, `/api/v1/admin/lessons/{lesson_id}/status` |
| Admin — Quizzes | `/api/v1/admin/quizzes`, `/api/v1/admin/quizzes/{quiz_id}`, `/api/v1/admin/quizzes/{quiz_id}/statistics` |
| Admin — Notifications | `/api/v1/admin/notifications`, `/api/v1/admin/notifications/{notification_id}`, `/api/v1/admin/notifications/{notification_id}/status` |
| Admin — Discussions và Reports | `/api/v1/admin/discussions/reported`, `/api/v1/admin/discussions/{discussion_id}`, `/api/v1/admin/reports/summary` |
| Mentor — Notifications | `/api/v1/mentor/notifications`, `/api/v1/mentor/notifications/{notification_id}/status` |
| Mentor — Content và Lectures | `/api/v1/mentor/content`, `/api/v1/mentor/content/{content_id}`, `/api/v1/mentor/content/{content_id}/publish`, `/api/v1/mentor/lectures/{lecture_id}` |
| Mentor — Submissions | `/api/v1/mentor/submissions`, `/api/v1/mentor/submissions/{submission_id}`, `/api/v1/mentor/submissions/{submission_id}/grade`, `/api/v1/mentor/submissions/{submission_id}/feedback` |
| Mentor — Support | `/api/v1/mentor/support/requests`, `/api/v1/mentor/support/{request_id}`, `/api/v1/mentor/support/{request_id}/reply`, `/api/v1/mentor/support/{request_id}/resolve` |
| Uploads và Avatar | `/api/v1/uploads`, `/api/v1/users/me/avatar` |

## Đối tượng phụ thuộc và hợp đồng sử dụng

Các đối tượng dưới đây được import hoặc tạo từ thư viện và module nội bộ; không phải class được định nghĩa trong `middleware.py`. Phạm vi mô tả giới hạn ở thuộc tính và phương thức mà Middleware Core sử dụng.

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `Request` | Class — FastAPI/Starlette | `headers.get()`, `url.path`, `scope.get()`, `state.trace_id` | Cung cấp dữ liệu HTTP, thông tin route và state của request. |
| `HTTPException` | Class — Starlette | `detail`, `status_code`, `headers` | Biểu diễn exception có HTTP status và dữ liệu lỗi. |
| `RequestValidationError` | Class — FastAPI | `errors()` | Cung cấp danh sách dictionary mô tả lỗi validation request. |
| `Exception` | Class — Python | Đối tượng `exc` được truyền vào `logger.exception(..., exc_info=exc)`. | Biểu diễn lỗi chưa được xử lý chuyển đến handler cấp ứng dụng. |
| `BaseHTTPMiddleware` | Class — Starlette | `__init__()`, `__call__()`, `dispatch()` | Cung cấp cơ chế tích hợp middleware HTTP vào ASGI application. |
| `RequestResponseEndpoint` | Type alias — Starlette | Callable nhận `Request` và trả awaitable của `Response`. | Biểu diễn callable chuyển request cho middleware hoặc application phía sau. |
| `Response` | Class — Starlette | `headers` hỗ trợ phép gán giá trị theo tên header. | Biểu diễn response HTTP được middleware nhận và trả lại. |
| `JSONResponse` | Class — Starlette | Đối tượng trả về từ `error_response()`. | Biểu diễn phản hồi lỗi dưới dạng JSON với status và header tương ứng. |
| `status` | Module — FastAPI | `HTTP_422_UNPROCESSABLE_CONTENT`, `HTTP_500_INTERNAL_SERVER_ERROR` | Cung cấp hằng số HTTP status 422 và 500. |
| `logging` | Module — Python | `getLogger(__name__)` | Lấy logger theo tên module. |
| `logging.Logger` | Class — Python | `exception(message, trace_id, exc_info=exc)` | Phát bản ghi log mức ERROR có thông tin exception theo cấu hình logging của ứng dụng. |
| `ErrorDetail` | Class — `app.core.responses` | `field: str` hoặc `None` (mặc định `None`), `code: str`, `message: str`; Pydantic `extra="forbid"`. | Biểu diễn một lỗi trường hoặc lỗi nghiệp vụ có cấu trúc; được tuần tự hóa bởi `error_response()`. |
| `error_response` | Function — `app.core.responses` | Keyword arguments: `status_code`, `business_code`, `message`, `trace_id`, `data`, `meta`, `errors`, `headers`. | Tạo JSONResponse với envelope lỗi chuẩn, tuần tự hóa dữ liệu và gắn trace header. |
| `TRACE_HEADER` | Constant — `app.core.trace` | `"X-Trace-Id"` | Thống nhất tên header dùng để nhận và trả trace ID. |
| `create_trace_id` | Function — `app.core.trace` | `create_trace_id() -> str` | Tạo UUID v4 dạng chuỗi canonical. |
| `validate_trace_id` | Function — `app.core.trace` | `validate_trace_id(trace_id) -> str` hoặc `None` | Chuẩn hóa UUID hợp lệ về dạng canonical hoặc trả `None` nếu không hợp lệ; không giới hạn UUID đầu vào phải thuộc phiên bản 4. |
| `get_trace_id` | Function — `app.core.trace` | `get_trace_id(request) -> str` | Đọc và xác minh trace ID từ request state; nếu thiếu hoặc không hợp lệ, tạo UUID mới và ghi lại vào state. Không đọc trực tiếp request header. |
| `set_trace_id` | Function — `app.core.trace` | `set_trace_id(trace_id) -> Token[str hoặc None]` | Đặt trace ID vào ContextVar và trả token để khôi phục. |
| `reset_trace_id` | Function — `app.core.trace` | `reset_trace_id(token) -> None` | Khôi phục giá trị ContextVar trước lần set tương ứng. |
| `ContextVar` và `Token` | Class — Python `contextvars` | Được thao tác gián tiếp qua `set_trace_id()` và `reset_trace_id()`. | Quản lý ngữ cảnh trace theo context thực thi; token dùng để khôi phục context tương ứng. |
| `Sequence[Any]` | Kiểu generic — `collections.abc.Sequence` | Duyệt các thành phần vị trí lỗi. | Khai báo hợp đồng kiểu dữ liệu đầu vào của `_validation_field()`. |

## Hợp đồng phản hồi lỗi

`error_response()` là thành phần dựng phản hồi dùng chung. Cả ba exception handler đều chuyển trace ID lấy từ request vào hàm này; dữ liệu phản hồi được tuần tự hóa bằng `jsonable_encoder()` trước khi tạo `JSONResponse`.

| Trường | Kiểu dữ liệu | Quy tắc |
| --- | --- | --- |
| `success` | `bool` | Luôn là `false` đối với phản hồi tạo từ `error_response()`. |
| `businessCode` | `str` | Mã lỗi do handler xác định; không đồng nhất với HTTP status. |
| `message` | `str` | Thông báo do handler xác định. |
| `data` | `Any` có thể tuần tự hóa JSON | Mặc định `null`; HTTP exception handler có thể chuyển tiếp `data` từ detail đã nhận diện là error envelope. |
| `meta` | `dict[str, Any]` sau khi tuần tự hóa | Tạo bằng `dict(meta or {})`; khi có danh sách `errors` không rỗng, gán `fieldErrors` bằng các dictionary từ `ErrorDetail.model_dump()`, ghi đè trường cùng tên nếu có. |
| `traceId` | `str` | Trace ID lấy từ request trong cả ba handler; `error_response()` ưu tiên tham số trace ID, sau đó ContextVar hoặc UUID mới nếu thiếu. |
| HTTP header `X-Trace-Id` | `str` | Cùng giá trị với `traceId`; `error_response()` loại bỏ header trace có sẵn theo so sánh tên không phân biệt hoa thường trước khi đặt header này. |
| HTTP status | `int` | Lấy từ exception đối với HTTPException; 422 đối với validation; 500 đối với exception chưa xử lý. |

| Loại lỗi | Điều kiện | HTTP status | Business code | Message |
| --- | --- | ---: | --- | --- |
| HTTPException | `detail` là dictionary, `success is False` và business code có giá trị truthy. | `exc.status_code` | `str(detail["businessCode"])` | `str(detail["message"])` nếu envelope có message truthy; nếu không dùng message mặc định. |
| HTTPException | Không nhận diện được envelope hoặc business code không truthy. | `exc.status_code` | `HTTP_ERROR` | `Yêu cầu không thể được xử lý.`; nếu vẫn là envelope và có message truthy thì sử dụng message đó. |
| RequestValidationError | Thuộc design contract. | 422 | `DESIGN_VALIDATION_ERROR` | Dữ liệu đầu vào không hợp lệ. |
| RequestValidationError | Không thuộc design contract. | 422 | `VALIDATION_ERROR` | Dữ liệu đầu vào không hợp lệ. |
| Exception chưa xử lý | Thuộc design contract. | 500 | `DESIGN_INTERNAL_ERROR` | Đã xảy ra lỗi nội bộ hệ thống. |
| Exception chưa xử lý | Không thuộc design contract. | 500 | `INTERNAL_SERVER_ERROR` | Đã xảy ra lỗi nội bộ hệ thống. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Đăng ký middleware | `create_app()` trong `app/main.py` → `app.add_middleware(TraceIdMiddleware)` → framework xây dựng middleware stack. |
| Đăng ký exception handler | `create_app()` → `app.add_exception_handler(HTTPException, http_exception_handler)` → đăng ký `RequestValidationError` với `request_validation_exception_handler` → đăng ký `Exception` với `unhandled_exception_handler`. |
| Khởi tạo trace | HTTP request → `TraceIdMiddleware.dispatch()` → đọc `TRACE_HEADER` → `validate_trace_id()` hoặc `create_trace_id()` → ghi `request.state.trace_id` → `set_trace_id()` → nhận token. |
| Request bình thường | `dispatch()` → `await call_next(request)` → nhận Response → gán `X-Trace-Id` → trả Response → `finally` gọi `reset_trace_id(token)` trước khi `dispatch()` hoàn tất. |
| HTTPException đã được xử lý | Downstream phát sinh HTTPException → framework gọi `http_exception_handler()` → xác định envelope → `get_trace_id(request)` → `error_response()` → JSONResponse quay về middleware trong luồng xử lý thông thường → gắn trace header và reset context. |
| Lỗi validation request | FastAPI phát sinh `RequestValidationError` → `request_validation_exception_handler()` → `exc.errors()` → `_validation_field()` và `ErrorDetail` → `_is_design_contract_request()` → `get_trace_id()` → `error_response()` HTTP 422 → middleware gắn trace header và reset context trong luồng xử lý thông thường. |
| Exception chưa xử lý | Exception thoát khỏi `call_next()` → `dispatch()` thực hiện `finally` → exception truyền lên `ServerErrorMiddleware` → `unhandled_exception_handler()` → đọc trace từ request state hoặc tạo mới → ghi log → phân loại design contract → `error_response()` HTTP 500. Error response được tạo ở lớp ngoài trace middleware nên tự mang trace header từ `error_response()`; cơ chế gửi response phụ thuộc trạng thái ASGI response và cấu hình framework. |
| Phân loại design contract | Handler validation hoặc unhandled exception → `_is_design_contract_request()` → đọc URL path và route template → kiểm tra `DESIGN_CONTRACT_PATHS` → boolean → chọn business code. |
| Kết thúc trace context | `reset_trace_id(context_token)` khôi phục giá trị ContextVar trong context thực thi của `dispatch()`; state của request vẫn giữ trace ID phục vụ handler cấp ngoài. Middleware không quản lý vòng đời context của task khác một cách tường minh. |
