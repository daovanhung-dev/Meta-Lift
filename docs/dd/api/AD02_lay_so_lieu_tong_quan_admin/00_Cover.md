---
title: "Cover"
order: 0
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "Cover"
status: "Draft — Needs Confirmation"
---

# Meta Lift — API Detail Design

## Thông tin tài liệu

| Thuộc tính | Giá trị |
|---|---|
| Project/System | Meta Lift |
| Module | Admin |
| Loại tài liệu | API Detail Design |
| API ID | AD02 |
| API name | Lấy số liệu tổng quan Admin |
| HTTP method | `GET` |
| Endpoint | `/api/v1/admin/overview` |
| API contract source | ML-API-ADMIN-01, phiên bản 1.2, API 02 |
| DD version | 0.1 |
| Status | Draft — Needs Confirmation |
| Created by | Codex |
| Reviewed by | Chưa chỉ định |
| Approved by | Chưa phê duyệt |
| Created date | 2026-12-10 |
| Updated date | 2026-12-10 |

## Tên hiển thị

~~~text
Meta Lift API design
Lấy số liệu tổng quan Admin
~~~

## Phạm vi nguồn

Contract Admin định nghĩa endpoint, sáu bộ đếm và thời điểm snapshot. DDL hiện có chỉ là ứng viên: có thể suy ra cách đếm yêu cầu bàn giao chưa phân công và yêu cầu chỉ thị AI chưa được trả lời, nhưng bốn bộ đếm khác chưa có nguồn dữ liệu hoặc trạng thái đọc/duyệt. Các suy diễn được đánh dấu `DERIVED`; phần thiếu nguồn được đánh dấu `SOURCE_REQUIRED`. DD này không chứng minh API đã được triển khai.
