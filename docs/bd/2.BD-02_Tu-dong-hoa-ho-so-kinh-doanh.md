# BD-02 — Tự động hóa hồ sơ kinh doanh và kỹ thuật

**Trạng thái:** Đặc tả triển khai theo yêu cầu khách hàng. Biểu mẫu thương mại đang chờ khách hàng cung cấp và duyệt.

**Mã yêu cầu:** HS-01 đến HS-08

**Đối tượng:** Admin, Sale, Kỹ thuật, Trưởng phòng Kỹ thuật, Kế toán.

### Tình trạng triển khai

Đợt code đầu đã có API và Mobile cho bảng giá, phương án nhiều thang, bản vẽ sơ bộ, báo giá, yêu cầu hợp đồng từ báo giá, file hợp đồng dự thảo, đề nghị thanh toán, phiếu xác nhận khoản thu, hồ sơ pháp nhân và theo dõi tài liệu. Migration, E2E QA và deploy chưa được xác nhận hoàn tất trong worktree này.

Quy trình đo thực tế từng thang, tạo bản vẽ sửa đổi và Trưởng phòng Kỹ thuật duyệt bản vẽ chính thức còn là hạng mục cần hoàn thiện. Cần khách cung cấp BM-02..BM-05 và mẫu bản vẽ để chốt cách ánh xạ số đo, nguồn bằng chứng và quy tắc duyệt. Các file DOCX/PDF hiện là mẫu đề xuất có nhãn dự thảo; chưa thay biểu mẫu chính thức của khách.

## 1. Mục tiêu

Liên kết phương án thang máy, báo giá, hợp đồng, bản vẽ và chứng từ thanh toán với hồ sơ khách hàng cùng dự án. Nhân viên nhập thông tin một lần, hệ thống tính toán và tạo tài liệu có lịch sử phiên bản.

Hệ thống tạo bản vẽ phương án sơ bộ từ cấu hình và số đo. Kỹ thuật tiếp nhận phương án sau khi ký, cập nhật số đo thực tế và gửi bản vẽ chính thức để Trưởng phòng Kỹ thuật duyệt.

## 2. Phạm vi yêu cầu

| Mã | Yêu cầu | Kết quả |
|---|---|---|
| HS-01 | Quản lý bảng giá có phiên bản | Giá cấu hình, hạng mục, quy tắc áp dụng, VAT và thời hạn hiệu lực |
| HS-02 | Lập phương án thang máy | Một báo giá có một hoặc nhiều thang, mỗi thang có cấu hình riêng |
| HS-03 | Dựng bản vẽ tự động | PDF mặt bằng và mặt cắt có kích thước, nguồn số đo và phiên bản |
| HS-04 | Tạo và duyệt báo giá | Tính tiền theo bảng giá, lưu lịch sử và xuất Word/PDF |
| HS-05 | Tạo hợp đồng tự động | Hỗ trợ hợp đồng từ báo giá được khách chấp thuận và luồng trực tiếp hiện có |
| HS-06 | Tạo đề nghị thanh toán | Tạo nháp ở đúng mốc QT-KT-01, có thể kiểm tra, giao Sale gửi khách |
| HS-07 | Xác nhận khoản thu | Kế toán đối soát khoản thực nhận và hệ thống tạo phiếu Word/PDF |
| HS-08 | Quản lý hồ sơ | Tìm, xem, tải, chia sẻ và tra lịch sử theo quyền |

## 3. Bảng giá và tính báo giá

Admin quản lý bảng giá theo phiên bản. Phiên bản chứa loại thang, tải trọng, số tầng, điểm dừng, vật liệu, thiết bị, hạng mục bổ sung, đơn giá trước VAT và thuế suất. Chỉ Admin được kích hoạt giá áp dụng.

Backend là nơi tính giá. Mọi chiết khấu của Sale phải có số tiền VND và lý do. Tiền lưu bằng VND nguyên. Mỗi báo giá lưu bản chụp tên, số lượng, đơn giá, chiết khấu, thuế suất và tổng tiền tại thời điểm lập.

    Thành tiền dòng = Số lượng × Đơn giá
    Giá tính VAT = Tổng trước giảm giá − Chiết khấu
    VAT = Làm tròn (Giá tính VAT × Thuế suất)
    Tổng báo giá = Giá tính VAT + VAT

Tính tiền dùng quy tắc ROUND_HALF_UP đến đồng. Báo giá hiển thị tổng tiền bằng số và chữ, thời hạn hiệu lực, thông số từng thang, hạng mục, thuế, chiết khấu và điều kiện thanh toán.

Sale trình Admin duyệt từng phiên bản. Yêu cầu sửa hoặc từ chối phải có lý do. Sale không thể sửa phiên bản đã duyệt, phát hành lại hoặc hết hiệu lực. Muốn điều chỉnh, Sale tạo phiên bản mới và trình duyệt lại. Thay đổi bảng giá không sửa báo giá đã lưu.

