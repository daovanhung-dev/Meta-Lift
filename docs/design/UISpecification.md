# Ma trận Bằng chứng UI — Meta Lift V1.2

**Document ID:** ML-UI-MAP-01 · **Trạng thái:** REVIEW_REQUIRED

## Nguồn screen map hiện có

Danh mục màn hình hiện tại nằm trong [mobile/docs/mobile_screen_coverage.md](../../mobile/docs/mobile_screen_coverage.md). File ghi screen ID, đường dẫn Flutter, route và API status. Tài liệu đó tự báo cáo 38 màn hình chính thức; đồng thời nói chưa review trực quan trên thiết bị thật và chưa smoke-test runtime Android/iOS trong môi trường của lần ghi nhận.

Tài liệu Stitch, nếu có, nằm tại [mobile/docs/design_screen/stitch_meta_life](../../mobile/docs/design_screen/stitch_meta_life/). Có design asset không chứng minh screen đã triển khai hoặc nghiệm thu.

## Quy tắc kiểm tra coverage

| Trường | Bằng chứng cần có trước khi đánh dấu hoàn tất |
|---|---|
| Screen ID, role và Use Case | Screen map hiện tại và route/navigation đang đăng ký |
| Điều kiện truy cập và data scope | Quyết định RBAC được duyệt và backend enforcement |
| Hiển thị/nhập liệu/validation | Design và implementation hiện tại, rule có nguồn nghiệp vụ |
| Action và API | Method/path cùng response/error contract |
| Loading, empty, error, success | Hành vi màn hình và kiểm tra trực quan/runtime |
| Điều hướng và state | Route/role transition được kiểm tra sau login/logout |
| Nghiệm thu thiết bị | Build identity, chạy trên thiết bị thật và quan sát kết quả |

Các gap mà screen map hiện có ghi nhận gồm gọi qua native handoff nhưng không ghi âm trong app, giới hạn transport chat, thiếu upload ảnh/tài liệu dùng chung và thiếu thao tác maintenance. Đây là phát hiện về triển khai/tài liệu, không phải scope nghiệp vụ mới. Mapping UI tới requirement vẫn PARTIAL cho đến khi đối chiếu route/API và có bằng chứng thiết bị thật.
