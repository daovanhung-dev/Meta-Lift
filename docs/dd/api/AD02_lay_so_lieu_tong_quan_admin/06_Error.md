---
title: "Error"
order: 6
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "4.Error"
status: "Draft — Needs Confirmation"
---

# Error

## Giải thích

Các trường hợp lỗi của API AD02. HTTP status và error envelope theo [responses.md](../../../lists/core/responses.md). Business code được đối chiếu với [business_codes.md](../../../lists/core/business_codes.md).

## Error cases

| No | Category | Verify check | Item | Condition | HTTP status | Error code | Error message ID | Data Mapping reference | Rollback | Remarks |
|---:|---|---|---|---|---:|---|---|---|---|---|
| 1 | Authentication | Yes | `Authorization` | Thiếu Bearer token trên endpoint cần xác thực | 401 | `ML-AUTH-001` | `N/A` — dùng message envelope | 0.3 | No | Trực tiếp theo chuẩn dùng chung |
| 2 | Authentication | Yes | `Authorization` | Token sai, hết hạn hoặc đã bị thu hồi | 401 | `ML-AUTH-002` | `N/A` — dùng message envelope | 0.3 | No | Trực tiếp theo chuẩn dùng chung |
| 3 | Authentication | Yes | Current account/session | Tài khoản bị vô hiệu hóa hoặc phiên không còn hợp lệ | 401 | `ML-AUTH-003` | `N/A` — dùng message envelope | 0.3 | No | Không giả định cột trạng thái tài khoản trong DDL |
| 4 | `Authorization` | Yes | role | Caller đã xác thực nhưng không có role Admin | 403 | `ML-AUTH-004` | `N/A` — dùng message envelope | 0.2, 0.3 | No | Contract yêu cầu Admin |
| 5 | `Authorization` | Yes | `adminScope` | Caller là Admin nhưng scope không phải `GLOBAL` | 403 | `ML-AUTH-004` | `N/A` — dùng message envelope | 0.2, 0.3 | No | Contract API 02 yêu cầu `GLOBAL` |
| 6 | Request | Yes | Query | Có query parameter không được endpoint hỗ trợ | 400 | `ML-REQ-004` | `N/A` — dùng message envelope | 1.2 | No | Chuẩn request; endpoint không khai báo filter |
| 7 | Request | Yes | HTTP method | Method khác `GET` | 405 | `ML-REQ-010` | `N/A` — dùng message envelope | 1.1 | No | Chuẩn dùng chung |
| 8 | Request | Yes | `Accept` | Client không chấp nhận application/json | 406 | `ML-REQ-011` | `N/A` — dùng message envelope | 1.1 | No | Chuẩn dùng chung |
| 9 | System error | Yes | Overview aggregation | Lỗi nội bộ không được phân loại khi tổng hợp hoặc tạo response | 500 | `ML-SYS-001` | `N/A` — dùng message envelope | 4.2 | No | Không trả partial data hoặc chi tiết kỹ thuật |
| 10 | Service availability | Yes | Meta Lift / required source | Dịch vụ Meta Lift hoặc nguồn bắt buộc tạm không sẵn sàng | 503 | `ML-SYS-002` | `N/A` — dùng message envelope | 4.2 | No | Theo chuẩn response; chưa xác định timeout/retry riêng cho API |

Các gap nguồn trong Overview là thiếu dữ liệu thiết kế, không phải trường hợp hàng đợi rỗng và không được ánh xạ thành bộ đếm 0. API không có validation cho path/body field.
