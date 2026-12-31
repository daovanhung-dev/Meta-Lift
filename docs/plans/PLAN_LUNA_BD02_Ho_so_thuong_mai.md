# Kế hoạch Luna — BD-02 hồ sơ thương mại tự động

**Ngày lập:** 30/12/2026

**Tình trạng:** Thực hiện theo pha; chưa đủ điều kiện phát hành chính thức vì mẫu khách hàng chưa được cung cấp.

**Nguồn nghiệp vụ:** [BD-02](../bd/2.BD-02_Tu-dong-hoa-ho-so-kinh-doanh.md), [QT-KT-01 Draft 2](../bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md).

## Mục tiêu

Hoàn thiện luồng từ phương án thang máy tới báo giá, yêu cầu hợp đồng, hồ sơ ký và đề nghị thanh toán; giữ số tiền và lịch sử tài liệu có thể đối soát. Nhân viên Sale chủ động tải và gửi hồ sơ. Hệ thống không tự gửi tin, email hoặc lệnh chuyển tiền ra ngoài.

## Trạng thái bàn giao hiện tại

Các thay đổi đang có trong worktree đã bổ sung migration thương mại, API bảng giá/phương án/báo giá, tạo file Word/PDF qua worker, nối báo giá vào yêu cầu hợp đồng, tạo đề nghị theo các mốc QT-KT-01, phiếu xác nhận sau đối soát, hồ sơ pháp nhân Admin cấu hình, cùng màn hình Mobile Admin/Sale. Các thay đổi này chưa được nghiệm thu E2E hoặc triển khai dev3 ở thời điểm lập kế hoạch.

Mẫu báo giá, hợp đồng, bản vẽ, đề nghị thanh toán và phiếu xác nhận thật của khách chưa tìm thấy trong hồ sơ hiện có. File tự sinh hiện là mẫu đề xuất có nhãn dự thảo. Bản vẽ sơ bộ được sinh từ cấu hình Sale. Quy trình thu thập số đo thực địa riêng cho từng thang và duyệt bản vẽ chính thức chưa hoàn tất trong code hiện tại.

## Quy tắc phải giữ

1. Đọc `AGENTS.md`, `.agents/workflows/project-workflow.md`, `.agents/INDEX.md`, `docs/bd/0.bd.md`, BD-02 và các phần QT-KT-01 liên quan trước mỗi phiên làm việc.
2. Ghi nhận Git state trước khi sửa. Giữ nguyên file và thay đổi của người dùng; không commit hoặc revert ngoài phạm vi.
3. Giữ bảng giá và tài liệu có phiên bản. Báo giá lưu snapshot tiền, VAT, discount và dòng giá tại lúc lập.
4. Chỉ Sale phụ trách Lead/hợp đồng được tạo và chia sẻ hồ sơ; Admin toàn hệ thống duyệt bảng giá/báo giá; Kế toán đối soát, phát hành đề nghị và xác nhận tiền; Trưởng phòng Kỹ thuật duyệt số liệu kỹ thuật theo workflow.
5. Chỉ tạo tài liệu chính thức sau khi mẫu và thông tin pháp nhân được khách xác nhận. Khi thiếu mẫu, vẫn hiển thị nhãn dự thảo, không dùng thông tin pháp nhân hoặc điều khoản suy đoán.
6. Mọi bước thanh toán lấy giá trị hợp đồng và tổng tiền Kế toán đã xác nhận. Tiền cọc 30 triệu được trừ vào ngưỡng lũy kế 40%; tạo đề nghị giao hàng ở 90%; tạo đề nghị bàn giao ở 100% trước khi hoàn tất bước 14.
7. Không tự gửi tài liệu ra Zalo/email, không tự xác nhận giao dịch ngân hàng.
8. Dùng môi trường và tài khoản QA được chỉ định, dữ liệu `QA-` tổng hợp. Không dùng khách hàng, giao dịch hoặc bằng chứng ký thật cho test.

## Phân rã công việc

