# Tài khoản demo Meta Lift

Ngày tạo/cập nhật: 25-12-2026  
Môi trường: production demo tại `https://metalift.s2w.click`  
Các tài khoản dưới đây được tạo với tiền tố `DEMO` cho mục đích trình diễn và được giữ lại trên server.

| Tài khoản | Vai trò | ID | Tên hiển thị | Điện thoại | Trạng thái / phạm vi |
|---|---|---|---|---|---|
| `admin` | ADMIN | `67fa7e73-85ae-4b77-bb54-a45adf641e8f` | Quản trị viên | — | Hoạt động, phạm vi GLOBAL |
| `DEMO_SALE` | SALE | `0fc3b13b-c1f5-4fe5-a583-2f1244ff61bf` | DEMO Sale - trình diễn | — | Hoạt động; dùng tạo lead, ghi nhận tương tác, ký và bàn giao dự án |
| `DEMO_TECH` | TECHNICIAN | `7e2e7393-8c1e-4fb4-b586-b2d2074fe5e1` | DEMO Kỹ thuật - trình diễn | `+84900000002` | Hoạt động; được phân công dự án demo để kiểm tra màn kỹ thuật và liên hệ khách |
| `DEMO_CUSTOMER` | CUSTOMER | `fa673f6f-2716-4b94-a84d-827709e70a87` | DEMO Khách hàng - trình diễn | `+84900000001` | Hoạt động; đã seed trạng thái xác minh điện thoại và liên kết với dự án demo |

## Dữ liệu demo được giữ lại

- Lead demo: `fc253dd5-c405-4779-9f82-fd6f297c4040`.
- Yêu cầu ký hợp đồng: `3c76469b-cde1-4ea6-9dc5-4a9b6cf3f345`.
- Hồ sơ ký: `fdec0bf6-cc0f-49be-9f98-36f3a2120cbb`.
- Dự án demo: `7c1650df-db9b-4feb-a180-b03b1a541cea`.
- Yêu cầu bàn giao cho Admin: `49eaf852-9615-41cc-a5fa-b91f09158a7d`.
- Phân công kỹ thuật đang hiệu lực: `f8319e1c-42a0-4382-81a0-aa07a96d2dfb`.

## Thông tin mật khẩu

Tài liệu này không lưu mật khẩu dạng rõ để tránh đưa bí mật đăng nhập vào Git. Mật khẩu admin là giá trị người dùng đã chỉ định trong trao đổi triển khai. Mật khẩu các tài khoản `DEMO_*` được đặt riêng trên server và không dùng chung mật khẩu admin; liên hệ người quản trị demo để nhận chúng qua kênh riêng.

`DEMO_CUSTOMER` được đánh dấu đã xác minh trực tiếp để vượt qua bước OTP khi kiểm thử các màn khách hàng. OTP SMS thật chưa được cấu hình hoặc kiểm thử.
