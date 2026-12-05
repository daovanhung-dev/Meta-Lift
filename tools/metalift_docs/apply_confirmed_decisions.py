#!/usr/bin/env python3
"""Apply confirmed Q&A wording to the active V1.1 Draw.io representations."""
from __future__ import annotations

import xml.etree.ElementTree as ET
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


UPDATES = {
    "docs/diagrams/UC/MetaLift_UseCase_v1.1.drawio": {
        "ml-01": {
            "footer": "Biểu đồ tổng quan không mô tả thứ tự thực hiện. Mở các trang 02–09 để xem UC chi tiết. AI là thành phần nội bộ; Khách hàng là chủ nhà trong các nghiệp vụ dự án. Admin Sale quản lý Sale cấp dưới trong phạm vi được giao (Q01).",
        },
        "ml-02": {
            "n2": "Xác nhận ký chỉ sau khi đã ký thực tế và có ảnh hợp lệ. Ảnh thiếu/không đạt: hồ sơ chưa duyệt, Sale chụp/gửi lại (Q04).",
        },
        "ml-04": {
            "footer": "Q05: Sau khi chốt khách, Sale gửi Admin yêu cầu tạo hợp đồng và chờ duyệt trước khi ký. Một dự án tương ứng một hợp đồng, có thể gồm nhiều thang/công trình. Trường, kiểm tra và liên kết tài khoản còn mở.",
        },
        "ml-06": {
            "footer": "Vòng nghiệp vụ: lên lịch → nhắc lịch → đo đạc → cập nhật → hẹn lần tới, lặp đến OH. Nhắc ba ngày, mỗi ngày một lần. Đổi/hủy cần Admin duyệt; Admin đặt lịch mới. Giờ gửi/múi giờ còn mở. Khi chốt OH, Kỹ thuật hoàn thành báo cáo.",
        },
        "ml-09": {
            "footer": "AI không phải tác nhân thứ năm. Q12 mô tả theo dõi Sale/Kỹ thuật/Khách hàng, phản hồi nhẹ nhàng, nữ tính; nghĩa “1h”, điều kiện thông báo, xử lý đồng thời, quyền và hành động sau chỉ thị còn mở. AI không tự thi hành chỉ thị.",
        },
    },
    "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.1.drawio": {
        "ac-03": {
            "plan": "<font color=\"#1D4ED8\" style=\"font-size:11px\"><b>AC-03.01 · B03</b></font><br/>Nhập ngày ký sau khi Admin duyệt yêu cầu tạo hợp đồng",
            "photo": "<font color=\"#1D4ED8\" style=\"font-size:11px\"><b>AC-03.03 · B05</b></font><br/>Chụp/gửi ảnh khi ký; chụp/gửi lại nếu ảnh chưa đạt",
            "photoInvalidNote": "Ảnh thiếu/không đạt: hồ sơ chưa duyệt; Sale chụp và gửi lại (Q04). Số lần gửi lại chưa chốt.",
            "note": "<b>GHI CHÚ NGHIỆP VỤ</b><br/>Sau khi chốt khách, Sale gửi Admin yêu cầu tạo hợp đồng kèm tên, tuổi, CCCD, địa chỉ, tên dịch vụ và chờ duyệt (Q05). Chỉ lập lịch ký sau khi được duyệt; cách xử lý khi bị từ chối/bổ sung còn mở. Ảnh thiếu/không hợp lệ giữ hồ sơ chưa duyệt; Sale chụp/gửi lại (Q04). Tiêu chí ảnh/số lần gửi lại còn mở.",
            "edge12": "[Không · hồ sơ chưa duyệt; chờ Sale gửi lại ảnh (Q04)]",
        },
        "ac-06": {
            "note": "<b>GHI CHÚ NGHIỆP VỤ</b><br/>Q02 xác nhận ghi âm hai chiều qua Asterisk tự quản, thông báo/đồng ý phù hợp và quyền xem/nghe; thời hạn lưu, căn cứ pháp lý chi tiết và tích hợp nhà cung cấp còn mở. Q06: Kỹ thuật xác nhận liên hệ; Admin phân công/thay đổi.",
        },
        "ac-07": {
            "gpsValid": "GPS sai lệch ≤50 m hoặc ngoại lệ đã được Admin duyệt?",
            "gpsExceptionNote": "Q08: sai lệch >50 m cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt. Chỉ Admin được ghi đè. Chưa duyệt thì chưa công nhận buổi.",
            "note": "<b>GHI CHÚ NGHIỆP VỤ</b><br/>Buổi gắn với lịch. Q07: đổi/hủy cần Admin duyệt; Admin đặt lịch mới; mốc chính xác, giờ/múi giờ, lịch sử chuỗi cũ và chống trùng còn mở. Q08: ≤50 m hợp lệ; >50 m cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin ghi đè. Q09: 1–5 sao, Admin xem, không sửa.",
            "edge9": "[Có · ≤50 m hoặc đã được Admin duyệt]",
            "edge20": "[Không · chờ xác nhận/duyệt; chưa công nhận buổi]",
        },
        "ac-10": {
            "note": "<b>GHI CHÚ NGHIỆP VỤ</b><br/>Q12 nêu theo dõi tình huống Sale/Kỹ thuật/Khách hàng và phản hồi nhẹ nhàng, nữ tính. “1h”, tiêu chí, xử lý đồng thời và hành động sau chỉ thị còn mở; AI không tự thi hành.",
        },
    },
    "docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.drawio": {
        "CD-01": {
            "R-27-target": "0..*",
            "note": "<b>QUY TẮC / LƯU Ý</b> · Q05: Một dự án tương ứng một hợp đồng; mô hình hiện nối SigningRecord và chưa có lớp Contract. Đọc trang 02–11 để xem thuộc tính, phương thức và quan hệ. AI và chuỗi nhắc không phải luồng tuần tự.",
        },
        "CD-02": {
            "note": "<b>QUY TẮC / LƯU Ý</b> · Mỗi tài khoản có một vai trò; thành viên dự án xem dự án của mình; Admin xem toàn bộ và có phân cấp; Admin Sale quản lý Sale cấp dưới trong phạm vi được giao (Q01/Q13). Nhật ký kiểm toán ghi thời điểm, tài khoản, vai trò và nội dung thao tác. Cơ chế xác thực, quyền chi tiết, phạm vi sự kiện và thời hạn lưu còn mở. Lead chưa cần tài khoản. Chỉ xác nhận ký khi ký thực tế và có ảnh hợp lệ.",
        },
        "CD-06": {
            "R-27-target": "0..*",
            "note": "<b>QUY TẮC / GIỚI HẠN</b> · SiteVisit gắn lịch trước LocationCheck. Q08: ≤50 m hợp lệ; ngoài ngưỡng cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin ghi đè. R-27: một Project có thể có nhiều Site theo Q05.",
        },
        "CD-09": {
            "note": "<b>QUY TẮC / LƯU Ý</b> · {xor} Mỗi ReminderSeries gắn đúng một nguồn lịch R-48 hoặc R-49. Chuỗi nhắc kéo dài ba ngày, một lần/ngày. Q07: đổi/hủy cần Admin duyệt; Admin đặt lịch mới. Mốc bắt đầu, giờ gửi, múi giờ và xử lý chuỗi cũ còn mở; nhắc ngày D chưa chốt.",
        },
    },
    "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.drawio": {
        "SD-03": {
            "v4": "BD B.5 • Q05: Sale gửi yêu cầu tạo hợp đồng, Admin duyệt trước khi ký • BR-04 • V1.1",
            "v22": "Ảnh thiếu/không hợp lệ: hồ sơ chưa duyệt; Sale chụp/gửi lại (Q04). Số lần gửi lại chưa chốt.",
        },
        "SD-08": {
            "v51": "Q08: ≤50 m hợp lệ; >50 m cần Admin duyệt; thiếu GPS cần Kỹ thuật xác nhận và Admin duyệt; chỉ Admin ghi đè. Chưa duyệt thì chưa công nhận buổi.",
            "v54": "Q08: ngoài ngưỡng/thiếu GPS phải xử lý theo quy tắc xác nhận và duyệt; chi tiết tọa độ/cách tính còn mở.",
        },
        "SD-01": {
            "v4": "BD A; B.1–B.4  •  BR-01, BR-02, BR-03  •  Q13: nhật ký kiểm toán ghi thời điểm, tài khoản, vai trò, nội dung thao tác  •  V1.1",
        },
        "SD-07": {
            "v4": "BD D.1; D.3  •  BR-08, BR-11  •  Q07: đổi/hủy cần Admin duyệt, Admin đặt lịch mới  •  V1.1",
        },
    },
}


def update_file(root: ET.Element, page_id: str, replacements: dict[str, str], path: Path) -> None:
    pages = [page for page in root.findall("diagram") if page.get("id") == page_id]
    if len(pages) != 1:
        raise ValueError(f"{path}: expected one page {page_id}, got {len(pages)}")
    cells = {cell.get("id"): cell for cell in pages[0].findall("mxGraphModel/root/mxCell")}
    for cell_id, value in replacements.items():
        if cell_id not in cells:
            raise ValueError(f"{path}/{page_id}: missing cell {cell_id}")
        cells[cell_id].set("value", value)


def main() -> int:
    updated = []
    for rel, page_updates in UPDATES.items():
        path = ROOT / rel
        tree = ET.parse(path)
        root = tree.getroot()
        for page_id, replacements in page_updates.items():
            update_file(root, page_id, replacements, path)
        tree.write(path, encoding="UTF-8", xml_declaration=True)
        updated.append(rel)
    print("Updated active Draw.io diagrams:")
    for rel in updated:
        print(f"- {rel}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
