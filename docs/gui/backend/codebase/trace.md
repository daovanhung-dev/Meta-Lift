## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --: | --- | --- | --- | --- |
| 01 | `create_trace_id` | Function | Public | Tạo trace ID mới bằng UUID phiên bản 4. |
| 02 | `validate_trace_id` | Function | Public | Kiểm tra và chuẩn hóa chuỗi trace ID về biểu diễn UUID canonical. |
| 03 | `get_trace_id` | Function | Public | Đọc trace ID từ request state; tạo và lưu giá trị mới nếu thiếu hoặc không hợp lệ. |
| 04 | `set_trace_id` | Function | Public | Đặt trace ID vào ContextVar hiện tại và trả Token phục vụ khôi phục context. |
| 05 | `get_current_trace_id` | Function | Public | Đọc trace ID từ ContextVar hiện tại. |
| 06 | `reset_trace_id` | Function | Public | Khôi phục trạng thái ContextVar trước thao tác set tương ứng. |

Module định nghĩa sáu function đồng bộ, hai hằng số cấp module và một đối tượng ContextVar được khởi tạo tại thời điểm import. Không định nghĩa class riêng. `Request`, `UUID`, `ContextVar` và `Token` là các class được import; trạng thái request và trạng thái context thực thi là hai cơ chế lưu trữ riêng biệt.

## Đặc tả chi tiết từng element

### `create_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `create_trace_id` |
| 2. Phân loại | Function — public, đồng bộ. |
| 3. Đầu vào | Không có tham số. Sử dụng `uuid4()` từ module `uuid`. |
| 4. Đầu ra | `str` — UUID phiên bản 4 dưới dạng canonical gồm 36 ký tự, chữ số hexadecimal viết thường và bốn dấu gạch nối theo nhóm 8-4-4-4-12. |
| 5. Logic | ① Gọi `uuid4()` để tạo đối tượng UUID phiên bản 4. ② Chuyển đối tượng thành chuỗi bằng `str()`. ③ Trả trực tiếp chuỗi kết quả. Mỗi lần gọi thực hiện thao tác tạo UUID mới; không lấy lại giá trị đã lưu trong request state hoặc ContextVar. Không ghi dữ liệu vào bất kỳ cơ chế lưu trữ trace nào. |
| 6. Các thuộc tính | Không có thuộc tính instance, biến cục bộ được đặt tên hoặc cache riêng. Đối tượng UUID được tạo trong biểu thức trả về. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp nguồn sinh mã theo dõi request khi chưa có trace ID phù hợp; tách thao tác sinh mã khỏi kiểm tra, lưu trữ và truyền trace ID. |

### `validate_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `validate_trace_id` |
| 2. Phân loại | Function — public, đồng bộ; validation và normalization helper. |
| 3. Đầu vào | `trace_id`: `str` hoặc `None` — chuỗi trace ID cần kiểm tra. Kiểm tra kiểu tại runtime cũng từ chối các giá trị không phải `str`. Không có giá trị tham số mặc định. |
| 4. Đầu ra | `str` — biểu diễn UUID canonical nếu hợp lệ theo thuật toán của module; `None` nếu đầu vào không phải chuỗi, rỗng hoặc không thỏa điều kiện kiểm tra. |
| 5. Logic | ① Kiểm tra `not isinstance(trace_id, str) or not trace_id`; nếu đúng, trả `None`. ② Gán chuỗi vào biến `normalized`. ③ Nếu `normalized.lower().startswith("urn:uuid:")`, loại bỏ chín ký tự đầu bằng `normalized[9:]`. ④ Nếu chuỗi bắt đầu bằng `{` và kết thúc bằng `}`, loại bỏ cặp ngoặc ngoài bằng `normalized[1:-1]`. ⑤ Loại bỏ toàn bộ dấu `-` bằng `normalized.replace("-", "")` và gán kết quả cho `compact`. ⑥ Gọi `_UUID_HEX_PATTERN.fullmatch(compact)` để yêu cầu đúng 32 ký tự hexadecimal ASCII; nếu không khớp, trả `None`. ⑦ Tạo đối tượng `UUID(hex=compact)`, chuyển thành chuỗi bằng `str()` và trả kết quả. Hàm không gọi `strip()`, không kiểm tra vị trí ban đầu của dấu gạch nối, không bắt buộc UUID phiên bản 4, không kiểm tra tính duy nhất hoặc nguồn phát hành. |
| 6. Các thuộc tính | Biến cục bộ `normalized: str` và `compact: str`; đối tượng regex dùng chung `_UUID_HEX_PATTERN`. Đối tượng `UUID` được tạo trong biểu thức trả về. Không thay đổi request state hoặc ContextVar. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Xác định trace ID có thể được biểu diễn dưới dạng UUID theo quy tắc của module và chuyển về một định dạng nhất quán; cung cấp tín hiệu `None` cho caller khi cần tạo mã thay thế. Không thực hiện xác thực danh tính, quyền truy cập hoặc tính xác thực của mã do client cung cấp. |

