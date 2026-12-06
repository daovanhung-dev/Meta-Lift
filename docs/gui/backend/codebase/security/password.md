## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --- | --- | --- | --- | --- |
| 01 | `hash_password` | Function | Public | Băm mật khẩu mới bằng cấu hình Argon2id hiện hành. |
| 02 | `verify_password` | Function | Public | Xác minh mật khẩu với hash Argon2 hoặc bcrypt và duy trì tương thích credential cũ. |
| 03 | `needs_password_rehash` | Function | Public | Xác định nhu cầu nâng cấp credential sang cấu hình hash hiện hành. |
| 04 | `_needs_argon2_rehash` | Function | Internal | Đối chiếu tham số hash Argon2 với cấu hình PasswordHasher hiện hành. |
| 05 | `_verify_argon2` | Function | Internal | Xác minh mật khẩu với hash Argon2 bằng thư viện argon2-cffi. |
| 06 | `_verify_bcrypt` | Function | Internal | Xác minh hash bcrypt cũ với kiểm tra định dạng và giới hạn 72 byte. |
| 07 | `_password_hasher` | PasswordHasher instance | Internal | Duy trì cấu hình Argon2id dùng chung. |
| 08 | `_BCRYPT_HASH_PATTERN` | Compiled regex (re.Pattern[str]) | Internal | Giới hạn hash bcrypt theo định dạng hỗ trợ. |

Module định nghĩa 6 function đồng bộ và 2 đối tượng cấp module; không định nghĩa class riêng. Mật khẩu mới được băm bằng PasswordHasher Argon2id; xác minh hỗ trợ Argon2 và bcrypt theo lựa chọn thuật toán hoặc tiền tố hash. Module không lưu hash vào database.

## Đặc tả chi tiết từng element

### `hash_password`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `hash_password` |
| 2. Phân loại | Function — Public, đồng bộ. |
| 3. Đầu vào | `password: str` — mật khẩu gốc. |
| 4. Đầu ra | `str` — chuỗi hash do PasswordHasher tạo. |
| 5. Logic | 1. Gọi `_password_hasher.hash(password)`. 2. Trả trực tiếp chuỗi hash Argon2id, chứa thông tin thuật toán, tham số, salt và digest theo định dạng thư viện. 3. Không tự kiểm tra chính sách mật khẩu, không bắt ngoại lệ hash, không thực hiện lưu trữ. |
| 6. Các thuộc tính | Sử dụng `_password_hasher` cấp module; không có biến cục bộ riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Băm mật khẩu mới bằng cấu hình Argon2id hiện hành. |

### `verify_password`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `verify_password` |
| 2. Phân loại | Function — Public, đồng bộ. |
| 3. Đầu vào | `password: str`; `hashed_password: str` — hash đã lưu; `algorithm: str \| None = None` — tên thuật toán tùy chọn. |
| 4. Đầu ra | `bool` — kết quả xác minh đối với các nhánh xử lý thông thường. |
| 5. Logic | 1. Tính `normalized_algorithm = algorithm.upper() if algorithm else None`. 2. Nếu thuộc `{"ARGON2", "ARGON2ID"}`, trả `_verify_argon2(password, hashed_password)`. 3. Nếu bằng `"BCRYPT"`, trả `_verify_bcrypt(password, hashed_password)`. 4. Nếu normalized_algorithm khác None nhưng không được hỗ trợ, trả False. 5. Nếu không chọn thuật toán, kiểm tra tiền tố `"$argon2"` rồi gọi `_verify_argon2`; nếu tiền tố thuộc `"$2a$"`, `"$2b$"`, `"$2y$"` thì gọi `_verify_bcrypt`. 6. Nếu không khớp nhánh nào, trả False. Không trim tên thuật toán, không tự thử thuật toán khác khi đã chọn một nhánh. |
| 6. Các thuộc tính | `normalized_algorithm: str \| None`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Xác minh mật khẩu với hash Argon2 hoặc bcrypt và duy trì tương thích credential cũ. |

