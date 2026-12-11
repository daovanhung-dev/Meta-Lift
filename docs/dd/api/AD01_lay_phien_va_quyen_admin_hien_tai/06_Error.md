---
title: "Error"
order: 6
dd_id: "AD01"
api_name: "Lấy phiên và quyền Admin hiện tại"
source_sheet: "4.Error"
status: "Draft — Needs Confirmation"
---

# Error

## Giải thích

Các trường hợp lỗi của API AD01. Error envelope theo [responses.md](../../../lists/core/responses.md). Mỗi code dưới đây đã có trong [business_codes.md](../../../lists/core/business_codes.md).

## Error cases

| No | Category | Verify check | Item | Condition | HTTP status | Error code | Error message ID | Data Mapping reference | Rollback | Remarks |
|---:|---|---|---|---|---:|---|---|---|---|---|
| 1 | Authentication | Yes | Authorization | Thiếu Bearer token trên endpoint bảo vệ | 401 | ML-AUTH-001 | N/A — dùng message envelope | 0.1 | No | Trực tiếp theo chuẩn dùng chung |
| 2 | Authentication | Yes | Authorization | Token sai, hết hạn hoặc đã bị thu hồi | 401 | ML-AUTH-002 | N/A — dùng message envelope | 0.1 | No | Trực tiếp theo chuẩn dùng chung |
| 3 | Authentication | Yes | Current account/session | Tài khoản bị vô hiệu hóa hoặc phiên không còn hợp lệ | 401 | ML-AUTH-003 | N/A — dùng message envelope | 0.1, 2.1 | No | Trực tiếp theo chuẩn; không giả định cột trạng thái trong DDL |
| 4 | Authentication | Yes | Account profile | Principal hợp lệ nhưng không tìm thấy account profile tương ứng | 401 | ML-AUTH-003 | N/A — dùng message envelope | 2.1 | No | DERIVED fail-closed; cần xác nhận với auth service |
| 5 | Authorization | Yes | role | Người gọi đã xác thực nhưng role không phải Admin | 403 | ML-AUTH-004 | N/A — dùng message envelope | 0.3 | No | Trực tiếp theo contract Admin |
| 6 | Authorization | Yes | Admin authorization context | Scope không hợp lệ hoặc không phân giải được | 403 | ML-AUTH-004 | N/A — dùng message envelope | 0.3 | No | DERIVED fail-closed; giữ Q13 ở trạng thái cần xác nhận |
| 7 | Request | Yes | HTTP method | Method khác GET | 405 | ML-REQ-010 | N/A — dùng message envelope | 1.1 | No | Trực tiếp theo chuẩn dùng chung |
| 8 | Request | Yes | Accept | Client không chấp nhận application/json | 406 | ML-REQ-011 | N/A — dùng message envelope | 1.1 | No | Trực tiếp theo chuẩn dùng chung |
| 9 | Request | Yes | Query | Có query parameter không được endpoint hỗ trợ | 400 | ML-REQ-004 | N/A — dùng message envelope | 1.2 | No | Trực tiếp theo chuẩn dùng chung |
| 10 | Dependency | Yes | Authentication/authorization service | Dịch vụ Meta Lift hoặc dependency tạm không sẵn sàng | 503 | ML-SYS-002 | N/A — dùng message envelope | 0.1, 4.2 | No | Chỉ áp dụng nếu dependency trả trạng thái tương ứng |
| 11 | Dependency | Yes | Authentication/authorization service | Dependency trả lỗi hoặc response không hợp lệ | 502 | ML-SYS-003 | N/A — dùng message envelope | 0.1, 4.2 | No | Chỉ áp dụng nếu dependency trả trạng thái tương ứng |
| 12 | Dependency | Yes | Authentication/authorization service | Dependency hết thời gian phản hồi | 504 | ML-SYS-004 | N/A — dùng message envelope | 0.1, 4.2 | No | Chỉ áp dụng nếu dependency trả trạng thái tương ứng |
| 13 | System error | Yes | API service | Lỗi nội bộ không được phân loại | 500 | ML-SYS-001 | N/A — dùng message envelope | 4.2 | No | Không lộ chi tiết kỹ thuật |

Không có lỗi validation cho path/body field vì endpoint không khai báo path parameter hoặc body. AD01 không trả ML-AUTH-005 vì endpoint không truy cập resource Sale theo ID.