Khách đồng ý báo giá được ghi nhận cùng thời điểm và bằng chứng nếu có. Chỉ báo giá được duyệt, còn hiệu lực và được khách chấp thuận mới được liên kết khi tạo yêu cầu hợp đồng.

## 4. Phương án và bản vẽ

Một phương án gồm một hoặc nhiều thang. Mỗi thang có loại thang, tải trọng, tốc độ, số tầng, điểm dừng, giếng thang, kích thước PIT và OH, cửa, hành trình, cabin, động cơ, vật liệu và tùy chọn. Đơn vị kích thước là mm.

Hệ thống dựng PDF sơ bộ gồm mặt bằng giếng thang và mặt cắt đứng. Bản vẽ ghi kích thước, hướng cửa, tầng, PIT, OH, mã hồ sơ, phiên bản, ngày tạo, người tạo và nhãn “BẢN VẼ SƠ BỘ — KHÔNG DÙNG ĐỂ THI CÔNG”. Thiếu kích thước bắt buộc thì chỉ lưu nháp và thông báo trường còn thiếu.

Sau khi hợp đồng ký, Kỹ thuật kế thừa phương án. Kỹ thuật cập nhật số đo thực tế riêng cho từng thang theo BM-02 đến BM-05 và nguồn số đo. Hệ thống tạo phiên bản bản vẽ sửa đổi. Trưởng phòng Kỹ thuật duyệt bản vẽ chính thức do nhân viên hoặc nhà máy cung cấp. Số đo chưa được duyệt không tự vượt các cổng QT-KT-01.

Nhiều thang tại một hợp đồng dùng chung địa chỉ công trình, tiến độ QT-KT-01 và lịch thanh toán. Thông số, bản vẽ và số đo được lưu riêng theo từng thang. Hệ thống không giả định rằng các thang có cấu hình giống nhau.

## 5. Hợp đồng

Sale có thể tiếp tục lập yêu cầu hợp đồng trực tiếp theo luồng hiện tại. Nếu chọn báo giá, hệ thống kế thừa khách hàng, phương án, hạng mục, tổng sau VAT và lịch thanh toán. Admin tiếp tục duyệt yêu cầu theo luồng hiện tại.

Sau khi yêu cầu được duyệt và Sale lập lịch ký, hệ thống tạo hồ sơ hợp đồng Word/PDF từ phiên bản nội dung đã được duyệt. Hệ thống không xem việc tạo hoặc tải file là đã ký. Sale phải xác nhận ký theo luồng hiện có và cung cấp ảnh hợp lệ.

Khi Sale xác nhận ký, giá trị báo giá được liên kết với hợp đồng. Giá trị này không thay đổi qua API nhập thủ công. Hợp đồng lập trực tiếp hoặc hợp đồng cũ chưa có giá vẫn có thể tiếp tục nhập giá theo quy tắc hiện có.

## 6. Thanh toán

Áp dụng tiến độ được ghi trong QT-KT-01 Draft 2 cho phạm vi tính năng này.

| Mốc | Nội dung | Điều kiện |
|---|---|---|
| Cọc | 30.000.000 VND khi ký | Được trừ trong ngưỡng lũy kế 40% |
| Sản xuất | Đủ 40% giá trị hợp đồng tại L4 | Không đặt sản xuất trước khi kế toán xác nhận đủ |
| Giao hàng | Đủ 90% lũy kế trước khi giao thang | Đã ghi nhận và gửi đề nghị cho khách |
| Bàn giao | Đủ 100% khi kiểm định và bàn giao | Hoàn tất thu tiền rồi mới chuyển bảo trì |

Số tiền đề nghị tại mỗi mốc là ngưỡng lũy kế trừ tổng đã được Kế toán xác nhận. Backend làm tròn ngưỡng lên đến đồng, phù hợp logic thanh toán QT-KT-01 hiện tại. Không phát hành số tiền bằng hoặc nhỏ hơn 0. Nếu có khoản đang chờ đối soát, hệ thống cảnh báo và không tạo đề nghị trùng cho phần đó.

Hệ thống tự tạo nháp đề nghị sau khi ký, khi TP Kỹ thuật duyệt BM-05, khi công trình vào giai đoạn chuẩn bị giao hàng và khi BM-09 ghi nhận kiểm định đạt cùng bằng chứng bàn giao. Nháp 10% được tạo trước khi hoàn tất bước 14 vì bước này cần thu đủ tiền mới được đóng.

Kế toán kiểm tra và phát hành đề nghị, sau đó giao Sale gửi khách. Sale lưu bằng chứng đã gửi. Sale ghi khoản thực nhận kèm ngày nhận, mã giao dịch và chứng từ. Khoản ghi nhận ở trạng thái chờ đối soát. Khi Kế toán xác nhận, hệ thống phát hành phiếu xác nhận đã nhận đúng khoản đó, cập nhật số đã thu, số còn lại và điều kiện tiến độ. Tự động đối soát ngân hàng chưa thuộc phạm vi.