### `get_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `get_trace_id` |
| 2. Phân loại | Function — public, đồng bộ; request-state accessor có fallback. |
| 3. Đầu vào | `request: Request` — đối tượng request của FastAPI/Starlette; sử dụng `request.state` và thuộc tính động `trace_id`. |
| 4. Đầu ra | `str` — trace ID canonical nhận được từ state hoặc UUID phiên bản 4 mới được tạo. |
| 5. Logic | ① Đọc `trace_id = getattr(request.state, "trace_id", None)`; thuộc tính chưa tồn tại được biểu diễn bằng `None`. ② Gọi `validate_trace_id(trace_id)` và gán lại kết quả cho biến `trace_id`. ③ Nếu kết quả là `None`, gọi `create_trace_id()` và ghi giá trị vừa tạo vào `request.state.trace_id`. ④ Trả `trace_id`. Nếu giá trị state ban đầu hợp lệ nhưng ở dạng không canonical, hàm trả chuỗi đã chuẩn hóa mà không ghi đè state. Hàm không đọc trực tiếp HTTP header, không đọc hoặc cập nhật ContextVar. |
| 6. Các thuộc tính | Biến cục bộ `trace_id` — giá trị đọc từ state, sau validation có kiểu `str` hoặc `None`, tại điểm trả về là `str`. Thuộc tính động `request.state.trace_id` chỉ được gán trong nhánh fallback. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp trace ID cho endpoint, exception handler và thành phần có Request; duy trì mã mới trong phạm vi request nếu state không có mã hợp lệ, không phụ thuộc vào sự hiện diện của trace context. |

### `set_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `set_trace_id` |
| 2. Phân loại | Function — public, đồng bộ; context-state mutator. |
| 3. Đầu vào | `trace_id: str` — trace ID cần đặt vào context hiện tại. Kiểu `str` được khai báo bằng annotation; hàm không gọi validator hoặc kiểm tra kiểu tường minh. |
| 4. Đầu ra | `Token[str hoặc None]` — đối tượng Token do `_current_trace_id.set()` trả về, đại diện cho thao tác thay đổi và trạng thái trước đó, phục vụ thao tác reset tương ứng. |
| 5. Logic | ① Gọi `_current_trace_id.set(trace_id)` để đặt giá trị cho ContextVar trong context thực thi hiện tại. ② Trả trực tiếp Token do phương thức `set()` tạo. ③ Caller có thể chuyển Token cho `reset_trace_id()` để khôi phục trạng thái trước đó. Hàm không tạo UUID, không chuẩn hóa giá trị đầu vào, không cập nhật `request.state`, không quản lý thời điểm reset. |
| 6. Các thuộc tính | Sử dụng đối tượng `_current_trace_id: ContextVar` cấp module; không có biến cục bộ được đặt tên. Token được trả cho caller thay vì lưu tại module. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Thiết lập trace context cho các thành phần không nhận trực tiếp Request, đồng thời cung cấp Token để caller quản lý vòng đời thay đổi context. |

### `get_current_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `get_current_trace_id` |
| 2. Phân loại | Function — public, đồng bộ; context-state accessor. |
| 3. Đầu vào | Không có tham số. Sử dụng `_current_trace_id` trong context thực thi hiện tại. |
| 4. Đầu ra | `str` hoặc `None` theo annotation — giá trị trace ID hiện tại hoặc giá trị mặc định `None` khi ContextVar chưa được đặt trong context. |
| 5. Logic | ① Gọi `_current_trace_id.get()`. ② Trả trực tiếp giá trị nhận được. Nếu context không có giá trị đã được thiết lập, sử dụng default của ContextVar là `None`. Không thực hiện validation, normalization, sinh UUID, đọc request state hoặc ghi dữ liệu. Giá trị trả về phụ thuộc trực tiếp vào trạng thái ContextVar; hàm không kiểm tra lại kiểu runtime. |
| 6. Các thuộc tính | Không có trạng thái riêng; sử dụng đối tượng `_current_trace_id` cấp module. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cho phép lớp xử lý nghiệp vụ và response helper truy cập mã theo dõi từ context thực thi mà không cần truyền Request qua các lớp gọi hàm. |

