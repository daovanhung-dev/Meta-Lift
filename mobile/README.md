# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — Cấu hình runtime (`AppConfig`), HTTP service/API envelope, lưu Access/Refresh Token bằng secure storage, SQLite cục bộ có version schema, hằng số và logger an toàn.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ theo MVVM, gồm Model, View, ViewModel và Repository.

## MVVM theo từng tính năng

- Model: dữ liệu đầu vào, dữ liệu nghiệp vụ và kết quả API trong `data/`.
- View: file `*_screen.dart` trong `presentation/`, phụ trách hiển thị và nhận thao tác.
- ViewModel: file `*_view_model.dart` trong `presentation/`, dùng Riverpod quản lý state và gọi repository.
- Repository/Gateway: truy xuất dữ liệu qua `ApiService` hoặc SQLite trong `data/`.

Luồng dữ liệu: View → ViewModel → Repository → ApiService → Backend. Kết quả quay về Repository → ViewModel cập nhật state → View tự vẽ lại.

## Thiết lập môi trường

Sao chép `.env.example` nếu dùng `--dart-define-from-file` hoặc truyền trực tiếp `--dart-define`:

```bash
flutter pub get
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

> Lưu ý: Trên Android Emulator dùng `http://10.0.2.2:8000`; trên iOS Simulator dùng `http://localhost:8000`.
> Mặc định `.env.example` trỏ đến `https://metalift.s2w.click`; server cần cấu hình TLS và reverse proxy API hợp lệ trước khi gọi được.

## API và dữ liệu cục bộ

Mỗi file đảm nhận một phần của luồng xử lý để có thể đọc và debug theo thứ tự.

| File trong `lib/` | Trách nhiệm |
| --- | --- |
| `main.dart` | Khởi tạo cấu hình, SQLite và mở ứng dụng. |
| `core/config/app_config.dart` | Domain `https://metalift.s2w.click`, môi trường và timeout. |
| `core/network/api_service.dart` | Điểm gọi API chung, chuẩn hóa đường dẫn, gửi HTTP request qua Dio và chuyển phản hồi tới ApiResponseHandler. |
| `core/network/dio_provider.dart` | Khởi tạo Dio và đăng ký interceptor. |
| `core/network/interceptors/request_headers_interceptor.dart` | Gắn header, Trace ID, Idempotency Key và Bearer Access Token. |
| `core/network/api_response_handler.dart` | Xử lý response HTTP và lỗi kết nối. |
| `core/network/api_response.dart` | Model JSON `ApiEnvelope`, lỗi chi tiết và phân trang. |
| `core/network/api_exception.dart` | Kiểu lỗi chung cho UI và repository. |
| `core/storage/auth_tokens.dart` | Model và kiểm tra cặp Access Token/Refresh Token. |
| `core/storage/token_service.dart` | Nhận response xác thực, kiểm tra và lưu cặp token. |
| `core/storage/token_storage.dart` | Đọc, ghi và xóa token bằng secure storage. |
| `core/database/app_database.dart` | Mở SQLite, cung cấp kết nối chung cho repository. |
| `core/database/database_schema.dart` | Tên database, phiên bản schema và SQL tạo bảng. |

### Luồng gọi API

`LoginScreen` → `HealthViewModel.check()` → `HealthRepository.check()` → `ApiService.get()` → `ApiService._send()` → `Dio` → `RequestHeadersInterceptor.onRequest()` → server → `ApiResponseHandler.parseSuccessResponse()` → `ApiEnvelope` → `ApiService` → repository → ViewModel cập nhật state → View.

Khi đọc code, mở `features/auth/presentation/login_screen.dart`, tìm lời gọi `healthViewModel.check()`. Sau đó mở `features/health/presentation/health_view_model.dart`, đọc `check()` rồi theo lời gọi sang `features/health/data/health_repository.dart`. Các bước xử lý trong `ApiService._send()` và interceptor được viết theo thứ tự gửi request và nhận response.

### Luồng nhận token

Khi backend trả response login hoặc refresh thành công, repository xác thực truyền `ApiEnvelope<Map<String, dynamic>>` vào `TokenService.receiveTokens(response)`. Hàm kiểm tra `data.accessToken` và `data.refreshToken`, rồi lưu vào `TokenStorage`. Request tiếp theo đọc Access Token từ kho này qua interceptor. Khi cần làm mới phiên, repository xác thực đọc Refresh Token để gửi tới endpoint refresh và có thể sử dụng lại `receiveTokens()` với response mới. Khi đăng xuất, gọi `TokenStorage.clearTokens()` để xóa phiên cục bộ.

Hợp đồng endpoint login, refresh và logout còn chờ backend; `AuthGateway` hiện trả trạng thái pending. Token model đang dùng tên trường camelCase theo thiết kế app và sẽ được đối chiếu với contract xác thực khi có.

### Luồng SQLite

`main()` → `AppDatabase.open()` → `DatabaseSchema.create()` khi mở lần đầu → `appDatabaseProvider` cung cấp kết nối cho repository. File `metalift_local.db` nằm trong thư mục database của app trên Android/iOS. Schema v1 có bảng `app_metadata` dùng cho trạng thái cục bộ. Khi thêm bảng ở phiên bản sau, tăng `DatabaseSchema.version` và bổ sung `onUpgrade` trong `AppDatabase`. Token được lưu trong secure storage.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
