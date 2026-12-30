# Mobile Core

## Setting

`Setting` gom cấu hình runtime từ `.env`, URL server, timeout, endpoint Meta Lift, màu sắc và chuỗi giao diện. `main.dart` tải file `.env` trước khi tạo duy nhất một `Setting`; composition root truyền instance này qua constructor tới các dependency và feature.

Các trường môi trường bắt buộc gồm `APP_ENV`, `API_BASE_URL`, `CONNECT_TIMEOUT_MS` và `RECEIVE_TIMEOUT_MS`. Alias server ban đầu là `metalift`, được ánh xạ tới `API_BASE_URL`.

`.env` được đóng gói trong ứng dụng. Chỉ đặt cấu hình công khai trong file này, không lưu secret hoặc token.

`MetaLiftApi` chỉ khai báo các endpoint đã được triển khai trong backend cùng hai health check; feature truy cập qua `setting.metaLiftApi` thay vì tự ghi path.

## ServiceApi và API endpoint

`ServiceApi` gửi HTTP qua Dio và trả `response.data` RAW. Endpoint có một file riêng trong `services/metalift_backend/`; endpoint dùng transport không gắn phiên cho auth login/refresh và transport có phiên cho các request cần bearer token.

Controller gọi endpoint service, xử lý RAW response và gửi state/data đã chuẩn hóa lên screen. Screen không parse response server.

Các method `get`, `post`, `put`, `patch`, `delete` và `request` hỗ trợ body, query parameters và headers theo endpoint contract. `DioException` được chuyển tiếp để controller xử lý.

## SQLite token session

`AppDatabase` mở `metalift.db` trong sandbox Android/iOS và cung cấp CRUD tổng quát `insert`, `query`, `update`, `delete`. Web chỉ được chạy ở `APP_ENV=test`; token dùng bộ nhớ tạm để kiểm thử UI với backend QA và không được lưu bền hoặc dùng cho release. Composition root quản lý vòng đời và truyền database qua constructor. DDL khởi tạo được gom trong `constants/schema_database.dart`; các thao tác theo bảng nằm trong `query_database/`, mỗi bảng một file.

`query_database/auth.dart` quản lý bảng `auth_tokens`, chỉ lưu một cặp access/refresh token hiện tại. LoginController dùng `AuthTokensQuery` để lưu, đọc và xóa phiên; không ghi password vào SQLite.

Login lưu cặp token khi người dùng bật **Ghi nhớ đăng nhập**. Nếu không bật, token chỉ ở bộ nhớ tiến trình và cặp đã lưu trước đó được xóa. ServiceApi tự đính kèm Bearer token, refresh khi nhận 401 và retry request gốc tối đa một lần.