### `reset_trace_id`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `reset_trace_id` |
| 2. Phân loại | Function — public, đồng bộ; context-state restoration helper. |
| 3. Đầu vào | `token` — `Token[str hoặc None]` do `set_trace_id()` trả về từ thao tác set trên `_current_trace_id`. Token phải phù hợp với ContextVar và context thực thi tương ứng, chưa được sử dụng để reset. |
| 4. Đầu ra | `None`; side effect là khôi phục trạng thái trước lần set được Token đại diện. |
| 5. Logic | ① Nhận Token từ caller. ② Gọi `_current_trace_id.reset(token)`. ③ Nếu reset thành công, ContextVar trở về trạng thái trước thao tác set tương ứng; nếu trước đó chưa có binding, việc reset loại bỏ binding được thiết lập bởi thao tác set đó. ④ Kết thúc hàm mà không có câu lệnh return tường minh. Ngoại lệ do Token không hợp lệ, sai context, sai ContextVar hoặc đã được sử dụng được truyền lên caller theo hành vi `ContextVar.reset()`. Không tự đặt `None` thay cho reset và không xóa `request.state.trace_id`. |
| 6. Các thuộc tính | Đối tượng `_current_trace_id` cấp module và tham số `token`; không có trạng thái lưu trữ riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Khôi phục context khi kết thúc phạm vi sử dụng trace ID, hỗ trợ cô lập vòng đời trace giữa các request và giữ giá trị context trước đó nếu tồn tại. |

## Hằng số và đối tượng cấp module

| Tên element | Phân loại | Kiểu dữ liệu | Giá trị hoặc cấu hình khởi tạo | Phạm vi | Nhiệm vụ |
| --- | --- | --- | --- | --- | --- |
| `TRACE_HEADER` | Constant | `str` | `"X-Trace-Id"` | Public | Tên header mà trace middleware sử dụng để đọc trace ID từ request và ghi trace ID lên response. |
| `_UUID_HEX_PATTERN` | Constant — compiled regex | `re.Pattern[str]` | `re.compile(r"[0-9a-fA-F]{32}\Z")` | Internal | Kiểm tra chuỗi compact chỉ chứa đúng 32 ký tự hexadecimal ASCII; được sử dụng bằng `fullmatch()`. |
| `_current_trace_id` | ContextVar instance | `ContextVar` với kiểu giá trị `str` hoặc `None` | `ContextVar("current_trace_id", default=None)` | Internal | Lưu binding trace ID theo context thực thi; cung cấp các thao tác `set()`, `get()` và `reset()`. |

Các đối tượng được khởi tạo khi import module. `_current_trace_id` là một đối tượng dùng chung để truy cập các binding theo context, không phải biến chuỗi toàn cục có một giá trị trace ID duy nhất cho toàn tiến trình. `TRACE_HEADER` và `_UUID_HEX_PATTERN` tuân theo quy ước đặt tên hằng số Python; module không áp đặt cơ chế bất biến cho các binding cấp module.

## Hợp đồng định dạng Trace ID

| Thành phần | Đặc tả |
| --- | --- |
| Định dạng sinh mới | UUID v4 do `uuid4()` tạo, biểu diễn canonical bằng `str()`. |
| Định dạng trả về sau validation | 36 ký tự, hexadecimal viết thường, nhóm 8-4-4-4-12. |
| Điều kiện đầu vào | Là chuỗi không rỗng; sau khi thực hiện các bước loại bỏ tiền tố, ngoặc và dấu gạch nối, phải chứa đúng 32 ký tự hexadecimal ASCII. |
| Tiền tố URN | `urn:uuid:` được nhận diện không phân biệt hoa thường và chỉ loại bỏ ở đầu chuỗi. |
| Ngoặc nhọn | Một cặp `{` và `}` ngoài cùng được loại bỏ nếu cả hai xuất hiện đúng ở hai đầu sau bước xử lý URN. |
| Dấu gạch nối | Mọi dấu `-` bị loại bỏ trước validation, không yêu cầu chúng ở đúng vị trí canonical ban đầu. |
| Khoảng trắng | Không được trim; khoảng trắng còn lại sau normalization khiến regex không khớp. |
| Phiên bản UUID | Hàm tạo sinh UUID v4; hàm validation không áp đặt version hoặc variant. |
| Kết quả không hợp lệ | `None`, không tự sinh UUID thay thế trong `validate_trace_id()`. |
| Tính xác thực | Trace ID là mã tương quan request; module không xác minh quyền sở hữu, chữ ký, tính duy nhất hay danh tính của client. |

