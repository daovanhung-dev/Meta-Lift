# Công cụ Tài liệu Meta Lift

Chạy lệnh từ thư mục gốc repository. Các công cụ chỉ kiểm tra tài liệu; không sửa source sản phẩm và không triển khai dịch vụ.

## Kiểm định và ghi kết quả

    python -m unittest tools.metalift_docs.test_validate
    python tools/metalift_docs/validate.py

Validator quét XML của mọi Draw.io hiện có, bốn cặp Markdown/Draw.io V1.2, mã requirement/trace/test, tham chiếu issue, đường dẫn/anchor Markdown và inventory trang render review. Công cụ ghi:

- docs/verification/VerificationResults.json
- docs/verification/QAReport.md
- docs/verification/RenderReview.md nếu chưa có hồ sơ; các trang mới được đánh BLOCKED

PASS cấu trúc không đồng nghĩa visual review, business approval, kiểm thử ứng dụng hoặc production readiness.

## Tạo và kiểm manifest review

Sau khi nội dung candidate và tool đã ổn định:

    python tools/metalift_docs/build_manifest.py
    python -m tools.metalift_docs.release_check --root .

Manifest lưu inventory/hash của tài liệu và tooling hiện tại; các hồ sơ kiểm soát được sinh động bị loại để tránh vòng lặp digest. Tạo lại manifest sau mỗi thay đổi trên file được quản lý. Release checker đối chiếu inventory/hash và liệt kê blocker; nó không tự tạo approval hoặc quyền phát hành. P0 còn mở, render chưa đạt hoặc thiếu approval đều giữ candidate ở NOT_READY.

## Legacy writer đã ngừng hoạt động

build_v11.py và apply_confirmed_decisions.py được giữ làm entrypoint tương thích nhưng từ chối ghi. Chúng phụ thuộc input không có trong checkout và có thể ghi đè candidate. Dùng workflow V1.2 hiện tại; không tái tạo V1.1 từ checkout này.

## Review trực quan

Render mọi trang V1.2 bằng renderer local được phép trước khi đánh PASS trong RenderReview.md. XML parse không chứng minh bố cục dễ đọc. Không upload biểu đồ dự án lên dịch vụ ngoài.
