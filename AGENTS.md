# Meta Lift — hướng dẫn cho agent

## Quy trình bắt buộc cho mọi task

Đọc và áp dụng [workflow dự án](.agents/workflows/project-workflow.md) theo thứ tự sau.

1. Kiểm tra `git status --short --branch`, giữ nguyên thay đổi có sẵn và đọc [BD](docs/bd/0.bd.md) để xác định luồng nghiệp vụ.
2. Kiểm tra server qua `ssh dev3@100.86.86.86` và báo tình trạng các dịch vụ. Người dùng đã cho phép Agent chủ động dùng mật khẩu được cấp để đăng nhập và chạy sudo cho mọi thao tác trên dev3 mà không cần xin lại quyền từng lần.
3. Phân loại task theo `coding`, `fixbug`, `docs`, `test` hoặc `deploy`.
4. Xác nhận phạm vi, tiêu chí nghiệm thu và đọc quy tắc liên quan trong [bản đồ context](.agents/INDEX.md).
5. Thực hiện, rà soát local và tự động cập nhật các dịch vụ bị ảnh hưởng trên dev3 theo source mới nhất của task.
6. Kiểm thử sau triển khai. Dùng điện thoại thật nếu có khi sửa app và Firefox có giao diện khi sửa web. Sửa lỗi trong phạm vi và kiểm thử lại.
7. Bàn giao theo tiêu chuẩn sản phẩm chính thức, nêu rõ kết quả thực tế và phần chưa xác minh.
