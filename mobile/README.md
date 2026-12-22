# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — `Setting` gom cấu hình `.env`, màu sắc, chuỗi hiển thị và URL server; `ServiceApi` cung cấp các HTTP method qua Dio.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ theo từng vai trò/tính năng.

## Thiết lập môi trường

Ứng dụng tải `.env` như asset trước khi khởi chạy. File chỉ nên chứa cấu hình công khai vì nội dung được đóng gói vào ứng dụng. Sao chép file mẫu để tạo cấu hình local:

```bash
cp .env.example .env
flutter pub get
flutter run
```

Trên Android Emulator dùng `http://10.0.2.2:8000`. Trên iOS Simulator dùng `http://localhost:8000`.

Alias `metalift` lấy base URL từ `API_BASE_URL`, mặc định trong file `.env` là `https://metalift.s2w.click`. Các path endpoint được ghép theo API contract. Website Meta Lift cũng dùng cùng server URL qua cấu hình môi trường frontend.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
