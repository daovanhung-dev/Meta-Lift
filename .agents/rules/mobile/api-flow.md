# Luồng API và dữ liệu Mobile

## Gửi và nhận dữ liệu server

- Chỉ khai báo endpoint đã được triển khai và đăng ký trong backend router hiện tại; API mới chỉ được thêm sau khi backend có route thực tế.
- Endpoint constants được khai báo tập trung trong `mobile/lib/core/constants/meta_lift_api.dart` và truy cập qua instance `Setting` dùng chung.
- Mỗi endpoint đã triển khai có một file Dart trong `mobile/lib/services/metalift_backend/`; file đó chỉ dựng request, gửi qua `ServiceApi` và trả response data RAW.
- Service không parse envelope, đổi model nghiệp vụ, hiển thị thông báo hoặc truy cập SQLite.
- Controller của feature gọi API service, xử lý data RAW, điều phối query local nếu cần và phát dữ liệu/trạng thái đã xử lý cho screen.
- Screen chỉ thu input, gọi controller và render state/data; không gọi API service trực tiếp và không parse response server.
- Luồng dữ liệu server: `services/metalift_backend` → controller tính năng → screen.

## Gửi dữ liệu xuống SQLite

- Screen gửi thao tác người dùng cho controller; controller gọi file query tương ứng trong `mobile/lib/core/query_database/`.
- Thao tác nền hoặc thao tác phiên không cần screen vẫn đi qua controller/session coordinator rồi tới query theo bảng.
- Screen và API service không gọi `AppDatabase` hoặc query SQLite trực tiếp.
- Luồng dữ liệu SQLite: screen khi có thao tác giao diện → controller → `core/query_database`; tác vụ nền → controller/session coordinator → `core/query_database`.
