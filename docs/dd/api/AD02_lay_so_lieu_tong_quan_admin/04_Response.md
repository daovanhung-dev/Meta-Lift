---
title: "Response"
order: 4
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "2.Response"
status: "Draft — Needs Confirmation"
---

# Response

## Format

| Thuộc tính | Giá trị |
|---|---|
| Format | JSON |
| Character encoding | UTF-8 |
| `Content-Type` | application/json |
| Success HTTP status | 200 OK |
| Success business code | `ML-COM-000` |

## Response fields

| No | Path | Logical name | Physical name | Type | Nullable | Source table | Source column | Source step | Transform | Null/empty/omit rule | Remarks |
|---:|---|---|---|---|---|---|---|---|---|---|---|
| 1 | success | Kết quả | success | boolean | No | `N/A` | `N/A` | 4.1 | true khi thành công | Luôn có | Envelope dùng chung |
| 2 | `businessCode` | Mã nghiệp vụ | `businessCode` | string | No | `N/A` | `N/A` | 4.1 | `ML-COM-000` | Luôn có | Đọc thành công |
| 3 | message | Thông báo | message | string | No | `N/A` | `N/A` | 4.1 | Thông báo tiếng Việt | Luôn có | Không dùng để rẽ nhánh |
| 4 | data | Số liệu tổng quan Admin | data | object | No | `N/A` | `N/A` | 4.1 | Map `AdminOverview` | Có object khi thành công | Các field con theo contract |
| 5 | meta | Metadata | meta | object | No | `N/A` | `N/A` | 4.1 | Object rỗng | {} nếu không có metadata | Không phân trang |
| 6 | `traceId` | Mã tương quan | `traceId` | string | No | `N/A` | `N/A` | 4.1 | Dùng `X-Trace-Id` nhận vào hoặc sinh mới | Luôn có | Đồng thời trả header `X-Trace-Id` |
| 7 | errors | Danh sách lỗi | errors | array | No | `N/A` | `N/A` | 4.1 | [] khi thành công | [] khi thành công | Error envelope dùng chung |
| 8 | `errors[].field` | Trường lỗi | field | string or null | Yes | `N/A` | `N/A` | 4.2 | JSON path nếu lỗi gắn với field; ngược lại null | Có thể null | |
| 9 | `errors[].code` | Mã lỗi | code | string | No | `N/A` | `N/A` | 4.2 | Business code trong core catalog | Không null | |
| 10 | `errors[].message` | Nội dung lỗi | message | string | No | `N/A` | `N/A` | 4.2 | Thông báo tiếng Việt ngắn gọn | Không null | Không chứa chi tiết kỹ thuật |
| 11 | `errors[].rejectedValue` | Giá trị bị từ chối | `rejectedValue` | any | Yes | `N/A` | `N/A` | 4.2 | Chỉ trả khi an toàn | Bỏ nếu không có hoặc nhạy cảm | |
| 12 | `data.pendingContractRequests` | Yêu cầu tạo hợp đồng đang chờ | `pendingContractRequests` | integer | No | `SOURCE_REQUIRED` | Chưa xác định | 2.1 / 4.4 | Đếm yêu cầu tạo hợp đồng đang chờ duyệt | Không null; 0 chỉ khi hàng đợi thực sự rỗng | Chưa có entity/bảng nguồn được mô hình hóa |
| 13 | `data.pendingProjectRequests` | Yêu cầu bàn giao đang chờ phân công | `pendingProjectRequests` | integer | No | Candidate aggregate `Q-02` | Tham chiếu các cột riêng ở 05_Data_Mapping.md, mục 2.2 | 2.1 / 4.4 | `DERIVED`: đếm request đã gửi chưa có assignment liên kết | Không null; 0 chỉ khi hàng đợi thực sự rỗng | Trạng thái pending không có cột; DDL chưa được áp dụng |
| 14 | `data.pendingScheduleChangeRequests` | Yêu cầu đổi/hủy lịch đang chờ | `pendingScheduleChangeRequests` | integer | No | `SOURCE_REQUIRED` | Chưa xác định | 2.1 / 4.4 | Đếm yêu cầu đổi/hủy lịch cần Admin duyệt | Không null; 0 chỉ khi hàng đợi thực sự rỗng | Chưa có entity/bảng yêu cầu đổi lịch |
| 15 | `data.pendingLocationReviews` | Ngoại lệ vị trí cần Admin xử lý | `pendingLocationReviews` | integer | No | `SOURCE_REQUIRED` | Chưa xác định | 2.1 / 4.4 | Đếm review ngoại lệ GPS còn chờ Admin | Không null; 0 chỉ khi hàng đợi thực sự rỗng | `LocationCheck` chưa có trạng thái review còn chờ |
| 16 | `data.waitingAIInstructionRequests` | Yêu cầu chỉ thị AI đang chờ | `waitingAIInstructionRequests` | integer | No | Candidate aggregate `Q-05` | Tham chiếu các cột riêng ở 05_Data_Mapping.md, mục 2.2 | 2.1 / 4.4 | `DERIVED`: đếm request chưa có `AdminInstruction` liên kết | Không null; 0 chỉ khi hàng đợi thực sự rỗng | Class có `isWaiting()`; mapping vật lý chưa được duyệt |
| 17 | `data.unreadNotifications` | Thông báo chưa đọc | `unreadNotifications` | integer | No | `SOURCE_REQUIRED` | Chưa xác định | 2.1 / 4.4 | Đếm thông báo chưa được người nhận đọc | Không null; 0 chỉ khi không có thông báo chưa đọc | `Notification` không có trạng thái/thời điểm đọc |
| 18 | `data.asOf` | Thời điểm snapshot | `asOf` | `DateTime` | No | Lớp tổng hợp / đồng hồ hệ thống | Thời điểm tạo snapshot | 2.5 / 4.4 | Serialize `DateTime` ISO 8601 có offset | Không null | Contract gọi data là snapshot tại thời điểm này; mức nhất quán chưa được chốt |

## Ví dụ thành công

~~~json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "pendingContractRequests": 3,
    "pendingProjectRequests": 5,
    "pendingScheduleChangeRequests": 2,
    "pendingLocationReviews": 1,
    "waitingAIInstructionRequests": 4,
    "unreadNotifications": 6,
    "asOf": "2026-12-05T09:30:00+07:00"
  },
  "meta": {},
  "traceId": "tr_admin_002",
  "errors": []
}
~~~

Các giá trị số và trace ID trên lấy từ ví dụ contract Admin; đây là ví dụ tài liệu, không phải dữ liệu runtime.

## Ví dụ lỗi

~~~json
{
  "success": false,
  "businessCode": "ML-AUTH-004",
  "message": "Tài khoản không có quyền truy cập tổng quan Admin.",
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

HTTP status và error envelope theo [responses.md](../../../lists/core/responses.md). Business code phải tồn tại trong [business_codes.md](../../../lists/core/business_codes.md). Các nhánh áp dụng cho AD02 nằm trong [06_Error.md](./06_Error.md).
