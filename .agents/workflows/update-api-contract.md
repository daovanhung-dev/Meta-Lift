# Workflow: cập nhật API contract

1. Chọn vai trò và đọc `docs/lists/core/requests.md`, `responses.md`, `business_codes.md` cùng API của vai trò liên quan.
2. Truy nguyên nghiệp vụ tới BD và sơ đồ hiện hành; đối chiếu các contract vai trò liền kề trước khi thêm hoặc đổi hành vi.
3. Cập nhật nhất quán catalog, request/response schema, quyền, trạng thái, lỗi, ví dụ và truy vết.
4. Không để Sale/Guest mặc định suy diễn biến thành sự kiện được BD xác nhận; giữ các mục Admin còn mở nếu chưa có nguồn quyết định.
5. Rà soát endpoint trùng, ví dụ lệch schema, mã lỗi chưa có, quyền vượt vai trò và liên kết hỏng.