| Pha | Phụ trách | Đầu vào | Việc cần làm | Điều kiện hoàn tất |
|---|---|---|---|---|
| L0 — Nhận bàn giao | Luna | Worktree và file này | Kiểm tra nhánh, trạng thái Git, thay đổi đang có; mở đúng context và phân loại coding/fixbug/test/deploy. Lập danh sách file thuộc task. | Không mất hoặc lẫn thay đổi có sẵn; có scope và checklist baseline. |
| L1 — Chốt mẫu khách | Product + khách hàng | Bộ mẫu thật và dữ liệu pháp nhân | Thu mẫu DOCX/XLSX/PDF/DWG nếu có; chốt tên pháp nhân, mã số thuế, người ký, tài khoản nhận, đánh số chứng từ, VAT, bảo hành, bảo trì và hiệu lực. Đối chiếu sai khác với mẫu dự thảo. | Mỗi mẫu có chủ sở hữu, phiên bản, ngày hiệu lực và biên bản xác nhận; điều khoản còn thiếu được ghi BLOCKED. |
| L2 — Chốt cấu hình giá | Admin + Kế toán + Sale | Bảng giá thực tế | Đối chiếu mã hạng mục, loại thang, tải trọng, số tầng/điểm dừng, đơn vị, số lượng, chiết khấu, VAT, phụ phí và quy tắc ngoại lệ với `commercial_price_items`. | Bộ bảng giá QA được Admin duyệt; test tính tiền theo mẫu tính độc lập khớp từng dòng và tổng. |
| L3 — Hoàn thiện hợp đồng | Backend + Mobile | HD-01/PL-01 và quote flow | Rà soát liên kết quote → contract request → Admin approval → lịch ký. Đưa đầy đủ điều khoản đã duyệt, cấu hình từng thang, tiến độ, phụ lục và chỗ ký vào DOCX/PDF. Giữ luồng hợp đồng trực tiếp hiện tại. | Nội dung Word/PDF khớp snapshot; sai version, quote hết hạn hoặc chưa ACCEPTED bị chặn; file chưa ký không bị ghi nhận là đã ký. |
| L4 — Hoàn thiện bản vẽ chính thức | Kỹ thuật + Backend + Mobile | Mẫu bản vẽ và BM-02..BM-05 | Thiết kế dữ liệu số đo thực tế riêng cho từng thang; lưu nguồn biểu mẫu, người đo, thời gian và media evidence. Tạo bản sửa đổi sau đo đạc; gửi Trưởng phòng Kỹ thuật duyệt hoặc yêu cầu sửa. Chỉ khi duyệt mới đóng nhãn official và phát hành file. | Mỗi thang có drawing version, kích thước và provenance riêng; thiếu số đo/evidence không thể phát hành; bản chưa duyệt có watermark dự thảo. |
| L5 — Hoàn thiện thanh toán | Backend + Kế toán + Mobile | QT-KT-01 và DNTT-01/XNTT-01 | Kiểm tra số dư cọc, khoản chờ đối soát, request đã gửi, mốc 40/90/100, retries và đồng thời; hiện đề nghị, khoản thu, trạng thái phát hành và file xác nhận trên Mobile. | Không sinh trùng request/receipt; xác nhận idempotent; vượt tổng hợp đồng bị chặn; tạo 10% trước khi bước 14 đóng. |
| L6 — Quyền và file | Backend + Security | RBAC và media schema | Kiểm tra quyền tải mọi parent type: proposal, quote, contract, payment request và receipt. Rà soát storage key, no-store headers, hash, nhật ký share, và evidence ownership. Thêm retry có giới hạn/recovery cho worker chết giữa PROCESSING. | Negative tests cho Sale khác, Kỹ thuật, Customer, Admin giới hạn; file không public; stale jobs khôi phục không tạo phiên bản trùng. |
| L7 — Mobile E2E | Mobile + QA | API QA và tài khoản QA | Chạy flow theo role Admin, Sale, Kế toán, Kỹ thuật. Kiểm tra loading/empty/error, nhập nhiều thang, version, duyệt, tải file, xác nhận share và các lần thanh toán. Test màn hình desktop và viewport điện thoại. | Có checklist theo endpoint và role; ghi lại request thực tế, trạng thái dữ liệu và ảnh màn hình; lỗi trong phạm vi đã sửa và chạy lại. |
| L8 — Migration và dev3 | DevOps | Build đã qua QA | Kiểm tra SSH, service health, dung lượng và schema; sao lưu DB; xác minh migration chưa chạy; áp dụng đúng thứ tự; build server/worker; kiểm tra logs, health, checksum và hành vi API. Có cách quay lại source tương thích schema. | Health nội bộ/public đạt; schema objects/grants tồn tại; worker sinh được file; không có migration thất bại; lưu bằng chứng triển khai. |
| L9 — Nghiệm thu | Product + khách | Kết quả QA và bộ mẫu | Chạy acceptance matrix cuối cùng; đánh dấu rõ PASS/BLOCKED/NOT TESTED; xin khách duyệt mẫu và giá trước khi bỏ watermark dự thảo hoặc phát hành chính thức. | Biên bản nêu rõ phạm vi, phiên bản, bằng chứng, thiếu sót và chủ thể phê duyệt. |

