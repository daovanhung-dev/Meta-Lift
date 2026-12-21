# Feature theo MVVM

Mỗi feature có `presentation/` (View, ViewModel) và `data/` (Model, Repository/Gateway).

- `*_screen.dart`: hiển thị state và chuyển thao tác sang ViewModel.
- `*_view_model.dart`: xử lý logic màn hình, gọi repository và cập nhật state bằng Riverpod.
- `data/*_model.dart`: định nghĩa dữ liệu request, response hoặc model nghiệp vụ của feature.
- `data/*_repository.dart` hoặc `data/*_gateway.dart`: nhận model và thực hiện truy cập dữ liệu.
- Repository gọi API qua `core/network/api_service.dart`, hoặc sử dụng SQLite qua `AppDatabase`; truyền tham số truy vấn SQL bằng bind parameters.

View → ViewModel → Repository → ApiService/SQLite → Repository → ViewModel → View.
