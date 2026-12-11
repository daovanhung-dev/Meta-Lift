# Quy tắc phát triển Backend

## Hằng số và Settings

- Khai báo các hằng số cố định, không nhạy cảm và dùng chung trong `SettingsConstants` tại `backend/app/core/config.py`; truy cập chúng qua một đối tượng `Settings` bằng cú pháp `settings.constants.<tên>`.
- Giữ đối tượng constants bất biến và không nạp các giá trị này từ biến môi trường.
- Không khai báo lại hằng số dùng chung ở cấp module hoặc import hằng số từ module khác. Hàm/phương thức cần các giá trị này phải nhận hoặc lấy một đối tượng `Settings`; trong request FastAPI, dùng Settings gắn với ứng dụng.

## Comment cho class và hàm

- Mọi class, hàm, phương thức, hàm lồng và fixture trong `backend/app` và `backend/tests` phải có comment `#` bằng tiếng Việt ngay trước định nghĩa; nếu có decorator, đặt comment ngay trước decorator đầu tiên.
- Comment phải mô tả tường minh trách nhiệm hoặc kết quả của định nghĩa, không chỉ lặp lại tên class/hàm.
- Docstring không thay thế cho comment `#` theo quy tắc này.
