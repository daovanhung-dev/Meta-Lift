# Nguồn và trạng thái tài liệu Meta Lift

## Thứ tự nguồn

- `docs/bd.md` là nguồn nghiệp vụ chính thức duy nhất đang có trong repo. Nếu yêu cầu mâu thuẫn hoặc vượt quá BD, ghi nhận khoảng trống thay vì tự nâng một giả định thành yêu cầu.
- UC/AC/Class/SD giải thích các góc nhìn nghiệp vụ và thiết kế logic. Mỗi bộ V1.1 tự ghi trạng thái ứng viên rà soát; không xem là baseline đã duyệt.
- API theo vai trò và các tài liệu core là contract thiết kế. Dùng chúng để duy trì tính nhất quán API, nhưng không coi chúng là mã triển khai hoặc bằng chứng runtime.
- DDL trong `infra/metalift_schema.sql` hiện là bản ứng viên. Đọc các giả định M-01/M-02 ở đầu file trước khi chỉnh sửa hoặc viện dẫn cấu trúc vật lý.

## Giữ đúng trạng thái quyết định

- Phân biệt yêu cầu được nêu trong BD với cách mô hình hóa, mặc định API và lựa chọn vật lý trong DDL.
- API Sale/Guest cố ý giải quyết một số khoảng trống bằng mặc định thiết kế; giữ chúng trong contract tương ứng nhưng không gán ngược cho BD.
- Giữ các quyết định Admin và các điểm M-01/M-02 ở trạng thái đã ghi trong nguồn hiện hành. Không suy ra phê duyệt từ file tham chiếu bị thiếu.
- Khi nguồn khác nhau, chỉ ra tài liệu và phạm vi xung đột; không tự đồng nhất trạng thái.
