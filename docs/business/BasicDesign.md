# Meta Lift — Basic Design V1.2

**Document ID:** ML-BD-01  
**Version:** 1.2 candidate  
**Status:** REVIEW_REQUIRED — chưa được phê duyệt  
**Business source:** [BD gốc](../bd/0.bd.md)  
**Decision evidence:** [Decision Log](../governance/DecisionLog.md) · [Open Issues](../governance/OpenIssues.md)

## 1. Mục tiêu và phạm vi

Meta Lift hỗ trợ hoạt động công ty thang máy từ tiếp nhận dữ liệu khách hàng, chăm sóc và ký hợp đồng, bàn giao dự án, khảo sát/xây dựng, lắp đặt đến bảo trì/bảo hành. Admin nhận thông tin vận hành và trợ lý AI rà soát tình hình, thông báo, hỏi và chờ chỉ thị Admin.

Tài liệu này chuẩn hóa nội dung có thể truy nguyên từ BD gốc. Đây là ứng viên kiểm duyệt, không thay thế hoặc sửa BD gốc. Chi tiết chỉ có trong UML/API V1.1 nhưng thiếu hồ sơ quyết định nguồn được đánh dấu chờ xác minh.

## 2. Vai trò

| Vai trò | Trách nhiệm được BD nêu |
|---|---|
| Admin | Nhận yêu cầu bàn giao, phân công kỹ thuật, nhận thông báo và đưa chỉ thị khi AI hỏi. |
| Sale | Nhận dữ liệu khách, chăm sóc, lưu cuộc trò chuyện, theo dõi gợi ý, ghi nhận ký hợp đồng và hỗ trợ bàn giao. |
| Kỹ thuật | Nhận dự án, lên lịch, khảo sát, đo đạc, cập nhật hiện trạng, theo dõi xây dựng/lắp đặt và nhận nhắc dịch vụ. |
| Khách hàng/chủ nhà | Đăng ký theo dõi dự án với hỗ trợ của Sale, xem/liên hệ kỹ thuật và đánh giá buổi làm việc. |

BD chưa định danh vai trò nhập dữ liệu khách hàng. AI được mô tả là chức năng hệ thống, không phải vai trò người dùng thứ năm.

## 3. Vòng đời nghiệp vụ

### 3.1 Tiếp nhận và chăm sóc
Nhân sự cung cấp hồ sơ khách gồm số điện thoại, họ tên, tuổi, địa chỉ, mục tiêu và đánh giá tiềm năng ban đầu. Sale chăm sóc qua gọi điện hoặc nhắn tin. Hệ thống lưu cuộc trò chuyện, đánh giá hoạt động chăm sóc có bằng chứng, phân loại tiềm năng, phân tích cảm xúc, đưa gợi ý tiếp cận và thông báo cho Sale. Nguồn dữ liệu, người nhập, tiêu chí/chất lượng AI, quyền truy cập hội thoại và lưu trữ còn cần xác nhận.

### 3.2 Ký hợp đồng
Khi Sale ký hợp đồng, hệ thống lưu nhật ký; Sale nhập ngày đến ký, xác nhận sau khi ký thực tế và chụp ảnh khi ký. BD gốc chưa mô tả cấu trúc yêu cầu tạo hợp đồng, vòng duyệt, xử lý ảnh không hợp lệ hoặc quan hệ vật lý với Project.

### 3.3 Bàn giao dự án và khảo sát ban đầu
Sau ký, Sale hỗ trợ khách cài app và đăng ký nhận dự án, gửi thông tin chủ nhà chi tiết cho Admin. Admin phân công kỹ thuật. Kỹ thuật lên lịch quan sát/đo đạc; Sale và chủ nhà nhận thông báo. Sale tiếp tục hỗ trợ đến khi khách liên hệ được kỹ thuật. Khách thấy thông tin kỹ thuật và có thể chủ động liên hệ; BD cho phép ghi âm nếu gọi qua app. Kỹ thuật khảo sát ban đầu, cập nhật thông tin/hiện trạng và lên lịch làm hố PIT.

### 3.4 Khảo sát và xây dựng đến OH
Hệ thống nhắc kỹ thuật trong ba ngày, mỗi ngày một lần. Kỹ thuật đến công trình, định vị/chỉ đường, đo đạc, cập nhật hiện trạng và hẹn lần kiểm tra tiếp theo. Khách đánh giá thái độ sau mỗi buổi. Chu trình lặp đến khi hoàn thiện OH; kỹ thuật hoàn thành báo cáo quá trình xây dựng. BD chưa xác định giờ/múi giờ gửi, điểm bắt đầu, tọa độ gốc, phép tính GPS, xử lý ngoại lệ hoặc mẫu báo cáo.

### 3.5 Lắp đặt
Kỹ thuật theo dõi dự án trong khoảng thời gian thỏa thuận với khách. Kỹ thuật phải hoàn thành các chỉ mục hệ thống trước khi mốc được coi là hoàn thành; danh mục chi tiết sẽ xác định sau. Sau khi lắp đặt xong, kỹ thuật chốt trên hệ thống.

### 3.6 Bảo trì/bảo hành
BD yêu cầu nhắc kỹ thuật trước ba ngày và nhắc mỗi ngày. Nguồn lịch, phân biệt bảo trì/bảo hành, chu kỳ và điều kiện hoàn tất chưa được mô tả đầy đủ.

### 3.7 Quản lý và AI
Admin nhận thông báo. AI rà soát tình hình, hỏi khi cần và chờ Admin chỉ thị. Phạm vi dữ liệu, tần suất, điều kiện hỏi và hành động sau khi nhận chỉ thị chưa được BD xác định; tài liệu này không cấp quyền tự hành động cho AI.

## 4. Nguyên tắc
- Chỉ yêu cầu gốc hoặc quyết định có bằng chứng xác nhận được coi là nghiệp vụ chính thức.
- Tài liệu API, UML và source giúp truy vết thiết kế/hiện trạng; không tự thay thế nguồn nghiệp vụ.
- Không suy ra bảng, endpoint, trạng thái lưu trữ, cardinality hoặc tiêu chuẩn nghiệm thu từ mô hình logic.
- Xem Readiness Matrix và Open Issues trước khi dùng chi tiết đang mở cho thiết kế triển khai.

## 5. Trạng thái
BD gốc tại docs/bd/0.bd.md được bảo toàn làm nguồn lịch sử. V1.2 này là bản chuẩn hóa ứng viên. Chỉ chuyển sang APPROVED khi người có thẩm quyền xác nhận nội dung và các quyết định P0 cần thiết.
