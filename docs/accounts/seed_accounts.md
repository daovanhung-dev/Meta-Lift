# Account seed Meta Lift

Bộ seed dành cho môi trường dev/test trên dev3. Khi chạy, script sao lưu database `metalift`, yêu cầu xác nhận reset, xóa toàn bộ dữ liệu hiện có trong schema ứng dụng rồi tạo lại bốn account. Schema, migration và media volume được giữ nguyên.

| Username | Role backend | Tên hiển thị | Mật khẩu |
|---|---|---|---|
| `admin` | `ADMIN` | Quản trị viên | `12345678data_seed` |
| `sale` | `SALE` | Nhân viên Sale | `12345678data_seed` |
| `engineer` | `TECHNICIAN` | Nhân viên kỹ thuật | `12345678data_seed` |
| `guest` | `CUSTOMER` | Khách hàng | `12345678data_seed` |

Backend lưu role khách là `CUSTOMER`; `GUEST` không phải role được hỗ trợ.

## Chạy từ máy quản trị

```bash
bash infra/seed_accounts_remote.sh
```

Có thể truyền SSH target và thư mục triển khai khác:

```bash
bash infra/seed_accounts_remote.sh dev3@100.86.86.86 /home/dev3/deploy/metalift
```

Mặc định script dùng thông tin SSH/sudo trong `~/.config/metalift/dev3.sudo`. Có thể đặt `METALIFT_DEV3_PASSWORD_FILE` để dùng đường dẫn khác. Script hiển thị phạm vi xóa dữ liệu và yêu cầu nhập chính xác `RESET metalift` trước khi tạo backup và reset.

Backup PostgreSQL custom-format được giữ trên dev3 tại `/home/dev3/backups/metalift/metalift-seed-reset-<UTC timestamp>.dump`, với thư mục quyền `0700` và file quyền `0600`. Nếu seed lỗi, backup vẫn còn để khôi phục. Script không xóa media volume.

**Các mật khẩu trong tài liệu này là thông tin seed dùng chung cho dev/test.**
