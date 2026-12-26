# Ma trận Bao phủ API — Meta Lift V1.2

**Document ID:** ML-API-MAP-01 · **Trạng thái:** REVIEW_REQUIRED  
Ma trận ghi nhận catalog thiết kế và source được lập chỉ mục. Nó không chứng nhận hành vi endpoint, runtime, authorization hoặc phê duyệt nghiệp vụ.

| Phân hệ | API catalog | Detailed DD | Bằng chứng màn hình Mobile | Trạng thái đối chiếu |
|---|---|---|---|---|
| Authentication | [Auth catalog](../lists/apis/auth.md) | Checkout hiện tại chưa có DD đầy đủ cho từng endpoint | C01–C03 trong screen map | Có tài liệu; contract/runtime cần kiểm riêng |
| Admin | [Admin catalog](../lists/apis/admin.md) | [AD01](../dd/api/AD01_lay_phien_va_quyen_admin_hien_tai/00_Cover.md), [AD02](../dd/api/AD02_lay_so_lieu_tong_quan_admin/00_Cover.md) | A01–A08 và C01/C02 trong screen map | Detailed design một phần; cần đối chiếu từng requirement/route |
| Sale | [Sale catalog](../lists/apis/sale.md) | Chưa thấy DD đầy đủ cho từng endpoint | S01–S11 | Có catalog; screen map ghi các khoảng trống |
| Engineer | [Engineer catalog](../lists/apis/engineer.md) | Chưa thấy DD đầy đủ cho từng endpoint | E01–E09 | Có catalog; screen map ghi các khoảng trống |
| Guest/customer | [Guest catalog](../lists/apis/guest.md) | Chưa thấy DD đầy đủ cho từng endpoint | G01–G05 | Có catalog; screen map ghi các khoảng trống |
| Request/response/error chung | [Requests](../lists/core/requests.md), [Responses](../lists/core/responses.md), [business codes](../lists/core/business_codes.md) | Mức độ chi tiết khác nhau theo role | Mobile API wrapper dùng chung | Bằng chứng contract thiết kế |

## Quy ước trạng thái API

- **IMPLEMENTED:** contract và route được đối chiếu với source; hành vi runtime chỉ PASS sau khi kiểm thử thật.
- **PARTIAL:** có một phần contract/route hoặc screen mapping; còn thiếu trường, luồng hay bằng chứng.
- **MISSING:** chưa có contract/API cho hành vi được yêu cầu.
- **CONFLICT:** tài liệu và source hoặc hai tài liệu không khớp.
- **DEPRECATED:** có bằng chứng thay thế/ngừng sử dụng.
- **BLOCKED:** thiếu quyết định hoặc nguồn khiến chưa thể xác định contract.

Tài liệu API hiện tại ghi nhận các giả định và khoảng trống nguồn. API đề xuất không phải business rule đã được duyệt. Checkout có hai gói Admin detailed design (AD01, AD02); điều đó không chứng minh mọi requirement BD đều có contract chi tiết.

## Đối chiếu endpoint cần làm

Với từng Requirement ID, ghi method/path, request/response, authentication/authorization, validation, lỗi, state guard, side effect, idempotency nếu cần và trạng thái đối chiếu source. Thiếu bằng chứng thì ghi **MISSING** hoặc **BLOCKED**, không tự đặt API.

[Mobile screen coverage](../../mobile/docs/mobile_screen_coverage.md) chứa route/API mapping source-level và các contract còn thiếu theo snapshot của chính tài liệu đó. Số 38 screen cùng các kiểm tra được ghi trong đó không phải kết quả của task tài liệu này.
