# Câu hỏi cần chốt — DD API AD01

## Cách dùng tài liệu này

Mỗi mục chỉ hỏi một việc cần chọn. Chọn A, B, C hoặc D; nếu chưa phù hợp, ghi phương án riêng ở dòng “Khác — tự viết”.

Trong bản nháp hiện tại, phương án A đang được dùng tạm để mô tả cách API có thể hoạt động. Đây là suy diễn, không phải lựa chọn người dùng đã xác nhận hay quyết định dữ liệu đã phê duyệt.

Các câu hỏi không ngăn việc tạo bản nháp. Cần chốt trước khi dùng tài liệu này để triển khai.

## Q-AD01-01 — Hệ thống nên lấy phạm vi Admin và nhóm Sale được quản lý từ đâu?

**Nói đơn giản:** Phạm vi cho biết Admin có thể quản lý toàn hệ thống hay chỉ một nhóm Sale. Nguồn nào nên cung cấp phạm vi này và danh sách Sale đó?

**Vì sao cần chọn:** Quyết định này cho biết hệ thống lưu các thông tin đó ở đâu và cập nhật thế nào khi quyền thay đổi.

**Nguồn đã kiểm tra:** [Đặc tả API Admin](../../lists/apis/admin.md), [Class Diagram V1.1 — Q13](../../diagrams/Class/MetaLift_ClassDiagram_v1.1.md) và [bản thiết kế bảng ứng viên](../../../infra/metalift_schema.sql). Q13 còn mở; bản thiết kế bảng hiện tại chưa có trường hoặc quan hệ cho phạm vi Admin và Sale được giao.

**Tình trạng:** Không chặn bản nháp; cần chốt trước khi hoàn thiện cấu trúc dữ liệu hoặc triển khai.

### Lựa chọn

- **A. Phần phân quyền phía máy chủ cung cấp phạm vi và danh sách Sale hiện hành. — Khuyến nghị.** Chưa cần giả định thêm bảng; cần xác định nguồn mà phần này đọc.
- **B. Lưu phạm vi và danh sách Sale trong cơ sở dữ liệu.** Cần duyệt bảng và cách liên kết dữ liệu trước khi sửa cấu trúc.
- **C. Đưa phạm vi và danh sách Sale vào mã truy cập khi đăng nhập.** Cần đổi quy ước mã truy cập; quyền mới có thể chưa có hiệu lực cho đến khi người dùng đăng nhập lại.
- **D. Chưa chọn nguồn.** Ghi rõ chưa biết hệ thống sẽ đọc từ bảng hay dịch vụ nào và chưa chốt tài liệu để triển khai.
- **Khác — tự viết:** Ghi nguồn khác và cách cập nhật khi quyền thay đổi.

**Khuyến nghị:** A, vì chưa có cấu trúc dữ liệu được duyệt cho các thông tin này và đặc tả đã nhắc tới dịch vụ xác thực chung. Đây là suy diễn, chưa được xác nhận.

**Câu trả lời:** Chọn A, B, C, D hoặc ghi phương án khác.

## Q-AD01-02 — Ai kiểm tra tài khoản Admin còn được đăng nhập?

**Nói đơn giản:** Khi tài khoản bị khóa hoặc lần đăng nhập hết hạn, API biết điều đó bằng cách nào?

**Vì sao cần chọn:** Cách kiểm tra quyết định có cần thêm trường “đang hoạt động” vào dữ liệu tài khoản hay không và việc khóa tài khoản có hiệu lực nhanh đến mức nào.

**Nguồn đã kiểm tra:** Đặc tả API Admin yêu cầu mã truy cập Bearer do dịch vụ xác thực chung Meta Lift cấp. [bản thiết kế bảng ứng viên](../../../infra/metalift_schema.sql) hiện chưa có cột trạng thái tài khoản.

**Tình trạng:** Không chặn bản nháp; cần chốt trước khi hoàn thiện cách kiểm tra đăng nhập.

### Lựa chọn

