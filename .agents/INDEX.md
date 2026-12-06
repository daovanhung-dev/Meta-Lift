# Meta Lift — chỉ mục agent context

`AGENTS.md` là router cấp repo. File này dẫn tới các quy tắc, quy trình và skill chuyên biệt; `docs/gui/init.md` là mục lục các tài liệu thiết kế hệ thống.

## Rules

- [Nguồn và trạng thái tài liệu](rules/source-authority.md): mức độ ưu tiên của nguồn, ứng viên, contract và DDL.
- [Bằng chứng và phạm vi](rules/evidence-and-scope.md): giới hạn tuyên bố, bảo toàn thay đổi và quản lý các quyết định chưa có nguồn.

## Workflows

- [Nạp context](workflows/load-context.md): kiểm tra trạng thái repo và chọn tài liệu cần đọc.
- [Cập nhật thiết kế hệ thống](workflows/update-system-design.md): truy vết BD qua sơ đồ và mô hình logic.
- [Cập nhật API contract](workflows/update-api-contract.md): thay đổi đặc tả API và đồng bộ các phần liên quan.
- [Rà soát tài liệu](workflows/review-documentation.md): kiểm tra liên kết, tính nhất quán và giới hạn kiểm định.

## Skills

- [load-metalift-context](skills/load-metalift-context/SKILL.md): nạp context toàn repo hoặc theo tác vụ.
- [maintain-metalift-design](skills/maintain-metalift-design/SKILL.md): cập nhật BD, sơ đồ và mô hình logic.
- [maintain-metalift-api](skills/maintain-metalift-api/SKILL.md): cập nhật API contract theo vai trò.

## Thứ tự sử dụng

1. Bắt đầu tại `AGENTS.md` và `docs/gui/init.md`.
2. Đọc rule áp dụng cho loại nguồn đang xử lý.
3. Dùng workflow tương ứng; chỉ nạp skill khi công việc khớp mô tả của skill.
4. Giữ các giới hạn về trạng thái nguồn và bằng chứng trong mọi kết quả.
