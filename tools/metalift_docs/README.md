# Công cụ kiểm định tài liệu Meta Lift

Các tập lệnh chỉ dùng thư viện chuẩn của Python. Chạy lệnh tại thư mục gốc workspace.

## Kiểm định

```bash
python -m unittest tools.metalift_docs.test_validate
python tools/metalift_docs/validate.py
```

`validate.py` kiểm tra cấu trúc XML Draw.io, số lượng mã mô hình, liên kết nội bộ, bảo toàn nguồn và một số điều kiện nghiệp vụ. Kết quả cấu trúc đạt không có nghĩa biểu đồ đã được render hoặc phê duyệt.

## Manifest baseline

Sau khi hoàn tất nội dung và chạy kiểm định, tạo manifest mã băm:

```bash
python tools/metalift_docs/build_manifest.py
```

Manifest ghi mã băm của tài liệu, công cụ và nguồn BD/V1.0 được bảo vệ, cùng phiên bản, phạm vi, số trang và kết quả kiểm định. Manifest loại trừ chính nó, `VerificationResults.json`, `ApprovalRecord.md` và `AcceptanceChecklist.md`; hai hồ sơ trạng thái động được kiểm tra riêng để không tạo vòng lặp digest khi phê duyệt.

## Cổng phát hành chính thức

```bash
python -m tools.metalift_docs.release_check --root . --target controlled-reference
# Chỉ dùng mục tiêu approved-baseline sau khi có phê duyệt đúng digest và phạm vi.
python -m tools.metalift_docs.release_check --root . --target approved-baseline
```

`--root` là thư mục gốc workspace chứa `docs/diagrams` và `tools/metalift_docs`. Mã thoát `0` nghĩa là mọi cổng của mục tiêu đã chọn đều đạt. Mã thoát `2` nghĩa là ứng viên chưa sẵn sàng; đầu ra JSON liệt kê từng điểm chặn. Cả hai mục tiêu đều yêu cầu render Draw.io đạt và kiểm tra SHA-256 ghi trong `ApprovalRecord.md` khớp chính xác byte của `BaselineManifest.json`; `controlled-reference` cần cho phép phát hành nội bộ có phạm vi và manifest, còn `approved-baseline` cần phê duyệt baseline gắn đúng digest và phạm vi.

Validator có kiểm tra hồi quy cho trường hợp digest phê duyệt khớp, sai và bị thiếu:

```bash
python -m unittest tools.metalift_docs.test_validate
```

## Tạo lại bộ V1.1 ban đầu

`build_v11.py` tạo lại scaffold V1.1 từ V1.0 và BD nguồn. Tập lệnh mặc định từ chối ghi đè khi đã có tài liệu ứng viên. Chỉ dùng `--overwrite-active-candidate` trên bản làm việc đã khôi phục có chủ đích; thao tác này xóa các hiệu chỉnh sau lần tạo ban đầu. Sau đó phải rà soát và áp dụng lại toàn bộ quyết định/chỉnh sửa từ hồ sơ hiện hành; `apply_confirmed_decisions.py` chỉ cập nhật một số nhãn Draw.io đã ánh xạ, không khôi phục toàn bộ trạng thái.

`apply_confirmed_decisions.py` cập nhật các nhãn Draw.io được liệt kê tường minh trong script. Chỉ chạy sau khi đã tạo lại scaffold sạch; sau đó đối chiếu với phiếu xác nhận, `DecisionLog.md`, Markdown và các quyết định chưa được script tự động hóa.

## Rà soát trực quan

Khi có sẵn renderer diagrams.net cục bộ theo chính sách môi trường, mở từng trang trong mỗi tệp Draw.io V1.1, đối chiếu với Markdown tương ứng và ghi phiên bản ứng dụng, người rà soát, mã trang, kết quả và bằng chứng vào `docs/diagrams/verification/RenderReview.md`. Phân tích XML không thay cho QA trực quan. Không tải biểu đồ lên dịch vụ bên ngoài hoặc cài renderer nếu chính sách dự án chưa thay đổi.
