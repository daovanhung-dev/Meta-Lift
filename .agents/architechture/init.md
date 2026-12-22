# ARCHITECTURE CONTEXT

## 1. Context References

| Context                                                 | Phạm vi                                                                     |
| ------------------------------------------------------- | ---------------------------------------------------------------------------- |
| [backend/architech.md](./backend/architech.md)           | Kiến trúc tổng thể, cấu trúc thư mục, quy tắc phát triển Backend. |
| [backend/core_architech.md](./backend/core_architech.md) | Kiến trúc Core, cấu hình, response, database và security.               |
| [backend/api_architech.md](./backend/api_architech.md)   | Cấu trúc, trách nhiệm và luồng xử lý của mỗi API.                  |

## 2. Context Loading

- Đọc `backend/architech.md` trước khi thực hiện tác vụ Backend.
- Đọc `backend/core_architech.md` khi tác vụ liên quan đến Core hoặc sử dụng các phương thức Core.							
- Đọc `backend/api_architech.md` khi xây dựng hoặc chỉnh sửa API; đọc thêm phần Core liên quan.
- Chỉ nạp context cần thiết cho tác vụ hiện tại.

## 3. Rules

- Tuân thủ kiến trúc và quy tắc trong các context được tham chiếu.
- Không tự ý thay đổi kiến trúc, trách nhiệm hoặc cấu trúc thư mục đã quy định.
- Nếu context thiếu hoặc mâu thuẫn, ghi nhận và yêu cầu làm rõ trước khi thay đổi kiến trúc.
- Không sao chép nội dung các context vào `init.md`.

## 4. Server API dùng chung

- API server production của Meta Lift có base URL `https://metalift.s2w.click`.
- Ứng dụng mobile và website dùng base URL này để gọi API. Các endpoint nghiệp vụ được khai báo trong `docs/lists/apis/` và dùng prefix `/api/v1`.
- Swagger/OpenAPI được phục vụ tại `/docs`; health check tại `/health/live` và `/health/ready`.
- Client đọc base URL từ cấu hình build hoặc runtime. Khi phát triển local, cấu hình có thể trỏ tới backend local thay cho server production.
