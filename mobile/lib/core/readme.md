# Mobile Core

## Setting

`Setting` gom cấu hình runtime từ `.env`, URL server, timeout cùng màu sắc và chuỗi giao diện. `main.dart` tải file `.env` trước khi tạo `Setting` và cung cấp instance qua `settingProvider`.

Các trường môi trường bắt buộc gồm `APP_ENV`, `API_BASE_URL`, `CONNECT_TIMEOUT_MS` và `RECEIVE_TIMEOUT_MS`. Alias server ban đầu là `metalift`, được ánh xạ tới `API_BASE_URL`.

`.env` được đóng gói trong ứng dụng. Chỉ đặt cấu hình công khai trong file này, không lưu secret hoặc token.

## ServiceApi

Feature lấy `serviceApiProvider` qua Riverpod. Mỗi alias server trong `Setting.servers` có một Dio client riêng. Tất cả method trả `response.data` và để `DioException` được chuyển tiếp cho caller.

```dart
final serviceApi = ref.read(serviceApiProvider);
final data = await serviceApi.get(
  server: 'metalift',
  path: '/api/v1/guest/projects',
  queryParameters: {'page': 1},
);
```

`post`, `put`, `patch` và `delete` nhận thêm `data` tùy theo request. Mọi method hỗ trợ `queryParameters` và `headers` khi endpoint cần.
