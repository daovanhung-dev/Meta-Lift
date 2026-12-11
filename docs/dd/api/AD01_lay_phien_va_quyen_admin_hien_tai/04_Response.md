---
title: "Response"
order: 4
dd_id: "AD01"
api_name: "Lấy phiên và quyền Admin hiện tại"
source_sheet: "2.Response"
status: "Draft — Needs Confirmation"
---

# Response

## Format

| Thuộc tính | Giá trị |
|---|---|
| Format | JSON |
| Character encoding | UTF-8 |
| Content-Type | application/json |
| Success HTTP status | 200 OK |
| Success business code | ML-COM-000 |

## Response fields

| No | Path | Logical name | Physical name | Type | Nullable | Source table | Source column | Source step | Transform | Null/empty/omit rule | Remarks |
|---:|---|---|---|---|---|---|---|---|---|---|---|
| 1 | success | Kết quả | success | boolean | No | N/A | N/A | 4.1 | Hằng true khi thành công | Luôn có | Envelope dùng chung |
| 2 | businessCode | Mã nghiệp vụ | businessCode | string | No | N/A | N/A | 4.1 | ML-COM-000 | Luôn có | Đọc thành công |
| 3 | message | Thông báo | message | string | No | N/A | N/A | 4.1 | Thông báo tiếng Việt | Luôn có | Không dùng để rẽ nhánh |
| 4 | data | Dữ liệu phiên Admin | data | object | No | N/A | N/A | 4.1 | Map AdminSession | Luôn có khi thành công | Schema chi tiết bên dưới |
| 5 | meta | Metadata | meta | object | No | N/A | N/A | 4.1 | Object rỗng | {} nếu không có metadata | Không phân trang |
| 6 | traceId | Mã tương quan | traceId | string | No | N/A | N/A | 4.1 | Dùng X-Trace-Id nhận vào hoặc sinh mới | Luôn có | Đồng thời trả header X-Trace-Id |
| 7 | errors | Danh sách lỗi | errors | array | No | N/A | N/A | 4.1 | Mảng rỗng khi thành công | [] khi thành công | Chi tiết lỗi theo responses.md |
| 8 | errors[].field | Trường lỗi | field | string or null | Yes | N/A | N/A | 4.2 | Tên JSON path hoặc null nếu lỗi không gắn với field | Có thể null | Error envelope dùng chung |
| 9 | errors[].code | Mã lỗi | code | string | Yes | N/A | N/A | 4.2 | Business code trong core catalog | Không null | Error envelope dùng chung |
| 10 | errors[].message | Nội dung lỗi | message | string | Yes | N/A | N/A | 4.2 | Thông báo tiếng Việt ngắn gọn | Không null | Không chứa thông tin kỹ thuật nhạy cảm |
| 11 | errors[].rejectedValue | Giá trị bị từ chối | rejectedValue | any | No | N/A | N/A | 4.2 | Chỉ trả nếu an toàn | Bỏ nếu không có hoặc nhạy cảm | Error envelope dùng chung |
| 12 | data.adminId | ID Admin | adminId | string | No | metalift.user_accounts (candidate) | id | 2.1 | Candidate UUID được biểu diễn thành opaque string | Không null | Ánh xạ vật lý chưa được phê duyệt |
| 13 | data.displayName | Tên hiển thị | displayName | string | No | metalift.user_accounts (candidate) | display_name | 2.1 | Không đổi | Không null | |
| 14 | data.role | Vai trò | role | string literal | No | metalift.user_accounts (candidate) | role | 2.2 | ADMIN → Admin | Luôn là Admin | Wire value theo contract API |
| 15 | data.adminScope | Cấp quản trị | adminScope | enum | No | Admin authorization context (logical) | Chưa có cột được duyệt | 2.3 | GLOBAL hoặc SALES_MANAGER | Luôn có | Giá trị hợp lệ: GLOBAL, SALES_MANAGER; nguồn vật lý là TBD |
| 16 | data.managedSaleIds | Sale được quản lý | managedSaleIds | string[] | No | Admin authorization context (logical) | Chưa có cột/quan hệ được duyệt | 2.3 | GLOBAL → []; SALES_MANAGER → Sale được giao | [] nếu GLOBAL; danh sách hiện hành nếu SALES_MANAGER | Nguồn vật lý là TBD |
| 17 | data.permissions | Quyền hiệu lực | permissions | string[] | No | Authorization policy context (logical) | Chưa có catalog/cột được duyệt | 2.3 | Tập quyền hiệu lực của Admin | Mảng có thể rỗng nếu policy trả tập rỗng | Chỉ hỗ trợ UI; server vẫn authorization từng request |

## Ví dụ thành công

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "adminId": "usr_100",
    "displayName": "Nguyễn An",
    "role": "Admin",
    "adminScope": "GLOBAL",
    "managedSaleIds": [],
    "permissions": [
      "admin:read",
      "project:assign"
    ]
  },
  "meta": {},
  "traceId": "tr_admin_001",
  "errors": []
}
~~~

## Ví dụ lỗi

~~~json
{
  "success": false,
  "businessCode": "ML-AUTH-004",
  "message": "Tài khoản không có quyền truy cập chức năng Admin.",
  "data": null,
  "meta": {},
  "traceId": "tr_admin_403",
  "errors": [
    {
      "field": null,
      "code": "ML-AUTH-004",
      "message": "Role/permission không cho phép thao tác."
    }
  ]
}
~~~

## Error source

HTTP status và error envelope theo [responses.md](../../../lists/core/responses.md). Business code phải tồn tại trong [business_codes.md](../../../lists/core/business_codes.md). Danh sách nhánh áp dụng cho AD01 nằm trong [06_Error.md](./06_Error.md).
