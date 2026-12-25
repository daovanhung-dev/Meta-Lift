# Mobile modules

Mỗi chức năng nằm dưới role tương ứng và có ba file:

- `screen.dart` nhận route/input, gọi controller và render state đã xử lý.
- `controller.dart` gọi service API, kiểm tra contract, chuẩn hóa response RAW và validation.
- `model.dart` định nghĩa state hoặc dữ liệu request của feature.

```text
modules/
├── admin/
│   ├── dashboard/
│   ├── projects/
│   ├── assignment/
│   ├── employees/
│   ├── notifications/
│   ├── ai/
│   ├── lead_management/
│   └── system_configuration/
├── auth/login/
├── common/{account_activation,profile}/
├── sale/<feature>/
├── engineer/<feature>/
├── customer/<feature>/
└── shared/<feature>/
```

Mỗi module cấp cao có `init.dart` để khởi tạo và gom controller của module. `main.dart` tạo shared clients một lần, tạo các module bundle rồi inject chúng vào app và router. `RoleWorkflowApi` được tạo trong `shared/init.dart` và dùng chung cho các module dùng role workflow. `RoleFeatureController` tiếp tục giới hạn endpoint theo module; state trả về cho màn nằm trong model của feature. `customer/` là tên module giao diện; API backend vẫn giữ namespace `guest.*`.

UI và transport dùng chung nằm trong `modules/shared/`. Mọi truy vấn SQLite theo bảng tiếp tục nằm trong `core/query_database/`; screen và feature controller không tự viết SQL.

Luồng server: `services/metalift_backend` → feature controller → feature model → screen. Luồng SQLite: screen → feature controller khi có use case → query theo bảng trong `core/query_database/`.