### `needs_password_rehash`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `needs_password_rehash` |
| 2. Phân loại | Function — Public, đồng bộ. |
| 3. Đầu vào | `hashed_password: str`; `algorithm: str \| None = None`. Không nhận mật khẩu gốc. |
| 4. Đầu ra | `bool` — True nếu hash cần nâng cấp theo quy tắc module; False nếu helper Argon2 trả False. |
| 5. Logic | 1. Chuẩn hóa thuật toán bằng `.upper()` nếu truthy. 2. Nếu BCRYPT, trả True. 3. Nếu ARGON2 hoặc ARGON2ID, trả `_needs_argon2_rehash(hashed_password)`. 4. Nếu có thuật toán không được hỗ trợ, trả True. 5. Nếu không có thuật toán và hash không bắt đầu bằng `$argon2`, trả True. 6. Trường hợp còn lại gọi `_needs_argon2_rehash`. Không tạo hash mới hoặc xác minh mật khẩu. |
| 6. Các thuộc tính | `normalized_algorithm: str \| None`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Xác định nhu cầu nâng cấp credential sang cấu hình hash hiện hành. |

### `_needs_argon2_rehash`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_needs_argon2_rehash` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | `hashed_password: str` — hash cần so sánh tham số. |
| 4. Đầu ra | `bool` — kết quả `check_needs_rehash`; True khi gặp ngoại lệ được bắt. |
| 5. Logic | 1. Trong `try`, gọi `_password_hasher.check_needs_rehash(hashed_password)` và trả kết quả. 2. Nếu phát sinh `InvalidHashError` hoặc `TypeError`, trả True. 3. Các ngoại lệ khác không được bắt tại hàm này. Không xác minh mật khẩu. |
| 6. Các thuộc tính | Sử dụng `_password_hasher` cấp module. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Đối chiếu tham số hash Argon2 với cấu hình PasswordHasher hiện hành. |

### `_verify_argon2`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_verify_argon2` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | `password: str`; `hashed_password: str`. |
| 4. Đầu ra | `bool` — kết quả verify hoặc False đối với lỗi được bắt. |
| 5. Logic | 1. Trong `try`, gọi `_password_hasher.verify(hashed_password, password)` và trả kết quả. 2. Bắt `VerifyMismatchError`, `VerificationError`, `InvalidHashError` và trả False. 3. Không kiểm tra thêm loại Argon2, không tự rehash. Ngoại lệ ngoài danh sách không được bắt. |
| 6. Các thuộc tính | Sử dụng `_password_hasher` cấp module. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Xác minh mật khẩu với hash Argon2 bằng thư viện argon2-cffi. |

### `_verify_bcrypt`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_verify_bcrypt` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | `password: str`; `hashed_password: str`. |
| 4. Đầu ra | `bool` — kết quả bcrypt.checkpw hoặc False khi dữ liệu không đạt điều kiện. |
| 5. Logic | 1. Kiểm tra cả password và hash là `str`; nếu không, trả False. 2. Kiểm tra `_BCRYPT_HASH_PATTERN.fullmatch(hashed_password)`; nếu không khớp trả False. 3. Trong `try`, mã hóa password UTF-8 và hash ASCII; nếu `UnicodeEncodeError` trả False. 4. Nếu `len(password_bytes) > 72`, trả False, không cắt ngắn mật khẩu. 5. Trả `bcrypt.checkpw(password_bytes, hash_bytes)`; lời gọi này nằm ngoài try/except nên ngoại lệ của nó không được chuyển thành False bởi hàm. |
| 6. Các thuộc tính | `password_bytes: bytes`, `hash_bytes: bytes`; phụ thuộc `_BCRYPT_HASH_PATTERN`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Xác minh hash bcrypt cũ với kiểm tra định dạng và giới hạn 72 byte. |

