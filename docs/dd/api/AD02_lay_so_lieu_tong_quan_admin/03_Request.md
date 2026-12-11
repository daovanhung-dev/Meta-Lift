---
title: "Request"
order: 3
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "1.Request"
status: "Draft — Needs Confirmation"
---

# Request

## API endpoint

| Thuộc tính | Giá trị |
|---|---|
| HTTP method | `GET` |
| URI | `/api/v1/admin/overview` |
| Character encoding | UTF-8 |
| `Content-Type` | Không gửi; request không có body |

## Request header

| No | Logical name | Field name | Required | Value/Format | Description | Data Mapping reference |
---:|---|---|---|---|---|---|
| 1 | Access token | `Authorization` | Yes | Bearer `<accessToken>` | Token xác thực caller trên endpoint được bảo vệ | 0.1 |
| 2 | Response media type | `Accept` | Yes | application/json | Yêu cầu response JSON | 1.1 |
| 3 | Correlation ID | `X-Trace-Id` | No | Mã tương quan do client cung cấp | Nếu bỏ trống, server tạo trace ID; response luôn có `traceId` và header `X-Trace-Id` | 4.1 |
| 4 | Request content type | `Content-Type` | No | Không gửi | `GET` không có request body | `N/A` |
| 5 | Idempotency key | `Idempotency-Key` | No | Không gửi | Không áp dụng cho `GET` chỉ đọc | `N/A` |

## Path parameters

Không có path parameter.

## Query parameters

Không có query parameter. Endpoint không công bố filter hoặc pagination. Query parameter không hỗ trợ trả HTTP 400 với `ML-REQ-004` theo chuẩn request.

## Request body

Không có request body. `GET` chỉ đọc dữ liệu và không gửi `Content-Type`.

## Ví dụ Request data

~~~http
GET /api/v1/admin/overview
Authorization: Bearer <accessToken>
Accept: application/json
X-Trace-Id: tr_client_admin_002
~~~

`X-Trace-Id` tùy chọn; ví dụ này minh họa client tự truyền mã tương quan. `<accessToken>` là placeholder cho token do luồng xác thực cấp.