- **A. Dịch vụ xác thực kiểm tra mã đăng nhập và trạng thái tài khoản. — Khuyến nghị.** Không tự thêm cột mới; phù hợp với đặc tả hiện tại.
- **B. Thêm trường tài khoản đang hoạt động hoặc bị khóa vào cơ sở dữ liệu.** Cần duyệt thay đổi dữ liệu và cách đồng bộ trạng thái.
- **C. Chỉ dùng mã đăng nhập có thời hạn ngắn, không kiểm tra tài khoản mỗi lần gọi.** Đơn giản hơn, nhưng việc khóa tài khoản có thể chậm có hiệu lực.
- **D. Chưa chọn cách kiểm tra.** Ghi rõ cách xác minh còn chưa quyết định và chưa chốt tài liệu để triển khai.
- **Khác — tự viết:** Ghi cách kiểm tra khác và thời gian dự kiến để việc khóa có hiệu lực.

**Khuyến nghị:** A, vì đặc tả đã xác định có dịch vụ xác thực chung. Tài liệu hiện chưa cho biết cách dịch vụ đó kiểm tra tài khoản bị khóa.

**Câu trả lời:** Chọn A, B, C, D hoặc ghi phương án khác.

## Q-AD01-03 — API nên trả tên vai trò là Admin hay ADMIN?

**Nói đơn giản:** Đặc tả API hiện dùng chữ Admin, còn bản thiết kế bảng ứng viên lưu vai trò là ADMIN. Có giữ hai cách viết này và quy đổi giữa chúng không?

**Vì sao cần chọn:** Đổi giá trị trả về có thể làm ứng dụng hiện tại không nhận diện được vai trò.

**Nguồn đã kiểm tra:** [Đặc tả API Admin](../../lists/apis/admin.md) định nghĩa giá trị trả về là Admin; [bản thiết kế bảng ứng viên](../../../infra/metalift_schema.sql) dùng ADMIN.

**Tình trạng:** Không chặn bản nháp; cần chốt trước khi hoàn thiện cách đổi tên vai trò giữa dữ liệu lưu và dữ liệu trả về.

### Lựa chọn

- **A. Giữ API trả Admin và quy đổi từ ADMIN khi đọc dữ liệu. — Khuyến nghị.** Không đổi đặc tả hiện tại.
- **B. Đổi API để trả ADMIN.** Cần cập nhật đặc tả và các ứng dụng dùng giá trị Admin.
- **C. Dùng một danh mục chung để đổi tên vai trò lưu trong dữ liệu sang tên API trả về.** Giữ nguyên API nhưng cần chọn nơi quản lý danh mục đó.
- **D. Chưa chốt cách đổi tên.** Ghi rõ cách chuyển đổi còn chưa quyết định và chưa chốt tài liệu để triển khai.
- **Khác — tự viết:** Ghi quy ước vai trò khác và phạm vi ứng dụng cần cập nhật.

**Khuyến nghị:** A, vì khớp giá trị đã công bố trong đặc tả API và tránh thay đổi giao diện.

**Câu trả lời:** Chọn A, B, C, D hoặc ghi phương án khác.

## Q-AD01-04 — Danh sách quyền API trả về sẽ được dùng như thế nào?

**Nói đơn giản:** API trả danh sách quyền để ứng dụng biết nên hiện chức năng nào. Có cần công bố đầy đủ và giữ ổn định mọi giá trị trong danh sách không?

**Vì sao cần chọn:** Ứng dụng có thể dùng danh sách để dựng giao diện; máy chủ vẫn phải tự kiểm tra quyền trước khi cho phép thao tác.

**Nguồn đã kiểm tra:** [Đặc tả API Admin](../../lists/apis/admin.md) nói danh sách quyền chỉ hỗ trợ giao diện và máy chủ vẫn tự kiểm tra. Các giá trị trong ví dụ không phải danh sách đầy đủ.

**Tình trạng:** Không chặn bản nháp; cần chốt trước khi ứng dụng dựa vào từng giá trị quyền cụ thể.