## Trình tự thực hiện

1. Luna làm L0 và L6 trước khi phát triển tiếp: rà diff hiện tại, fix lỗi RBAC, versioning, worker recovery và trạng thái giao dịch.
2. Chạy kiểm tra source và unit tests. Chỉ sau khi đạt mới áp migration lên database QA riêng; backup QA trước khi đổi schema.
3. Chạy E2E qua UI trên QA bằng tài khoản và bản ghi tổng hợp. Xử lý các lỗi API, worker và Mobile trước khi chuyển pha.
4. Làm L1/L2 song song với L3/L4 ở mức có thể: không chờ mẫu để cải thiện flow, nhưng không điền nội dung/điều khoản thật bằng suy đoán.
5. Sau khi mẫu được xác nhận, hoàn tất renderer và mapping trường. Chạy đối chiếu file theo từng mẫu, rồi chạy lại E2E thanh toán và hợp đồng.
6. Deploy dev3 theo workflow: preflight, backup, migration, server/worker build, health, checksum, log và kiểm thử thực tế.
7. Bàn giao ma trận nghiệm thu cùng danh sách BLOCKED; không gọi mẫu đề xuất là mẫu chính thức.

## Ma trận nghiệm thu tối thiểu

| ID | Luồng | Kết quả mong đợi |
|---|---|---|
| LUNA-01 | Sale tạo phương án 1 và nhiều thang | Thông số từng thang độc lập, validate kích thước/tải trọng và lưu được phiên bản. |
| LUNA-02 | Tạo bản vẽ sơ bộ | PDF có mã/version, thông số, mặt bằng/mặt cắt, tiếng Việt và cảnh báo không dùng thi công; nhiều thang không bị cắt trang. |
| LUNA-03 | Tính báo giá | Backend tính đúng item bắt buộc, đơn giá theo tải trọng/số điểm dừng, discount, VAT và tổng. |
| LUNA-04 | Admin duyệt báo giá | Chỉ PENDING_APPROVAL được quyết định; yêu cầu sửa/từ chối cần lý do; tạo file sau duyệt. |
| LUNA-05 | Sale nhận báo giá | Tải DOCX/PDF có quyền; ghi nhận chia sẻ sau khi thực gửi; tạo hợp đồng chỉ với quote ACCEPTED và còn hạn. |
| LUNA-06 | Hợp đồng ký | Hợp đồng snapshot khớp quote; luồng trực tiếp cũ vẫn chạy; chỉ ảnh ký hợp lệ mới chuyển SIGNED. |
| LUNA-07 | Đề nghị thanh toán | Cọc, 40%, 90%, 100% trừ đúng khoản đã xác nhận và tránh khoản chờ/đang mở bị tính hai lần. |
| LUNA-08 | Đối soát và phiếu thu | Kế toán xác nhận đúng một lần tạo receipt document, cập nhật request và điều kiện QT-KT-01. |
| LUNA-09 | Bản vẽ thực tế | Mỗi thang có số đo provenance riêng; chỉ Trưởng phòng Kỹ thuật duyệt mới sinh bản chính thức. |
| LUNA-10 | Phân quyền | Tải file hoặc thao tác sai role/sai owner trả 403/404; không lộ thông tin ngoài phạm vi. |
| LUNA-11 | Worker phục hồi | Tài liệu queued được xử lý; lỗi có mã; worker restart không để PROCESSING vĩnh viễn hoặc sinh file trùng. |

## Bàn giao bắt buộc của Luna

- Danh sách file và migration đã sửa, cùng lý do.
- Kết quả Ruff format/check, mypy, backend tests, `flutter analyze`, `flutter test`, mobile build và thiết bị thật nếu có.
- Bằng chứng API/DB theo role trên QA, checksum Word/PDF và ảnh kiểm tra nội dung file.
- Preflight, backup ID/path, migration result, service status, health, checksum source/container và log sau deploy dev3.
- Danh sách trường mẫu khách còn thiếu, quyết định nghiệp vụ cần khách duyệt, và tiêu chí nào còn BLOCKED/NOT TESTED.
