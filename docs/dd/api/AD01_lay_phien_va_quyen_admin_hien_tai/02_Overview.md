---
title: "Overview"
order: 2
dd_id: "AD01"
api_name: "Lấy phiên và quyền Admin hiện tại"
source_sheet: "Overview"
status: "Draft — Needs Confirmation"
---

# Overview

## Khái quát

| Thuộc tính | Giá trị |
|---|---|
| API ID | AD01 |
| Module | Admin |
| Method | GET |
| Endpoint | /api/v1/admin/session |
| Purpose | Trả danh tính Admin, cấp quản trị, Sale được quản lý và quyền hiệu lực cho giao diện |
| Consumer/Actor | Client Admin; Admin GLOBAL hoặc SALES_MANAGER |
| Authentication | Authorization: Bearer access token do dịch vụ xác thực chung Meta Lift cấp |
| Authorization | Người gọi phải là Admin; kiểm tra quyền ở server cho từng request |
| Basis | DIRECT contract; DERIVED data flow and physical mapping |
| Status | Draft — Needs Confirmation |
| Transaction | N/A — READ-ONLY API |
| Side effects | Không ghi dữ liệu; không thay đổi phiên hoặc quyền |

## Sources

- Contract API Admin: [admin.md](../../../lists/apis/admin.md), mục 2.2, 3.1, 4.1, 4.8 và API 01 ở mục 8.
- Chuẩn request: [requests.md](../../../lists/core/requests.md).
- Chuẩn response: [responses.md](../../../lists/core/responses.md).
- Business code: [business_codes.md](../../../lists/core/business_codes.md).
- Nguồn nghiệp vụ chính thức: [bd.md](../../../bd.md); BD có nhắc vai trò Admin nhưng không chốt chi tiết xác thực hoặc RBAC.
- Class Diagram V1.1: [MetaLift_ClassDiagram_v1.1.md](../../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md); ứng viên rà soát, Q13 còn mở.
- DDL ứng viên: [metalift_schema.sql](../../../../infra/metalift_schema.sql); chưa được áp dụng hoặc phê duyệt.
- Template: [DD_API_Template_MD](../../../../.agents/skills/create_dd_api/docs/dd/DD_API_Template_MD/).

## Tables read

- metalift.user_accounts — DDL ứng viên; chỉ dùng đối chiếu id, display_name và role.
- Admin authorization context — nguồn logic suy diễn cho adminScope, managedSaleIds và permissions; chưa có bảng vật lý được phê duyệt.

## Tables write

- N/A — READ-ONLY API.

## Mục chú ý

- API trả quyền để client dựng giao diện; permissions không thay thế authorization check ở server cho các API tiếp theo.
- adminScope nhận GLOBAL hoặc SALES_MANAGER theo contract.
- managedSaleIds rỗng với GLOBAL; SALES_MANAGER chỉ nhận danh sách Sale được giao.
- Ví dụ permission trong contract chỉ minh họa, không phải catalog đầy đủ.

## Assumptions

- DERIVED: dịch vụ xác thực chung xác minh Bearer token và cung cấp principal hiện hành; DD không giả định tên claim hoặc định dạng token.
- DERIVED: account profile được tra bằng principal ID; candidate DDL chỉ có các cột id, display_name và role.
- DERIVED: role ADMIN trong candidate DDL được map thành wire value Admin theo schema API.
- DERIVED: scope hoặc authorization context không hợp lệ bị từ chối theo nguyên tắc fail-closed; không tự mặc định GLOBAL.

## Conflicts

- Q13 trong Class Diagram V1.1 để mở chi tiết đăng nhập, quyền, nhật ký và NFR. DD ghi contract API trực tiếp và suy diễn triển khai ở trạng thái chưa xác nhận.
- DDL là ứng viên và không có cột adminScope, danh sách Sale quản lý hoặc permissions; không tạo mapping cột giả.
- Template Response/Error cũ dùng envelope không tương thích; DD tuân theo chuẩn response Meta Lift hiện hành.

## Security note

- Không đưa access token, permission detail hoặc dữ liệu cá nhân vào query string hay trace ID.
- Chỉ trả quyền hiệu lực cho chính Admin đang xác thực; server vẫn kiểm tra quyền trên từng API.
- Không nâng scope khi không đọc được authorization context.

## Performance note

- Một lần đọc profile và một lần phân giải authorization context là luồng suy diễn; chưa có SLA, cache policy hoặc giới hạn thời gian được nguồn chốt.
