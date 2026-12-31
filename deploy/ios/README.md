# Hướng dẫn đóng gói iOS App Store — Meta Lift (`1.0.0+10`)

Máy chủ làm việc/build hiện tại chạy Linux nên không biên dịch được tệp `.ipa` của Apple. Toàn bộ mã nguồn Flutter và cấu hình `Info.plist` (`CFBundleDisplayName = Meta Lift`, mô tả quyền Camera/Thư viện ảnh/Vị trí tiếng Việt) đã được chuẩn bị sẵn cho bản **`1.0.0+10`**.

## Yêu cầu trên máy macOS
- macOS có Xcode mới nhất tương thích Flutter SDK `>= 3.13.5` và CocoaPods.
- Tài khoản Apple Developer Program có quyền tạo Provisioning Profile / Distribution Certificate.
- Bundle Identifier dự kiến: cấu hình tại Xcode (`Runner.xcodeproj`).

## Các bước đóng gói & tải lên App Store Connect
```bash
cd mobile
flutter pub get
cd ios && pod install && cd ..
# Ghi đè API_BASE_URL nếu đổi domain production mới:
flutter build ipa --release --dart-define=API_BASE_URL=https://metalift.s2w.click
```
1. Mở `mobile/build/ios/archive/Runner.xcarchive` bằng Xcode Organizer (hoặc dùng `Transporter`).
2. Ký số bằng Distribution Certificate + App Store Provisioning Profile và upload lên TestFlight / App Store Connect.
3. Kiểm thử trên iPhone thật các quyền: Camera (chụp ảnh ký HĐ/khảo sát), Thư viện ảnh, Vị trí (`WhenInUse` khi check-in).
