# Quy tắc cấu hình Mobile

## Dùng chung `Setting`

- `main.dart` nạp `.env`, sau đó tạo duy nhất một `Setting` cho vòng đời ứng dụng.
- Cung cấp cùng instance này qua `settingProvider` hoặc truyền vào dependency cần dùng cấu hình.
- Feature runtime phải đọc giá trị `.env` và constant ứng dụng qua `Setting` được inject; không tự gọi `dotenv.load`, đọc `dotenv.env` hoặc tạo `Setting()` riêng.
- Thêm cấu hình môi trường hoặc constant dùng chung vào `Setting` và cung cấp qua instance đó để các feature tái sử dụng.
- Endpoint Meta Lift được khai báo trong `mobile/lib/core/constants/meta_lift_api.dart` và truy cập qua `setting.metaLiftApi`.
- Test có thể tạo `Setting` riêng với `environment` giả lập để cô lập dữ liệu kiểm thử.

## Ngoại lệ schema SQL

- Câu lệnh DDL SQLite được khai báo và import trực tiếp từ `mobile/lib/core/constants/schema_database.dart` theo [Quy tắc Mobile Database](./database.md).
