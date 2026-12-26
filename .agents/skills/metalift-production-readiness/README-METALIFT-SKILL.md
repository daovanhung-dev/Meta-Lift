# Cài đặt MetaLift Production Readiness Skill

Giải nén ZIP vào thư mục gốc repository MetaLift (cùng cấp `.git`). ZIP chỉ thêm một thư mục skill; không thay đổi source code ứng dụng. Nếu thư mục skill đã tồn tại, kiểm tra và hợp nhất thay vì ghi đè. Trên Linux:

```bash
cd /duong-dan/toi/MetaLift
unzip -n ~/Downloads/metalift-production-readiness.zip
```

Kiểm tra:

```bash
test -f .agents/skills/metalift-production-readiness/SKILL.md && echo OK
adb devices -l
```

Mở Codex tại root repo (mở phiên mới nếu chưa nhận diện skill). Gọi trực tiếp bằng prompt:

```
$metalift-production-readiness
Thực thi toàn bộ Skill trên dự án hiện tại và điện thoại thật đã kết nối. Chủ động kiểm thử đa vai trò, dịch chuyển thời gian, sửa mọi lỗi và chức năng thiếu có đặc tả, build lại và kiểm thử hồi quy. Chỉ trả về các chức năng đã hoàn thiện, phần cần tôi thao tác, phần chưa hoàn thiện hoặc ngoài phạm vi nếu có, và trạng thái sẵn sàng Production. Không tự deploy Production.
```

Điều kiện: Codex chạy ở môi trường truy cập được source, shell, điện thoại và dịch vụ test; Android cần ADB hoặc công cụ UI phù hợp; tài khoản kiểm thử và backend/staging có quyền hợp lệ. Không cần thêm MCP riêng nếu shell/ADB đủ khả năng. Skill là hướng dẫn điều phối tự động, không phải bộ test script cố định cho mọi màn hình. Agent tự khám phá UI, build và kiến trúc trong repo. Các script chỉ hỗ trợ kiểm tra thiết bị và chụp ảnh; chúng không tự chạy toàn bộ nghiệp vụ.

Gói này chưa được chạy với repository MetaLift hoặc thiết bị của bạn. Không có bằng chứng sản phẩm đã production-ready cho đến khi Codex thực thi thành công các điều kiện trong skill.
