# Meta Lift — Bản đồ thiết kế hệ thống

Trang này là điểm vào cho thiết kế nghiệp vụ, mô hình logic, API và DDL của Meta Lift. Repo hiện là bộ tài liệu và tooling; các đặc tả tại đây không tự chứng minh ứng dụng đã được triển khai.

## Thứ tự đọc

1. **Nguồn nghiệp vụ:** [Roadmap Meta Lift](../bd.md). Đây là nguồn BD duy nhất hiện có trong checkout.
2. **Thiết kế nghiệp vụ và logic:** đọc Markdown của [Use Case](../diagrams/UC/MetaLift_UseCase_v1.1.md), [Activity](../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md), [Class](../diagrams/Class/MetaLift_ClassDiagram_v1.1.md) và [Sequence](../diagrams/SD/MetaLift_SequenceDiagram_v1.1.md). Mở các tệp Draw.io tương ứng khi cần xem hoặc sửa sơ đồ.
3. **API:** đọc các chuẩn [Request](../lists/core/requests.md), [Response](../lists/core/responses.md), [Business Code](../lists/core/business_codes.md), sau đó chọn contract [Admin](../lists/apis/admin.md), [Engineer](../lists/apis/engineer.md), [Sale](../lists/apis/sale.md) hoặc [Guest](../lists/apis/guest.md) theo vai trò.
4. **Mô hình vật lý và công cụ tài liệu:** xem [DDL PostgreSQL ứng viên](../../infra/metalift_schema.sql) và [hướng dẫn tooling](../../tools/metalift_docs/README.md) khi tác vụ liên quan.

## Bộ sơ đồ

| Loại | Markdown V1.1 | Draw.io V1.1 | Vai trò |
|---|---|---|---|
| UC | [Đặc tả](../diagrams/UC/MetaLift_UseCase_v1.1.md) | [Sơ đồ](../diagrams/UC/MetaLift_UseCase_v1.1.drawio) | Tác nhân và mục tiêu nghiệp vụ. |
| AC | [Đặc tả](../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md) | [Sơ đồ](../diagrams/AC/MetaLift_ActivityDiagram_v1.1.drawio) | Luồng, nhánh quyết định và trách nhiệm. |
| Class | [Đặc tả](../diagrams/Class/MetaLift_ClassDiagram_v1.1.md) | [Sơ đồ](../diagrams/Class/MetaLift_ClassDiagram_v1.1.drawio) | Mô hình lớp logic và quan hệ. |
| SD | [Đặc tả](../diagrams/SD/MetaLift_SequenceDiagram_v1.1.md) | [Sơ đồ](../diagrams/SD/MetaLift_SequenceDiagram_v1.1.drawio) | Tương tác theo thời gian giữa tác nhân và thành phần logic. |

Các cặp Markdown/Draw.io V1.0 vẫn được giữ trong cùng thư mục như phiên bản trước đó; sửa đổi mới cần nêu rõ phiên bản đích.

## Trạng thái và giới hạn

- Bốn bộ sơ đồ V1.1 tự ghi trạng thái ứng viên rà soát, chưa được phê duyệt phát hành. Kiểm tra XML không đồng nghĩa render review.
- API theo vai trò là đặc tả contract; không phải bằng chứng endpoint đã được triển khai hoặc vận hành.
- DDL PostgreSQL là ứng viên thiết kế vật lý, chưa được áp dụng. Đọc các giả định M-01/M-02 ở đầu file trước khi dùng hoặc thay đổi.
- Không có bộ tài liệu này nào tự xác nhận stack backend/frontend, tích hợp ngoài, hành vi runtime hoặc trạng thái production.

## Tuyến đọc theo tác vụ

- **Nghiệp vụ/luồng:** BD → UC/AC → SD liên quan.
- **Mô hình dữ liệu:** BD và Class → DDL ứng viên.
- **API vai trò:** chuẩn core → API vai trò → sơ đồ nghiệp vụ liên quan.
- **Kiểm định/bàn giao:** hướng dẫn tooling; phân biệt kiểm tra cấu trúc, render và phê duyệt.
