---
title: "Overview"
order: 2
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "Overview"
status: "Draft — Needs Confirmation"
---

# Overview

## Khái quát

| Thuộc tính | Giá trị |
|---|---|
| API ID | AD02 |
| Module | Admin |
| Method | `GET` |
| Endpoint | `/api/v1/admin/overview` |
| Purpose | Trả snapshot các hàng đợi điều hành, yêu cầu chỉ thị AI đang chờ và thông báo chưa đọc cho trang tổng quan Admin |
| Consumer/Actor | Client Admin; Admin có `adminScope` `GLOBAL` |
| Authentication | `Authorization`: Bearer access token |
| `Authorization` | Caller phải là Admin và có quyền `GLOBAL`; kiểm tra tại server |
| Basis | `DIRECT` API contract; `DERIVED` data source mapping |
| Status | Draft — Needs Confirmation |
| Transaction | `N/A` — `READ-ONLY` API |
| Side effects | Không ghi dữ liệu hoặc thay đổi trạng thái |

## Sources

- Contract API Admin: [admin.md](../../../lists/apis/admin.md), mục 2.2, 3.1, 4.1, 4.8 và API 02 ở mục 8.
- Chuẩn request: [requests.md](../../../lists/core/requests.md).
- Chuẩn response: [responses.md](../../../lists/core/responses.md).
- Business code: [business_codes.md](../../../lists/core/business_codes.md).
- Nguồn nghiệp vụ chính thức: [bd.md](../../../bd.md); BD nêu Admin duyệt yêu cầu tạo hợp đồng, đổi/hủy lịch, xử lý phân công và nhận yêu cầu chỉ thị AI, nhưng không định nghĩa toàn bộ bộ đếm hoặc trạng thái chưa đọc.
- Use Case V1.1: [MetaLift_UseCase_v1.1.md](../../../diagrams/UC/MetaLift_UseCase_v1.1.md); ứng viên rà soát, truy vết UC-B03, UC-C02/UC-C03, UC-G01.
- Activity Diagram V1.1: [MetaLift_ActivityDiagram_v1.1.md](../../../diagrams/AC/MetaLift_ActivityDiagram_v1.1.md); ứng viên rà soát, có các nhánh đổi/hủy lịch và ngoại lệ GPS cần Admin.
- Class Diagram V1.1: [MetaLift_ClassDiagram_v1.1.md](../../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md); ứng viên rà soát, Q05/Q07/Q08/Q13 còn nội dung chưa chốt.
- DDL ứng viên: [metalift_schema.sql](../../../../infra/metalift_schema.sql); chưa được áp dụng hoặc phê duyệt.
- Template: [DD_API_Template_MD](../../../../.agents/skills/create_dd_api/docs/dd/DD_API_Template_MD/).

## Tables read

- `metalift.project_requests` — DDL ứng viên; có id và `submitted_at`, chưa có trạng thái phê duyệt.
- `metalift.technical_assignments` — DDL ứng viên; liên kết `project_request_id`, chưa mô tả trạng thái phân công hiện hành.
- `metalift.ai_instruction_requests` — DDL ứng viên; yêu cầu có thời điểm requested_at, liên kết tới finding.
- `metalift.admin_instructions` — DDL ứng viên; quan hệ duy nhất theo `ai_instruction_request_id` có thể làm proxy cho yêu cầu đã được trả lời.
- `metalift.site_visits` và `metalift.location_checks` — DDL ứng viên; `LocationCheck` có `is_at_site` nhưng không có trạng thái Admin review còn chờ/đã xử lý.
- `metalift.notifications` — DDL ứng viên; có người nhận và thời điểm tạo/gửi, không có trạng thái hoặc thời điểm đọc.
- Nguồn yêu cầu tạo hợp đồng — `SOURCE_REQUIRED`; chưa có bảng/lớp yêu cầu duyệt hợp đồng.
- Nguồn yêu cầu đổi/hủy lịch — `SOURCE_REQUIRED`; chưa có entity hoặc bảng yêu cầu đổi/hủy.
- Nguồn đồng bộ của `asOf` — thời điểm do lớp tổng hợp tạo; cách đồng bộ nhất quán giữa các bộ đếm chưa được contract chốt.

## Tables write

- `N/A` — `READ-ONLY` API.

## Mục chú ý

- Contract yêu cầu caller có scope `GLOBAL`; không trả snapshot cho Admin `SALES_MANAGER`.
- Các bộ đếm trả về là số nguyên bắt buộc. Không thể dùng 0 để thay cho nguồn chưa xác định vì 0 biểu thị hàng đợi thực sự rỗng.
- Contract gọi data là snapshot tại `asOf`; chưa quy định mức nhất quán giao dịch, cutoff hoặc cách xử lý khi một nguồn chưa sẵn sàng.
- API Admin và DDL là tài liệu thiết kế; không xác nhận endpoint hoặc truy vấn đang chạy.

## Assumptions

- `DERIVED`: `pendingProjectRequests` được ước lượng bằng số `ProjectRequest` đã gửi (`submitted_at` có giá trị) nhưng chưa có `TechnicalAssignment` liên kết. Class Diagram cho phép nhiều yêu cầu/phân công; phép đếm này chỉ là cách diễn giải thực tế, chưa phải trạng thái nghiệp vụ đã duyệt.
- `DERIVED`: `waitingAIInstructionRequests` được ước lượng bằng số `AIInstructionRequest` chưa có `AdminInstruction` liên kết. Class Diagram định nghĩa `isWaiting()` và quan hệ tối đa một chỉ thị, nhưng chưa chốt persistence hoặc trạng thái khác.
- `DERIVED`: `asOf` là thời điểm snapshot được tạo và được serialize theo `DateTime` ISO 8601 có offset; cách bảo đảm mọi bộ đếm cùng một snapshot còn cần xác nhận.

## Conflicts

- Contract Admin yêu cầu sáu bộ đếm nhưng schema ứng viên thiếu nguồn cho `pendingContractRequests` và `pendingScheduleChangeRequests`.
- `LocationCheck` có thể ghi kết quả xác minh vị trí, nhưng không thể phân biệt review đang chờ và đã được Admin xử lý. Class Diagram ghi Q08 về quy tắc ngoại lệ, không định nghĩa hàng đợi review.
- `Notification` có người nhận và thời điểm tạo/gửi nhưng không có read marker; không thể tính `unreadNotifications`.
- `SigningRecord` mô tả nhật ký ký hợp đồng, không đại diện yêu cầu tạo hợp đồng chờ duyệt. `ProjectRequest` là yêu cầu bàn giao để phân công, không phải yêu cầu duyệt hợp đồng.
- Bốn sơ đồ V1.1 và DDL đều là ứng viên; các điểm trên được giữ là gap nguồn, không tạo bảng/cột hay trạng thái mới trong DD.

## Security note

- Chỉ Admin `GLOBAL` được gọi endpoint theo contract. Caller và scope phải được xác thực ở server trước khi đọc số liệu.
- Không dùng số liệu hoặc quyền hiển thị ở client làm căn cứ cho authorization của API khác.
- Trace ID không chứa token, dữ liệu cá nhân hoặc chi tiết hàng đợi nhạy cảm.

## Performance note

- Luồng dự kiến cần tổng hợp nhiều bộ đếm; contract không nêu SLA, cache, timeout hay chính sách stale data.
- Chưa thể xác định chi phí truy vấn của bốn bộ đếm có nguồn `SOURCE_REQUIRED`.