### Trường hợp đầu vào và đầu ra của `validate_trace_id`

| Đầu vào | Đầu ra | Điều kiện xử lý |
| --- | --- | --- |
| `None` | `None` | Không phải chuỗi. |
| `123` (integer) | `None` | Kiểm tra kiểu runtime không thành công. |
| `""` | `None` | Chuỗi rỗng. |
| `"550e8400-e29b-41d4-a716-446655440000"` | `"550e8400-e29b-41d4-a716-446655440000"` | UUID dạng canonical. |
| `"550E8400E29B41D4A716446655440000"` | `"550e8400-e29b-41d4-a716-446655440000"` | Dạng compact viết hoa. |
| `"URN:UUID:{550E8400-E29B-41D4-A716-446655440000}"` | `"550e8400-e29b-41d4-a716-446655440000"` | Loại bỏ URN, ngoặc nhọn và gạch nối theo đúng thứ tự. |
| `"550e8400e29b-41d4a716446655440000"` | `"550e8400-e29b-41d4-a716-446655440000"` | Dấu gạch nối không nằm đúng vị trí canonical vẫn được loại bỏ. |
| `"00000000000000000000000000000000"` | `"00000000-0000-0000-0000-000000000000"` | UUID nil được chấp nhận vì không có ràng buộc version. |
| `" 550e8400-e29b-41d4-a716-446655440000"` | `None` | Khoảng trắng không được loại bỏ. |
| `"not-a-uuid"` | `None` | Không khớp mẫu hexadecimal 32 ký tự. |

## Hợp đồng lưu trữ và truyền Trace ID

| Cơ chế | Chủ thể đọc | Chủ thể ghi | Vòng đời và trách nhiệm |
| --- | --- | --- | --- |
| Request header `X-Trace-Id` | `TraceIdMiddleware.dispatch()` | Client gửi request | Giá trị được middleware kiểm tra bằng `validate_trace_id()`; nếu không hợp lệ hoặc thiếu thì tạo UUID mới. |
| `request.state.trace_id` | `get_trace_id()` | Middleware; `get_trace_id()` trong nhánh fallback | Gắn với Request; không bị xóa bởi `reset_trace_id()`. Giá trị đã hợp lệ nhưng không canonical được chuẩn hóa khi đọc, không nhất thiết được ghi lại. |
| `_current_trace_id` | `get_current_trace_id()` | `set_trace_id()` và `reset_trace_id()` | Binding theo context thực thi, mặc định `None`; thao tác reset dùng Token để khôi phục trạng thái trước đó. |
| Response header `X-Trace-Id` | Client hoặc thành phần xử lý response | `TraceIdMiddleware.dispatch()` khi downstream trả response; `error_response()` khi dựng envelope lỗi | Middleware gán trace ID của request vào header response. Error response tự xây dựng header từ trace ID đã resolve, loại bỏ header trace ID do caller cung cấp trước khi gán. |
| Envelope `traceId` | Client | `success_response()` hoặc `error_response()` | Success response dùng giá trị `trace_id` được truyền vào; error response ưu tiên giá trị truyền vào có truthiness, sau đó ContextVar, cuối cùng UUID mới. Các response helper không tự kiểm tra UUID. |

## Đối tượng phụ thuộc và hợp đồng sử dụng