### Lựa chọn

- **A. Trả các quyền Admin hiện có để ứng dụng tham khảo; máy chủ vẫn kiểm tra từng API. — Khuyến nghị.** Giữ đặc tả hiện tại và không xem ví dụ là danh sách đầy đủ.
- **B. Công bố toàn bộ quyền và quy định cấp Admin nào có quyền nào.** Cần hoàn thiện quy tắc phân quyền theo vai trò và duy trì danh sách đó.
- **C. Tính danh sách quyền chỉ từ hai cấp GLOBAL hoặc SALES_MANAGER.** Đơn giản hơn nhưng có thể cấp quá nhiều hoặc quá ít quyền.
- **D. Giữ danh sách quyền nhưng chưa chốt ý nghĩa từng giá trị.** Ứng dụng chưa được dùng các giá trị cụ thể để quyết định quyền truy cập.
- **Khác — tự viết:** Ghi cấu trúc hoặc cách quản lý quyền mong muốn.

**Khuyến nghị:** A, vì đặc tả hiện tại mô tả danh sách này là thông tin hỗ trợ giao diện. Danh sách quyền cụ thể vẫn chưa được chốt.

**Câu trả lời:** Chọn A, B, C, D hoặc ghi phương án khác.

## Q-AD01-05 — API nên báo lỗi gì khi thiếu tài khoản hoặc không xác định được quyền?

**Nói đơn giản:** Nếu người dùng đã đăng nhập nhưng tài khoản không tồn tại hoặc hệ thống không biết họ được quản lý phạm vi nào, ứng dụng nên báo cần đăng nhập lại, thiếu quyền hay lỗi hệ thống?

**Vì sao cần chọn:** Cách báo lỗi quyết định ứng dụng có yêu cầu đăng nhập lại, báo người dùng thiếu quyền hay yêu cầu thử lại sau.

**Nguồn đã kiểm tra:** [Chuẩn response](../../lists/core/responses.md) và [danh mục mã lỗi](../../lists/core/business_codes.md) có 401 (phiên không hợp lệ), 403 (không có quyền), 404 (không tìm thấy) và 500 (lỗi máy chủ). Đặc tả Admin chưa quy định trường hợp thiếu tài khoản hoặc phạm vi quyền.

**Tình trạng:** Không chặn bản nháp; cần chốt trước khi thống nhất cách báo lỗi của dịch vụ xác thực.

### Lựa chọn

- **A. Phiên không hợp lệ trả 401 (cần đăng nhập lại); đã đăng nhập nhưng không phải Admin hoặc không xác định được quyền trả 403 (không được phép). — Khuyến nghị.** Dùng ML-AUTH-003 và ML-AUTH-004, không cho truy cập khi quyền chưa rõ.
- **B. Không tìm thấy hồ sơ tài khoản trả 404; sai quyền trả 403.** Ứng dụng nhận biết riêng trường hợp thiếu tài khoản.
- **C. Mã đăng nhập không hợp lệ trả 401; dữ liệu quyền sai hoặc thiếu trả 500.** Xem dữ liệu quyền không nhất quán là lỗi máy chủ.
- **D. Chưa chọn cách báo lỗi.** Ghi rõ phần xử lý còn chờ quyết định và chưa chốt tài liệu để triển khai.
- **Khác — tự viết:** Ghi mã lỗi và cách ứng dụng nên xử lý.

**Khuyến nghị:** A, vì phân biệt được phiên không hợp lệ với người đã đăng nhập nhưng không có quyền, đồng thời dùng mã lỗi đã có. Gán ML-AUTH-003 cho trường hợp thiếu hồ sơ vẫn là suy diễn.

**Câu trả lời:** Chọn A, B, C, D hoặc ghi phương án khác.

## Mã nghiệp vụ

Các phương án trên chỉ dùng business code đã có trong [business_codes.md](../../lists/core/business_codes.md). Không phát sinh BUSINESS_CODE_DELTA.md.
