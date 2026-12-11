# VERIFICATION_REPORT — API Detail Design AD02

## Phạm vi

Kiểm tra cấu trúc và nội dung tĩnh của gói DD AD02. Không gọi endpoint, không chạy ứng dụng, không xác nhận runtime hoặc production. Không chạy generator hay validator Draw.io vì chúng không kiểm định DD API.

## Fingerprint

Aggregate được tính bằng SHA-256 trên chuỗi UTF-8 gồm các dòng đã sắp xếp theo đường dẫn tương đối: path, byte NUL, SHA-256 nội dung file, newline.

| Hạng mục | SHA-256 | Phạm vi |
|---|---|---|
| Template fingerprint | ef4e457d840129719d47303e4cd326ac4637e65f02f27b44ec91f9e925bb402f | 8 file Markdown template |
| DD package fingerprint | 98c0ea490464256679bd3d07e7d214f57914ab5e67358fe8ee1febfe79b27043 | 8 sheet AD02 và PLAN_RESULT.md; loại trừ report hiện tại để tránh vòng lặp digest |

### SHA-256 từng file template

| File | SHA-256 |
|---|---|
| 00_Cover.md | fd5f568c5329d3069fbaff617a6f4ed3b5ffaf050e042c95b7c9100a05f79e63 |
| 01_Lich_su.md | d1cec6573433a9551812bf47552f8a44d7c533d790341941047c410e1d57771e |
| 02_Overview.md | c2879c2f0e007395558dfee4167484786c5aadb3fdd63ab135ca111e7c5f8aa6 |
| 03_Request.md | 37aaa1e9d7f3e83329e81ab38d922c9dff959284d5b7b3ae353878798dd4b7aa |
| 04_Response.md | 5bcb43ba5eb487302dd5d5efde4383b9f452f9fed2149f55315d64ff78a19ab8 |
| 05_Data_Mapping.md | 11bc77bc0522d3af27b9499114991c8819046ac32bde5c1efdc841be088dcc5b |
| 06_Error.md | e0160ea07fdbc74f2cafebd6ed3b21e60029662d28d67f5f6a0b4d95ba72be9b |
| 07_table.md | 4c9a0e037872333210aaf44ba9fbf00a0e63343a69d55250e537d2c3c5e2d356 |

## Kết quả kiểm tra

| Check | Kết quả | Bằng chứng |
|---|---|---|
| Đủ 8 file theo thứ tự template | PASS | Có 00_Cover.md đến 07_table.md, đúng thứ tự; hai report nằm trong cùng folder API |
| Front matter và trạng thái Draft | PASS | Cả 8 sheet có title, order 0–7, dd_id AD02, source_sheet và Draft — Needs Confirmation |
| Markdown table | PASS | Kiểm tra tĩnh số cột nhất quán trong tất cả bảng của 8 sheet và 2 report |
| Code fence | PASS | Fences đóng đủ; JSON và SQL examples dùng fence tương ứng |
| JSON ví dụ parse được | PASS | Hai block JSON trong 04_Response.md parse thành công |
| Relative links | PASS | Các link Markdown cục bộ trong 8 sheet và report resolve tới file/thư mục hiện có |
| Business code trong core catalog | PASS | `ML-COM-000`, `ML-AUTH-001`–004, `ML-REQ-004`/010/011 và `ML-SYS-001`/002 đều tồn tại trong business_codes.md |
| Response fields truy vết về Data Mapping | PASS | Envelope, lỗi và 7 field `AdminOverview` có source step hoặc gap `SOURCE_REQUIRED` |
| One-row-per-item | PASS | Mỗi request header, response field, query column và error case có hàng riêng; mỗi điều kiện được ghi riêng |
| Placeholder | PASS | Không còn placeholder template; `<accessToken>` trong ví dụ request được giải thích là token do luồng xác thực cấp |
| Read-only và không có mutation mapping | PASS | 05_Data_Mapping.md và 07_table.md ghi rõ không insert/update/delete |
| Gap nguồn được giữ rõ | PASS | Bốn counter được đánh dấu `SOURCE_REQUIRED`; hai phép đếm suy diễn được đánh dấu `DERIVED` |
| Không tạo mã lỗi mới | PASS | Không cần BUSINESS_CODE_DELTA.md |
| Câu hỏi mở | `N/A` | Không có câu hỏi BLOCKING theo lựa chọn tạo draft và ghi gap; không tạo OPEN_QUESTIONS.md |
| Whitespace | PASS | Quét trailing whitespace trên file mới không phát hiện; git diff --check trả về rỗng cho phần tracked |
| ZIP đầu ra | PASS | Không tạo ZIP |
| Git scope | PASS | Giữ nguyên thay đổi có sẵn trong skill và các file AD01/root reports; chỉ thêm folder AD02 trong docs/dd |

## Coverage và giới hạn nguồn

- Đã dùng đủ 8 sheet logic của template Markdown và giữ thứ tự file.
- Contract API Admin v1.2 là nguồn trực tiếp cho endpoint, `GLOBAL` scope, response fields và ví dụ.
- Sơ đồ V1.1 là ứng viên rà soát; DDL là ứng viên chưa áp dụng.
- Chỉ `pendingProjectRequests` và `waitingAIInstructionRequests` có phép đếm vật lý ứng viên, đều được giữ là `DERIVED`.
- `pendingContractRequests`, `pendingScheduleChangeRequests`, `pendingLocationReviews` và `unreadNotifications` vẫn thiếu nguồn/trạng thái vật lý.
- docs/lists/core/requests.md có dòng Nullable bị cắt trong checkout; `GET` AD02 không có body nên dòng đó không được dùng hoặc sửa.

## Lỗi nguồn được giữ và lỗi phát sinh

- Lỗi nguồn Nullable trong requests.md được ghi nhận nhưng giữ nguyên ngoài phạm vi.
- Không phát hiện lỗi Markdown, JSON, link hoặc mã lỗi mới trong các kiểm tra tĩnh phía trên.
- Các kiểm tra cấu trúc không xác nhận endpoint tồn tại, truy vấn chạy được, render giao diện hoặc nghiệp vụ đã được phê duyệt.
