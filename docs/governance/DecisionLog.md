# Decision Log — Meta Lift

**Document ID:** ML-DEC-01 · **Status:** Updated with Owner Decisions (`forms.md`, 2026-12-31)

| ID | Trạng thái | Ghi nhận | Nguồn / giới hạn |
|---|---|---|---|
| DEC-001 | APPLIED | Bảo toàn `docs/bd/0.bd.md` (tên cũ `docs/bd/bd.md`) và UML V1.0/V1.1; V1.2 là review candidate. | Chỉ thị task; không đổi nghiệp vụ. |
| DEC-002 | APPLIED | Ưu tiên BD gốc, sau đó quyết định có thẩm quyền; UML/API/source không tự nâng thành yêu cầu nghiệp vụ. | Master plan. |
| DEC-003 | APPLIED | Lịch sử trạng thái V1.2 trước khi có phê duyệt `forms.md` (2026-12-31). | Master plan và kiểm kê repo. |
| DEC-004 | APPLIED | Giới hạn phạm vi của đợt chuẩn hóa docs V1.2 trước đó. | Master plan. |
| DEC-005 | SUPERSEDED | Q01–Q13 lịch sử không có trong checkout; được thay thế bằng quyết định trực tiếp tại DEC-011 (`forms.md` Bảng 7). | `OI-QA-001` đã chốt. |
| DEC-006 | APPLIED | V1.0/V1.1 được giữ lịch sử; V1.2 là bộ ứng viên hiện hành trong Index. | Quyết định versioning. |
| DEC-007 | APPLIED | V1.2 UML kế thừa nội dung V1.1 và giữ trang cảnh báo provenance. | Lịch sử V1.2. |
| DEC-008 | APPLIED | State overview chỉ biểu diễn pha BD; chi tiết state thực thi đối chiếu source & quyết định DEC-011. | DEC-011. |
| DEC-009 | APPLIED | Validator/manifest/release check dùng inventory hiện tại. | Phạm vi tooling. |
| DEC-010 | APPROVED | Phê duyệt `1.QT-KT-01` (từ Dự thảo lần 2 ngày 26/12/2026) áp dụng cho bản v1; phê duyệt seed & kích hoạt mẫu lắp đặt `GLASS`/`MASONRY` (`QT-KT-01-V1`) và danh mục `BM-11` chuẩn (`GLASS`: 10 mục, `MASONRY`: 9 mục — bỏ mục khung/kính). | `forms.md` Bảng 6A & 6B; Người duyệt: Ông Đinh Hữu Tuấn — Giám đốc (2026-12-31). |
| DEC-011 | APPROVED | Chốt các quy tắc P0 thay thế hồ sơ Q01–Q13 bị thiếu (`OI-QA-001`, `OI-M01`, `OI-M02`, `OI-Q01..Q13`): luồng `Lead → Quotation → ContractRequest → Contract → Project → Site (16 bước QT-KT-01)`; AI chỉ hỏi & chờ chỉ thị Admin; ảnh ký HĐ JPEG/PNG ≤ 10MB idempotent; nhắc lịch `Asia/Ho_Chi_Minh` (`D-3..D-1` khảo sát, `D-3..D-0` bảo trì lúc `09:00`); GPS check-in ≤ `50m` + ngoại lệ Admin duyệt; đánh giá khách `1–5` sao 1 lần; bảo trì định kỳ `2 tháng/lần`; lưu trữ dữ liệu/ảnh/audit tối thiểu `5 năm`. | `forms.md` Bảng 7 (`ĐỒNG Ý`). |
| DEC-012 | APPROVED | Không coi việc render trực quan 46 trang Draw.io (`OI-DOC-004`) là điều kiện chặn Go-Live v1; rà soát tài liệu song song sau. | `forms.md` Bảng 7 (`OI-DOC-004 = A`). |
| DEC-013 | APPROVED | Chấp nhận cơ chế thông báo nền Android không dùng Firebase cho v1 (poll 3 giây foreground, WorkManager 15 phút background). | `forms.md` `SCP-01 = A`. |
| DEC-014 | APPROVED | Bổ sung luồng khách hàng tự đăng ký tài khoản (Họ tên, năm sinh, SĐT, tài khoản, mật khẩu tối thiểu 12 ký tự) → Admin duyệt và phân công Sale chăm sóc; khi Sale ký HĐ & bàn giao, liên kết trực tiếp tài khoản đã tồn tại thay vì tạo trùng. | `forms.md` `SCP-02`. |
| DEC-015 | APPROVED | Tính năng gọi điện VoIP & ghi âm trong app (`HO-10`) được hoãn sang giai đoạn nghiên cứu sau v1 (giữ gọi qua trình gọi mặc định + chat + ghi chú chăm sóc); ghi chú tại `docs/notes/VOIP_CALL_RECORDING_NOTE.md`. | `forms.md` `SCP-03`. |
| DEC-016 | APPROVED | Trong app **không có sự kiện thanh toán tiền trực tuyến và không lưu/hiển thị thông tin tài khoản ngân hàng**; chỉ hỗ trợ nhập liệu số tiền + tải ảnh bằng chứng + Kế toán xác nhận đối soát. Cập nhật thông tin pháp nhân `CÔNG TY TNHH THANG MÁY VÀ NỘI THẤT META` (`MST 0110997958`) + chân trang liên hệ `COM-08`; VAT 10%, hiệu lực báo giá 15 ngày, bảo hành 24 tháng; giữ mẫu đề xuất cho tới khi khách cung cấp file mẫu thật (`PRC-07`); hoãn pha `L4` sang sau v1 (`PRC-08 = A`). | `forms.md` Bảng 4 & Bảng 5 (`COM-01..08`, `PRC-01..08`). |
| DEC-017 | APPROVED | Mật khẩu SSH `dev3` được chủ dự án xác nhận công khai có chủ đích vì `dev3` chỉ là máy dev cho AI agent; toàn bộ secret/biến vận hành được đẩy ra `.env` để chủ dự án tự cấu hình khi đóng gói Docker sang server Production; giữ mật khẩu khởi tạo khách hàng do Sale tạo qua biến môi trường `CUSTOMER_INITIAL_PASSWORD` (mặc định `1234567890`). | `forms.md` `SEC-01`, `SEC-02`, `SEC-03`. |
| DEC-018 | APPROVED | Web PWA bật tại `https://metalift.s2w.click` với cấu hình same-origin linh hoạt để dễ đổi domain; CORS mặc định cùng origin; không yêu cầu cron backup/RPO-RTO trên `dev3`; phiên bản đóng gói Mobile mục tiêu `1.0.0+10` cho Android (APK + AAB) và chuẩn bị sẵn cấu hình iOS App Store (build `.ipa` thực hiện trên macOS/Xcode). | `forms.md` `INF-04`, `INF-05`, `INF-09`, `INF-10`, `SCP-04`, `SCP-05`. |
| DEC-019 | APPROVED | Sau khi hoàn tất E2E trên môi trường kiểm thử, làm sạch toàn bộ dữ liệu test trên DB `dev3`, chỉ giữ 1 tài khoản `admin` (`Admin`, scope `GLOBAL`) cùng 3 danh mục chuẩn đã duyệt (hồ sơ pháp nhân, mẫu lắp đặt `QT-KT-01-V1`, mẫu bảo trì `BM-11`). | `forms.md` `INF-06`, `INF-07`, `INF-08`. |
