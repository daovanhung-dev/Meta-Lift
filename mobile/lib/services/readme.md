# Mobile Services

`metalift_backend/` chỉ chứa client cho endpoint đã có implementation trong backend, mỗi endpoint một file Dart. Khi backend thêm route thực tế, bổ sung path vào `Setting.metaLiftApi` và tạo file service tương ứng. Không scaffold API chỉ mới có trong tài liệu.

Service chỉ gửi request và trả `response.data` RAW. Không parse envelope hoặc truy cập SQLite. Controller của feature xử lý response RAW rồi cung cấp state/data đã chuẩn hóa cho screen.
