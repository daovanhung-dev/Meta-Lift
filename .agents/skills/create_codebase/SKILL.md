
---
name: build-codebase
description: Đọc tài liệu kiến trúc và khởi tạo codebase nền tảng đúng cấu trúc, công nghệ và tiêu chuẩn của dự án.
---
# BUILD CODEBASE

## 1. Context

- Đọc `AGENTS.md` tại repository root.
- Đọc `architechture/init.md` và các tài liệu kiến trúc thuộc phạm vi cần khởi tạo.
- Nạp Rules và Workflows liên quan nếu được khai báo.

## 2. Workflow

1. Phân tích kiến trúc: công nghệ, cấu trúc thư mục, trách nhiệm, quan hệ phụ thuộc và các interface được quy định.
2. Kiểm tra codebase hiện tại, xác định thành phần cần tạo hoặc bổ sung; giữ nguyên mã nguồn hợp lệ.
3. Khởi tạo cấu trúc thư mục, dependencies, cấu hình môi trường và công cụ phát triển.
4. Triển khai các thành phần nền tảng theo thứ tự phụ thuộc; tích hợp entry point, cấu hình, database, security, middleware, response và routing nếu kiến trúc yêu cầu.
5. Thiết lập kiểm thử, tài liệu khởi chạy và cấu hình đóng gói theo kiến trúc.
6. Cài đặt dependencies, kiểm tra import, lint, format, type checking, chạy test và thử khởi động ứng dụng. Sửa lỗi và kiểm tra lại.

## 3. Rules

- Lấy tài liệu kiến trúc làm nguồn chuẩn; không tự ý thay đổi công nghệ, cấu trúc, interface hoặc trách nhiệm của thành phần.
- Chỉ triển khai codebase nền tảng; không tự suy diễn nghiệp vụ, API, schema hoặc dịch vụ ngoài yêu cầu.
- Không tạo code giả để vượt qua kiểm thử; không hardcode thông tin nhạy cảm hoặc ghi đè thay đổi hiện có.
- Nếu context thiếu hoặc mâu thuẫn, tiếp tục phần không bị ảnh hưởng và ghi nhận blocker; không tự quyết định thay đổi kiến trúc.
- Thực thi trực tiếp trên repository; không diễn giải dài dòng trong quá trình làm việc.

## 4. Definition of Done

- [ ] Cấu trúc và mã nguồn tuân thủ kiến trúc.
- [ ] Các thành phần nền tảng được triển khai và tích hợp.
- [ ] Dependencies và cấu hình khởi chạy đầy đủ.
- [ ] Các kiểm tra bắt buộc thành công; blocker chưa xử lý được ghi rõ.
- [ ] Ứng dụng khởi động được trong môi trường kiểm thử.

Chỉ báo cáo ngắn gọn kết quả, trạng thái kiểm tra và blocker (nếu có). Không xác nhận hoàn thành khi chưa đạt các điều kiện bắt buộc.
