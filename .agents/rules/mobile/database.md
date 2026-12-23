# Quy tắc Mobile Database

## SQLite schema

- Khai báo tên bảng và lệnh DDL SQLite trong `mobile/lib/core/constants/schema_database.dart`.
- `mobile/lib/core/database.dart` chỉ quản lý mở/đóng database, khởi tạo schema tập trung và CRUD tổng quát; không chứa tên cột hoặc truy vấn riêng cho một bảng.
- Database chạy danh sách DDL tập trung khi tạo mới; không viết lại `CREATE TABLE`, `ALTER TABLE` hoặc `DROP TABLE` nội tuyến trong `database.dart`.
- Mỗi bảng SQLite có một file Dart riêng trong `mobile/lib/core/query_database/` để gom thao tác và chuyển đổi dữ liệu theo bảng đó.
- Query theo bảng gọi CRUD tổng quát của `AppDatabase`; điều kiện `update` và `delete` phải dùng `where` cùng `whereArgs`.
- Khi thay đổi cấu trúc bảng, tăng `Setting.databaseVersion` và khai báo migration tương ứng trong context/schema tập trung trước khi phát hành.

## CRUD nền tảng

- Dùng `insert`, `query`, `update` và `delete` của `AppDatabase` cho các bảng local.
- Truyền dữ liệu và giá trị điều kiện qua map/`whereArgs`; không ghép dữ liệu người dùng vào SQL.
- Các API của feature không thao tác trực tiếp với đối tượng `Database` của sqflite.

## Cấu hình database

- Composition root mở `AppDatabase` từ đối tượng `Setting` và truyền database qua constructor tới dependency cần dùng.
- Lấy tên file và version schema qua `setting.databaseName` và `setting.databaseVersion`.
- Hai giá trị này là mặc định bất biến trong code, không nạp từ `.env`.