Các đối tượng dưới đây được import từ thư viện; không phải class hoặc function được định nghĩa riêng trong `trace.py`. Phạm vi mô tả giới hạn ở các thuộc tính và phương thức mà Trace Core sử dụng.

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `re` | Module — Python standard library | `compile()` | Biên dịch biểu thức chính quy tại thời điểm import. |
| `re.Pattern` | Class — Python standard library | `fullmatch()` | Kiểm tra toàn bộ chuỗi compact theo mẫu hexadecimal. |
| `ContextVar` | Class/generic — `contextvars` | Constructor với `name`, `default`; `set()`, `get()`, `reset()` | Quản lý binding trace ID trong context thực thi hiện tại. |
| `Token` | Class/generic — `contextvars` | Kiểu trả về của `ContextVar.set()`; tham số của `ContextVar.reset()` | Đại diện cho thao tác thay đổi ContextVar và cho phép khôi phục trạng thái trước đó. |
| `UUID` | Class — `uuid` | `UUID(hex=compact)`; chuyển thành chuỗi qua `str()` | Chuyển chuỗi hexadecimal 128 bit thành đối tượng UUID và biểu diễn canonical. |
| `uuid4` | Function — `uuid` | `uuid4()` | Tạo đối tượng UUID phiên bản 4 mới. |
| `Request` | Class — FastAPI/Starlette | `state` | Cung cấp vùng lưu trữ trạng thái gắn với request. |
| `State` | Class — Starlette | Thuộc tính động `trace_id`; truy cập qua `request.state` | Lưu trace ID trong request state. |
| `str` | Class — Python built-in | `str()`, `lower()`, `startswith()`, `endswith()`, `replace()`, slicing | Kiểm tra, xử lý và chuẩn hóa chuỗi UUID. |
| `isinstance` | Function — Python built-in | `isinstance(trace_id, str)` | Từ chối giá trị đầu vào không phải chuỗi trong validator. |
| `getattr` | Function — Python built-in | `getattr(request.state, "trace_id", None)` | Đọc trace ID từ state với fallback khi thuộc tính chưa tồn tại. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Khởi tạo module | Khai báo `TRACE_HEADER` → biên dịch `_UUID_HEX_PATTERN` → tạo `_current_trace_id` với default `None`. |
| Tạo trace ID mới | `create_trace_id()` → `uuid4()` → `str()` → UUID canonical. |
| Kiểm tra trace ID | `validate_trace_id(value)` → kiểm tra kiểu và chuỗi rỗng → xử lý URN → xử lý ngoặc nhọn → loại bỏ dấu gạch nối → `fullmatch()` → `UUID(hex=...)` → chuỗi canonical hoặc `None`. |
| Truy xuất trace ID từ Request | `get_trace_id(request)` → đọc state → `validate_trace_id()` → nếu không hợp lệ: `create_trace_id()` và ghi state → trả chuỗi. |
| Thiết lập context | `set_trace_id(trace_id)` → `_current_trace_id.set(trace_id)` → trả Token. |
| Đọc context | `get_current_trace_id()` → `_current_trace_id.get()` → giá trị hiện tại hoặc `None`. |
| Khôi phục context | `reset_trace_id(token)` → `_current_trace_id.reset(token)` → khôi phục binding trước thao tác set. |
| Bắt đầu request | `TraceIdMiddleware.dispatch()` → đọc `request.headers.get(TRACE_HEADER)` → `validate_trace_id()` hoặc `create_trace_id()` → gán `request.state.trace_id` → `set_trace_id()` → giữ Token. |
| Xử lý downstream thành công hoặc lỗi đã xử lý | Middleware gọi `await call_next(request)` → downstream trả Response → middleware gán `response.headers[TRACE_HEADER]` → trả Response và thực hiện `reset_trace_id(token)` trong `finally`. |
| Lỗi chưa xử lý trong downstream | `call_next()` phát sinh ngoại lệ → `finally` gọi `reset_trace_id(token)` → ngoại lệ tiếp tục truyền lên handler cấp ứng dụng → `get_trace_id(request)` lấy mã từ request state → `error_response()` dựng envelope lỗi và trace header. |
| Dựng error response | `error_response()` → chọn `trace_id` được truyền vào nếu truthy → nếu không, `get_current_trace_id()` → nếu vẫn không truthy, `create_trace_id()` → đưa mã vào `traceId` và `X-Trace-Id`. |
| Dựng success response | Endpoint hoặc caller gọi `get_trace_id(request)` nếu cần mã từ request → truyền `trace_id` vào `success_response()` → đưa mã vào trường `traceId` của dictionary envelope. |

## Nguồn đặc tả

| Thành phần | Mã nguồn tham chiếu |
| --- | --- |
| Phiên bản | Study2Work — commit `22921db1d0e0a3e8cd4f40212c13c0fcef8434ba` |
| Module chính | [`app/core/trace.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/trace.py) |
| Blob SHA của module chính | `8d941f3d470806855298571c888e06f1118e383c` |
| Middleware và exception handler | [`app/core/middleware.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/middleware.py) |
| Response envelope | [`app/core/responses.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/responses.py) |
| Composition root | [`app/main.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/main.py) |
