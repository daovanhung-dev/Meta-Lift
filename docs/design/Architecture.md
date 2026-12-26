# Bối cảnh Kiến trúc Hệ thống — Meta Lift V1.2

**Document ID:** ML-ARCH-01 · **Trạng thái:** REVIEW_REQUIRED  
**Ranh giới bằng chứng:** sự hiện diện của tài liệu và source trong checkout; đây không phải bằng chứng triển khai.

## Thành phần quan sát được

| Phân hệ | Bằng chứng trong checkout | Phân loại | Điểm còn mở |
|---|---|---|---|
| Mobile | Flutter app trong mobile/ | Source hiện có | Chưa chứng minh nghiệm thu trên thiết bị thật hoặc luồng đa vai trò. |
| Backend | FastAPI trong backend/app/ | Source hiện có | Có route không chứng minh contract đã triển khai hoặc nghiệp vụ đã duyệt. |
| Database | SQL trong infra/migrations/ | Source migration | Không khẳng định mọi migration đã áp dụng ở bất kỳ môi trường nào. |
| Authentication | docs/lists/apis/auth.md và backend source | Bằng chứng thiết kế/source | Phạm vi quyền nghiệp vụ còn mở tại OI-Q13. |
| File và ảnh | Yêu cầu nhắc ảnh ký và dữ liệu hiện trường | Khoảng trống thiết kế | Storage, quyền truy cập, kiểm tra file và retention chưa được chốt. |
| Notification và scheduler | API catalog và source có mô tả workflow | Bằng chứng thiết kế/source | Giờ gửi, timezone, chống trùng, retry và delivery còn mở tại OI-Q07. |
| AI | BD mô tả phân tích Sale và luồng chỉ thị Admin | Yêu cầu nghiệp vụ | Phạm vi dữ liệu, cadence và quyền hành động còn mở tại OI-Q03/OI-Q12. |
| Telephony và chat | BD nhắc gọi/nhắn tin và khả năng ghi âm gọi trong app | Yêu cầu nghiệp vụ | Provider, consent, transport, retention và quyền truy cập còn mở tại OI-Q02. |
| Web application | Context hiện tại không xác lập web product | Chưa xác định | Không suy ra sản phẩm web từ API catalog. |

## Ranh giới hệ thống

Kiến trúc và quy tắc triển khai được định tuyến qua [.agents/INDEX.md](../../.agents/INDEX.md), [architecture context](../../.agents/architechture/init.md) và [project workflow](../../.agents/workflows/project-workflow.md). Quy tắc Mobile, Backend và triển khai tiếp tục nằm trong các tài liệu canonical này.

Phạm vi nghiệp vụ trực tiếp của BD gồm: tiếp nhận dữ liệu khách, Sale chăm sóc và ghi nhận ký, bàn giao dự án, khảo sát/xây dựng tới OH, lắp đặt, nhắc bảo trì/bảo hành và AI hỗ trợ Admin. Entity logic, xử lý bất đồng bộ và nhà cung cấp ngoài chưa được cố định bởi tài liệu này.

## Bằng chứng runtime và release

Kiểm tra health của dev3 là ảnh chụp trạng thái môi trường tại thời điểm kiểm tra; không thay thế kiến trúc hoặc nghiệm thu release. Xem [Verification Results](../verification/VerificationResults.json). Task tài liệu này không thay đổi dịch vụ.
