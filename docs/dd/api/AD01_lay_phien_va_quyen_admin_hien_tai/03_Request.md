---
title: "Request"
order: 3
dd_id: "AD01"
api_name: "Lấy phiên và quyền Admin hiện tại"
source_sheet: "1.Request"
status: "Draft — Needs Confirmation"
---

# Request

## API endpoint

| Thuộc tính | Giá trị |
|---|---|
| HTTP method | GET |
| URI | /api/v1/admin/session |
| Character encoding | UTF-8 |
| Content-Type | Không gửi; request không có body |

## Request header

| No | Logical name | Field name | Required | Value/Format | Description | Data Mapping reference |
---:|---|---|---|---|---|---|
| 1 | Access token | Authorization | Yes | Bearer <accessToken> | Token do dịch vụ xác thực chung Meta Lift cấp | 0.1 |
| 2 | Response media type | Accept | Yes | application/json | Yêu cầu response JSON | 1.1 |
| 3 | Correlation ID | X-Trace-Id | No | Mã tương quan do client cung cấp | Nếu bỏ trống, server tạo trace ID; response luôn có traceId và header X-Trace-Id | 4.1 |
| 4 | Request content type | Content-Type | No | Không gửi | GET không có request body | N/A |
| 5 | Idempotency key | Idempotency-Key | No | Không gửi | Chỉ bắt buộc với thao tác ghi; API này chỉ đọc | N/A |

## Path parameters

Không có path parameter.

## Query parameters

Không có query parameter. Query không được API công bố; tham số không hỗ trợ trả 400 ML-REQ-004 theo chuẩn request.

## Request body

Không có request body. GET không thay đổi trạng thái và không gửi Content-Type.

## Ví dụ Request data

~~~http
GET /api/v1/admin/session
Authorization: Bearer <accessToken>
Accept: application/json
X-Trace-Id: tr_client_admin_001
~~~

X-Trace-Id là tùy chọn; ví dụ này chỉ minh họa trường hợp client tự truyền mã tương quan.
Trong ví dụ, <accessToken> là placeholder cho token thật do luồng xác thực cấp.
