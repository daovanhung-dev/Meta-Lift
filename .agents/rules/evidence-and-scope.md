# Bằng chứng và phạm vi

- Nói rõ kết quả đến từ BD, thiết kế logic, API contract hay DDL; không gọi tài liệu thiết kế là tính năng đã triển khai.
- Chỉ khẳng định hành vi runtime, triển khai, tích hợp, bảo mật vận hành hoặc QA trực quan khi có bằng chứng tương ứng.
- Trước khi chỉnh sửa, xem `git status` và giữ nguyên thay đổi ngoài phạm vi.
- Không sửa BD hoặc sơ đồ V1.0 chỉ để làm cho một tài liệu khác nhất quán; cập nhật các artifact thuộc phạm vi yêu cầu và nêu sai lệch cần xử lý.
- Giữ ID nghiệp vụ, tên endpoint và thuật ngữ miền nhất quán giữa catalog, schema, ví dụ và bảng truy vết.
- Không chạy lệnh tạo lại hoặc ghi hồ sơ kiểm định trước khi đọc hướng dẫn công cụ và xác định chính xác file đầu ra.
