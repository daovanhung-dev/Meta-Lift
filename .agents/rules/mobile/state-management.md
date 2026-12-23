# Quy tắc Mobile State và Dependency

## State giao diện

- Không dùng Riverpod trong ứng dụng Flutter.
- Dùng `StatefulWidget` và `setState()` cho state chỉ phục vụ giao diện, như trạng thái tải, lựa chọn checkbox và ẩn/hiện mật khẩu.
- Screen sở hữu và giải phóng các `TextEditingController` thuộc vòng đời của screen.
- Controller nghiệp vụ không kế thừa `ChangeNotifier` chỉ để cập nhật giao diện; screen cập nhật state bằng `setState()` sau thao tác đồng bộ hoặc bất đồng bộ.

## Dependency và vòng đời

- Composition root tạo `Setting`, database, API service và controller cần thiết rồi truyền chúng qua constructor.
- Controller xử lý nghiệp vụ, API, dữ liệu và session; không dùng `setState()` bên ngoài widget.
- Composition root đóng các tài nguyên app-scoped như database và Dio khi ứng dụng kết thúc vòng đời.
- Khi bổ sung feature, truyền dependency qua constructor thay vì tạo provider hoặc truy cập dependency toàn cục.