### `_password_hasher`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_password_hasher` |
| 2. Phân loại | PasswordHasher instance — Internal. |
| 3. Đầu vào | `time_cost=3`, `memory_cost=64 * 1024`, `parallelism=1`. |
| 4. Đầu ra | Đối tượng PasswordHasher dùng chung. |
| 5. Logic | Khởi tạo khi import module; các helper gọi hash, verify và check_needs_rehash trên cùng đối tượng. Các tham số khác theo mặc định thư viện. |
| 6. Các thuộc tính | `time_cost=3`; `memory_cost=65536` KiB (64 MiB); `parallelism=1`. |
| 7. Các phương thức | Không áp dụng (không định nghĩa class trong module). |
| 8. Nhiệm vụ | Duy trì cấu hình Argon2id dùng chung. |

### `_BCRYPT_HASH_PATTERN`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_BCRYPT_HASH_PATTERN` |
| 2. Phân loại | Compiled regex (re.Pattern[str]) — Internal. |
| 3. Đầu vào | Biểu thức regex cố định. |
| 4. Đầu ra | Đối tượng regex đã biên dịch. |
| 5. Logic | Biên dịch khi import; `_verify_bcrypt` dùng fullmatch trước khi encode và checkpw. |
| 6. Các thuộc tính | `r"\$2[aby]\$(?:0[4-9]\|[12][0-9]\|3[01])\$[./A-Za-z0-9]{21}[.Oeu][./A-Za-z0-9]{30}[.CGKOSWaeimquy26]\Z"`. |
| 7. Các phương thức | Không áp dụng (không định nghĩa class trong module). |
| 8. Nhiệm vụ | Giới hạn hash bcrypt theo định dạng hỗ trợ. |

## Hợp đồng lựa chọn thuật toán

| Điều kiện | verify_password | needs_password_rehash |
| --- | --- | --- |
| ARGON2/ARGON2ID (không phân biệt hoa thường) | `_verify_argon2()` | `_needs_argon2_rehash()` |
| BCRYPT | `_verify_bcrypt()` | True |
| Tên khác không rỗng | False | True |
| None hoặc chuỗi rỗng; hash bắt đầu `$argon2` | `_verify_argon2()` | `_needs_argon2_rehash()` |
| None hoặc chuỗi rỗng; hash bắt đầu `$2a$`, `$2b$`, `$2y$` | `_verify_bcrypt()` | True |
| None hoặc chuỗi rỗng; tiền tố khác | False | True |

## Đối tượng phụ thuộc và hợp đồng sử dụng

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `PasswordHasher` | Class — argon2 | `hash()`, `verify()`, `check_needs_rehash()` | Băm, xác minh và kiểm tra tham số hash. |
| `InvalidHashError` | Class — exception | except | Hash không hợp lệ. |
| `VerificationError` | Class — exception | except | Lỗi xác minh Argon2. |
| `VerifyMismatchError` | Class — exception | except | Mật khẩu không khớp. |
| `bcrypt` | Module | `checkpw()` | Xác minh hash bcrypt. |
| `re` | Module | `compile()`; `Pattern.fullmatch()` | Kiểm tra cấu trúc hash. |
| `UnicodeEncodeError`, `TypeError` | Class — built-in exception | except | Xử lý các trường hợp lỗi cụ thể. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Khởi tạo | Import module → tạo PasswordHasher → biên dịch regex bcrypt. |
| Hash mới | `hash_password()` → `_password_hasher.hash()` → chuỗi hash. |
| Xác minh | `verify_password()` → chọn thuật toán hoặc tiền tố → `_verify_argon2()` hoặc `_verify_bcrypt()` → bool. |
| Kiểm tra nâng cấp | `needs_password_rehash()` → True cho bcrypt/không nhận diện hoặc `_needs_argon2_rehash()` → bool. |
| Nâng cấp hash | Module chỉ trả quyết định rehash; việc xác minh trước khi nâng cấp, gọi hash_password và lưu hash mới thuộc caller. |

## Nguồn mã tham chiếu

- Source: [`password.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/security/password.py).
- Commit: `22921db1d0e0a3e8cd4f40212c13c0fcef8434ba`.
- Blob SHA: `9e4379a03d24c111c56a85bd5c2a1bc1880fb4d1`.