## 7. Vai trò, tài liệu và bảo mật

| Vai trò | Trách nhiệm |
|---|---|
| Admin | Quản lý bảng giá, thông tin công ty, mẫu tài liệu và duyệt báo giá/yêu cầu theo quyền hiện có |
| Sale phụ trách | Lập phương án, báo giá, yêu cầu hợp đồng, gửi khách và ghi khoản thu |
| Kỹ thuật phụ trách | Cập nhật số đo thực tế và tài liệu kỹ thuật theo công trình được giao |
| Trưởng phòng Kỹ thuật | Duyệt bản vẽ chính thức và số đo thuộc nghiệp vụ kỹ thuật |
| Kế toán | Kiểm tra, phát hành đề nghị và xác nhận khoản thực nhận |

Các mẫu BV-01, BG-01, HD-01, PL-01, DNTT-01, XNTT-01 được quản lý trong source theo phiên bản. Mẫu đề xuất chưa đối chiếu mẫu khách phải mang nhãn “DỰ THẢO — CHỜ XÁC NHẬN”. Admin nhập và duyệt thông tin công ty cùng tài khoản nhận tiền. Tài liệu chỉ được tải bởi người có quyền với hồ sơ liên quan.

Mặc định Sale tải và chia sẻ tài liệu chủ động từ điện thoại. Hệ thống lưu người gửi, thời gian, kênh và bằng chứng sau khi Sale xác nhận thao tác gửi. Không tự gửi hồ sơ ra ngoài.

## 8. Luồng chính

1. Sale lập phương án một hoặc nhiều thang từ Lead.
2. Sale nhập cấu hình. Backend chọn bảng giá và tính giá.
3. Hệ thống dựng bản vẽ sơ bộ và nháp báo giá.
4. Sale trình báo giá. Admin duyệt hoặc trả lại kèm lý do.
5. Sale chia sẻ báo giá cho khách, ghi nhận đồng ý và bằng chứng.
6. Sale tạo yêu cầu hợp đồng. Admin duyệt theo luồng hợp đồng hiện có.
7. Sale lập lịch ký. Hệ thống tạo hợp đồng và tài liệu ký.
8. Sale xác nhận ký với ảnh. Backend khởi tạo hợp đồng, khách hàng, dự án và giá trị từ báo giá.
9. Kỹ thuật tiếp nhận, khảo sát và cập nhật số đo, bản vẽ thực tế.
10. Tại từng mốc, hệ thống tạo nháp đề nghị, Kế toán kiểm tra, Sale gửi khách.
11. Sale ghi khoản thực nhận. Kế toán xác nhận, hệ thống tạo phiếu nhận tiền.
12. Hệ thống cập nhật điều kiện sản xuất, giao hàng, bàn giao và bảo trì theo QT-KT-01.

## 9. Nghiệm thu

- Bảng giá có phiên bản, phân quyền và không làm đổi báo giá lịch sử.
- Báo giá nhiều thang tính đúng số lượng, VAT, chiết khấu và tiền làm tròn.
- Bản vẽ sơ bộ thể hiện đúng số đo, tỷ lệ, chú thích, phiên bản và cảnh báo thi công.
- Báo giá và hợp đồng sinh được Word/PDF, mở được trên điện thoại và giữ đúng dữ liệu đã duyệt.
- Hợp đồng trực tiếp hiện tại vẫn hoạt động.
- Giá hợp đồng từ báo giá khớp chính xác tổng sau VAT.
- Cọc được trừ trong đợt 40%; các mốc 40%, 90% và 100% tính đúng theo tổng đã đối soát.
- Đề nghị 10% được tạo trước khi hoàn tất bước 14.
- Một lần kế toán xác nhận tạo tối đa một phiếu nhận tiền.
- Tệp không được truy cập qua tài khoản Sale, Kỹ thuật, Kế toán hoặc Khách hàng ngoài phạm vi được phép.
- Hệ thống phục hồi được lỗi worker sinh file mà không tạo chứng từ trùng.
- Người dùng thao tác được bằng các màn hình Mobile gắn với API đã triển khai.

## 10. Hồ sơ chờ khách hàng cung cấp

1. Bảng giá thực tế, đơn vị tính và công thức vượt cấu hình cơ sở.
2. Mẫu báo giá, hợp đồng, phụ lục, đề nghị thanh toán và xác nhận nhận tiền.
3. Mẫu bản vẽ và tiêu chuẩn kích thước cho từng loại thang.
4. Thuế suất, điều kiện thương mại, bảo hành và hiệu lực báo giá.
5. Tên pháp nhân, địa chỉ, mã số thuế, người ký và tài khoản ngân hàng.
6. Quy ước đánh số hồ sơ và cách khách muốn nhận tài liệu.
