# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — Cấu hình runtime (`AppConfig`), hằng số (`ML-*`), networking (`Dio`, envelope `ApiEnvelope`, `X-Trace-Id`, `Idempotency-Key`), secure token storage và logger an toàn.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ theo từng vai trò/tính năng.

## Thiết lập môi trường

Sao chép `.env.example` nếu dùng `--dart-define-from-file` hoặc truyền trực tiếp `--dart-define`:

```bash
flutter pub get
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

> Lưu ý: Trên Android Emulator dùng `http://10.0.2.2:8000`; trên iOS Simulator dùng `http://localhost:8000`.

Khi chạy ứng dụng với API production, đặt `API_BASE_URL` thành `https://metalift.s2w.click`. Đây là base URL của API server, các đường dẫn endpoint được ghép theo API contract. Website Meta Lift cũng dùng cùng server URL qua cấu hình môi trường frontend.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
