# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — Cấu hình runtime (`AppConfig`), HTTP service/API envelope, lưu Access/Refresh Token bằng secure storage, SQLite cục bộ có version schema, hằng số và logger an toàn.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ theo MVVM, gồm Model, View, ViewModel và Repository.

## MVVM theo từng tính năng

- Model: dữ liệu đầu vào, dữ liệu nghiệp vụ và kết quả API trong `data/*_model.dart`, gồm `auth/data/login_model.dart` và `health/data/health_model.dart`. State giao diện nằm cùng ViewModel tương ứng.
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
<<<<<<< HEAD
| `core/network/api_service.dart` | Điểm gọi API chung, chuẩn hóa đường dẫn, gửi HTTP request qua Dio và chuyển phản hồi tới ApiResponseHandler. |
=======
| `core/network/api_service.dart` | Điểm gọi API chung, định nghĩa GET/POST/PUT/PATCH/DELETE và chuẩn hóa đường dẫn. |
| `core/network/api_client.dart` | Thực hiện HTTP request và chuyển response hoặc lỗi đến ApiResponseHandler. |
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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

<<<<<<< HEAD
`LoginScreen` → `HealthViewModel.check()` → `HealthRepository.check()` → `ApiService.get()` → `ApiService._send()` → `Dio` → `RequestHeadersInterceptor.onRequest()` → server → `ApiResponseHandler.parseSuccessResponse()` → `ApiEnvelope` → `ApiService` → repository → ViewModel cập nhật state → View.

Khi đọc code, mở `features/auth/presentation/login_screen.dart`, tìm lời gọi `healthViewModel.check()`. Sau đó mở `features/health/presentation/health_view_model.dart`, đọc `check()` rồi theo lời gọi sang `features/health/data/health_repository.dart`. Các bước xử lý trong `ApiService._send()` và interceptor được viết theo thứ tự gửi request và nhận response.

### Feature đăng nhập (MVVM)

| File | Nhiệm vụ |
| --- | --- |
| `features/auth/presentation/login_screen.dart` | Nhập tài khoản, mật khẩu, hiển thị loading, kết quả và phiên đăng nhập. |
| `features/auth/data/login_model.dart` | Model `LoginRequest`, `LoginResponse` và các kết quả thành công/lỗi/chờ cấu hình. |
| `features/auth/presentation/login_view_model.dart` | Xử lý thao tác đăng nhập, gọi gateway, cập nhật state và kết thúc phiên cục bộ. |
| `features/auth/data/auth_gateway.dart` | Repository xác thực, gửi POST qua ApiService và lưu token từ response. |
| `core/storage/auth_tokens.dart` | Model cặp token do API xác thực trả về. |
| `core/storage/token_service.dart` | Kiểm tra đủ cặp token và quản lý việc lưu/xóa phiên. |
| `core/storage/token_storage.dart` | Đọc và ghi phiên vào secure storage của thiết bị. |

Luồng chạy khi đã cấu hình endpoint:

`LoginScreen._handleSubmit()` → `LoginRequest` → `LoginViewModel.submit()` → `AuthGateway.signIn()` → `ApiService.post()` → interceptor → backend → `ApiResponseHandler` → `AuthGateway` → `TokenService.receiveTokens()` → `TokenStorage.saveTokens()` → `LoginSuccess` → ViewModel cập nhật state → View hiển thị phiên.

API đăng nhập công khai không gửi Access Token cũ. Gateway chỉ báo đăng nhập thành công sau khi nhận đủ và lưu được cả Access Token, Refresh Token. Token được lưu cùng một session trong secure storage. Các API được bảo vệ sau đó lấy Access Token từ kho này. Mật khẩu chỉ được truyền trong request và không được lưu trong session.

**Cấu hình endpoint.** `AUTH_LOGIN_PATH` mặc định để trống trong `.env.example` vì backend chưa có hợp đồng login đã xác nhận. Khi không có endpoint, gateway trả trạng thái chờ tích hợp. Khi có contract, điền path chính thức, ví dụ giả định dưới đây:

```bash
flutter run --dart-define=API_BASE_URL=https://metalift.s2w.click --dart-define=AUTH_LOGIN_PATH=/api/v1/auth/login
```

Tên endpoint trên chỉ là ví dụ. JSON request dự kiến gồm `identifier`, `password`; response dùng envelope chung và `data.accessToken`, `data.refreshToken`. Các tên trường phải được đối chiếu với contract backend. UI hiển thị kết quả thành công hoặc lỗi và cho phép xóa phiên trên thiết bị. Endpoint refresh, khôi phục/kiểm tra phiên khi mở lại app, thu hồi phiên trên server và màn hình chính theo role sẽ nối vào khi có hợp đồng tương ứng.
=======
`HealthRepository.checkLiveness()` → `ApiService.get()` → `ApiClient.get()` → `ApiClient._send()` → `Dio` → `RequestHeadersInterceptor.onRequest()` → server → `ApiResponseHandler.parseSuccessResponse()` → `ApiEnvelope` → repository và màn hình.

### Luồng nhận token

Khi backend trả response login hoặc refresh thành công, repository xác thực truyền `ApiEnvelope<Map<String, dynamic>>` vào `TokenService.receiveTokens(response)`. Hàm kiểm tra `data.accessToken` và `data.refreshToken`, rồi lưu vào `TokenStorage`. Request tiếp theo đọc Access Token từ kho này qua interceptor. Khi cần làm mới phiên, repository xác thực đọc Refresh Token để gửi tới endpoint refresh và có thể sử dụng lại `receiveTokens()` với response mới. Khi đăng xuất, gọi `TokenStorage.clearTokens()` để xóa phiên cục bộ.

Hợp đồng endpoint login, refresh và logout còn chờ backend; `AuthGateway` hiện trả trạng thái pending. Token model đang dùng tên trường camelCase theo thiết kế app và sẽ được đối chiếu với contract xác thực khi có.
>>>>>>> 44f67b6 (feat(mobile): build app codebase)

### Luồng SQLite

`main()` → `AppDatabase.open()` → `DatabaseSchema.create()` khi mở lần đầu → `appDatabaseProvider` cung cấp kết nối cho repository. File `metalift_local.db` nằm trong thư mục database của app trên Android/iOS. Schema v1 có bảng `app_metadata` dùng cho trạng thái cục bộ. Khi thêm bảng ở phiên bản sau, tăng `DatabaseSchema.version` và bổ sung `onUpgrade` trong `AppDatabase`. Token được lưu trong secure storage.

Khi chạy ứng dụng với API production, đặt `API_BASE_URL` thành `https://metalift.s2w.click`. Đây là base URL của API server, các đường dẫn endpoint được ghép theo API contract. Website Meta Lift cũng dùng cùng server URL qua cấu hình môi trường frontend.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
