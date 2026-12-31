
# Meta Lift — Agent Context Index

`AGENTS.md` là router context cấp repository, chịu trách nhiệm điều hướng Agent đến các tài liệu kiến trúc, quy tắc, quy trình và kỹ năng chuyên biệt.

Agent phải đọc và tuân thủ các context liên quan trước khi thực hiện tác vụ. Chỉ nạp context cần thiết, không nạp toàn bộ tài liệu mặc định.

## Architecture

- [Architecture Context](./architechture/init.md): Kiến trúc, cấu trúc và tiêu chuẩn kỹ thuật của dự án.

## Documentation candidate

- [Documentation Index](../docs/INDEX.md): current V1.2 review candidate and source order.
- [Agent Reference Guide](../docs/AgentReference.md): task-specific reading routes and evidence boundaries.

## Rules

Các quy tắc và ràng buộc bắt buộc trong quá trình làm việc.

- [Quy tắc Backend](./rules/backend/code-style.md): quản lý constants qua Settings và yêu cầu comment tiếng Việt cho class/hàm.
- [Quy tắc Mobile Database](./rules/mobile/database.md): schema tập trung, CRUD SQLite tổng quát và query riêng theo từng bảng.
- [Quy tắc Mobile Configuration](./rules/mobile/configuration.md): dùng một instance `Setting` dùng chung để đọc `.env` và constant runtime.
- [Luồng API và dữ liệu Mobile](./rules/mobile/api-flow.md): endpoint constants, service trả RAW, controller xử lý và screen hiển thị.
- [Quy tắc Mobile State](./rules/mobile/state-management.md): dùng `setState()` cho state giao diện và constructor injection cho dependency.

## Workflows

- [Workflow dự án](./workflows/project-workflow.md) bắt buộc cho mọi task, từ đọc BD và kiểm tra dev3 đến xác định phạm vi, triển khai, kiểm thử và bàn giao.

## Skills

Các kỹ năng chuyên biệt được sử dụng theo yêu cầu của tác vụ.

- [metalift-production-readiness](./skills/metalift-production-readiness/SKILL.md) hướng dẫn kiểm thử các luồng nghiệp vụ trên điện thoại thật và đánh giá mức độ sẵn sàng phát hành Meta Lift.
- [apple-liquid-glass](./skills/apple-liquid-glass/SKILL.md) hướng dẫn nguyên tắc Apple Liquid Glass và cách áp dụng theo nền tảng, gồm Flutter.
- [metalift-design-system](./skills/metalift-design-system/SKILL.md) tiêu chuẩn thiết kế Apple Liquid Glass nội bộ của Meta Lift (tokens, components, 3 tầng hiệu năng POCO C40 và checklist review UI).
