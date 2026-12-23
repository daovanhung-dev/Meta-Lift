# Mobile Features

Mỗi feature gom UI và logic của một chức năng:

- `screen.dart` nhận input, gọi controller và hiển thị state/data đã xử lý.
- `controller.dart` điều phối service API, xử lý response RAW, validation và các query SQLite.
- `model.dart` định nghĩa dữ liệu request/state của feature.
- Query bảng SQLite nằm trong `core/query_database/`, mỗi bảng một file; không viết SQL local trong screen/controller.

Luồng server: `services/metalift_backend` → controller → screen. Luồng SQLite từ giao diện: screen → controller → query theo bảng. Tác vụ nền không cần screen gọi qua controller/session coordinator → query theo bảng.
