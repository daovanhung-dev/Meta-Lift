"""Sinh Word, PDF và bản vẽ thương mại từ dữ liệu bất biến."""

from __future__ import annotations

from io import BytesIO
from typing import Any

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Cm, Pt, RGBColor
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT
from reportlab.lib.pagesizes import A3, A4, landscape
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import PageBreak, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle


# Chuyển số nguyên VND thành chữ tiếng Việt để dùng trên chứng từ.
def amount_in_words(value: int) -> str:
    if value == 0:
        return "Không đồng"
    if value < 0:
        return "Âm " + amount_in_words(-value).lower()
    units = ["", "nghìn", "triệu", "tỷ", "nghìn tỷ", "triệu tỷ"]
    words = ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"]

    # Đọc nhóm ba chữ số với cách đọc hàng trăm và hàng đơn vị tiếng Việt.
    def read_group(group: int, full: bool) -> str:
        hundreds, remainder = divmod(group, 100)
        tens, ones = divmod(remainder, 10)
        parts: list[str] = []
        if hundreds or full:
            parts.extend((words[hundreds], "trăm"))
        if tens > 1:
            parts.extend((words[tens], "mươi"))
            if ones == 1:
                parts.append("mốt")
            elif ones == 5:
                parts.append("lăm")
            elif ones:
                parts.append(words[ones])
        elif tens == 1:
            parts.append("mười")
            if ones == 5:
                parts.append("lăm")
            elif ones:
                parts.append(words[ones])
        elif ones:
            if hundreds or full:
                parts.append("lẻ")
            parts.append(words[ones])
        return " ".join(parts)

    groups: list[int] = []
    while value:
        groups.append(value % 1000)
        value //= 1000
    parts = [
        f"{read_group(group, index < len(groups) - 1)} {units[index]}".strip()
        for index, group in reversed(list(enumerate(groups)))
        if group
    ]
    return " ".join(parts).capitalize() + " đồng"


# Format giá VND nguyên với dấu phân cách dễ đọc trong tài liệu.
def format_vnd(value: int | None) -> str:
    return f"{int(value or 0):,}".replace(",", ".") + " VND"


# Định dạng nội dung bất kỳ thành chuỗi có thể đặt an toàn trong tài liệu.
def display_value(value: Any) -> str:
    if value is None:
        return "—"
    if isinstance(value, bool):
        return "Có" if value else "Không"
    if isinstance(value, list):
        return ", ".join(display_value(item) for item in value)
    return str(value)


# Tạo DOCX thương mại với tiêu đề, thông tin người nhận và bảng giá.
def build_docx(document_type: str, snapshot: dict[str, Any]) -> bytes:
    document = Document()
    section = document.sections[0]
    section.top_margin = Cm(1.5)
    section.bottom_margin = Cm(1.5)
    section.left_margin = Cm(1.8)
    section.right_margin = Cm(1.8)
    title_text = {
        "DRAWING": "PHƯƠNG ÁN THANG MÁY SƠ BỘ",
        "QUOTATION": "BÁO GIÁ THANG MÁY",
        "CONTRACT": "HỢP ĐỒNG CUNG CẤP VÀ LẮP ĐẶT",
        "PAYMENT_REQUEST": "ĐỀ NGHỊ THANH TOÁN",
        "PAYMENT_RECEIPT": "XÁC NHẬN ĐÃ NHẬN TIỀN",
    }.get(document_type, "HỒ SƠ META LIFT")
    title = document.add_heading(title_text, level=0)
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for run in title.runs:
        run.font.name = "Arial"
        run.font.color.rgb = RGBColor(20, 73, 125)
        run.font.size = Pt(18)
    notice = snapshot.get("draftNotice")
    if notice:
        paragraph = document.add_paragraph(str(notice))
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        for run in paragraph.runs:
            run.bold = True
            run.font.color.rgb = RGBColor(176, 71, 34)
    if snapshot.get("companyName"):
        company = document.add_paragraph(str(snapshot["companyName"]))
        company.alignment = WD_ALIGN_PARAGRAPH.CENTER
        for run in company.runs:
            run.bold = True
            run.font.color.rgb = RGBColor(20, 73, 125)
    if snapshot.get("companyAddress"):
        document.add_paragraph(f"Địa chỉ đơn vị: {snapshot['companyAddress']}")
    if snapshot.get("taxCode"):
        document.add_paragraph(f"Mã số thuế: {snapshot['taxCode']}")
    if snapshot.get("representative"):
        document.add_paragraph(f"Người đại diện: {snapshot['representative']}")
    if snapshot.get("contactInfo"):
        document.add_paragraph(f"Liên hệ: {snapshot['contactInfo']}")
    document.add_paragraph(f"Mã hồ sơ: {display_value(snapshot.get('documentNumber'))}")
    if snapshot.get("contractNumber"):
        document.add_paragraph(f"Hợp đồng: {snapshot['contractNumber']}")
    document.add_paragraph(f"Khách hàng: {display_value(snapshot.get('customerName'))}")
    if snapshot.get("customerAddress"):
        document.add_paragraph(f"Địa chỉ: {snapshot['customerAddress']}")
    if snapshot.get("customerPhone"):
        document.add_paragraph(f"Điện thoại: {snapshot['customerPhone']}")
    if snapshot.get("siteAddress"):
        document.add_paragraph(f"Công trình: {snapshot['siteAddress']}")
    lines = snapshot.get("lineItems", [])
    if isinstance(lines, list) and lines:
        table = document.add_table(rows=1, cols=5)
        table.style = "Light Shading Accent 1"
        headers = ("Hạng mục", "Đơn vị", "SL", "Đơn giá", "Thành tiền")
        for cell, label in zip(table.rows[0].cells, headers, strict=True):
            cell.text = label
        for line in lines:
            row = table.add_row().cells
            row[
                0
            ].text = (
                f"{display_value(line.get('liftCode'))} — {display_value(line.get('description'))}"
            )
            row[1].text = display_value(line.get("unit"))
            row[2].text = display_value(line.get("quantity"))
            row[3].text = format_vnd(line.get("unitPrice"))
            row[4].text = format_vnd(line.get("lineTotal"))
    if snapshot.get("lifts"):
        document.add_heading("Thông số thang máy", level=1)
        for lift in snapshot["lifts"]:
            document.add_heading(
                f"{display_value(lift.get('code'))} — {display_value(lift.get('name'))}",
                level=2,
            )
            facts = (
                ("Loại thang", lift.get("elevatorType")),
                ("Tải trọng", f"{display_value(lift.get('capacityKg'))} kg"),
                ("Tốc độ", f"{display_value(lift.get('speedMetersPerSecond'))} m/s"),
                ("Số tầng / điểm dừng", f"{lift.get('floorCount')} / {lift.get('stops')}"),
                (
                    "Giếng thang",
                    f"{display_value(lift.get('shaftWidthMm'))} x "
                    f"{display_value(lift.get('shaftDepthMm'))} mm",
                ),
                (
                    "PIT / OH",
                    f"{display_value(lift.get('pitDepthMm'))} / "
                    f"{display_value(lift.get('ohHeightMm'))} mm",
                ),
            )
            details = document.add_table(rows=0, cols=2)
            details.style = "Light Grid Accent 1"
            for label, value in facts:
                cells = details.add_row().cells
                cells[0].text = label
                cells[1].text = display_value(value)
    amount_keys = (
        ("Tổng trước chiết khấu", "subtotal"),
        ("Chiết khấu", "discountAmount"),
        ("Thuế VAT", "vatAmount"),
        ("Tổng thanh toán", "totalAmount"),
    )
    if any(key in snapshot for _, key in amount_keys):
        document.add_heading("Tổng hợp giá trị", level=1)
        for label, key in amount_keys:
            if key in snapshot:
                document.add_paragraph(f"{label}: {format_vnd(snapshot.get(key))}")
        if snapshot.get("totalAmount") is not None:
            p = document.add_paragraph(f"Bằng chữ: {amount_in_words(int(snapshot['totalAmount']))}")
            p.runs[0].italic = True
    if snapshot.get("validUntil"):
        document.add_paragraph(f"Hiệu lực báo giá đến: {display_value(snapshot.get('validUntil'))}")
    if "amount" in snapshot:
        document.add_heading("Khoản thanh toán", level=1)
        document.add_paragraph(f"Đợt: {display_value(snapshot.get('installment'))}")
        document.add_paragraph(f"Số tiền: {format_vnd(snapshot.get('amount'))}")
        document.add_paragraph(f"Bằng chữ: {amount_in_words(int(snapshot.get('amount') or 0))}")
        if snapshot.get("paymentReference"):
            document.add_paragraph(f"Mã chứng từ / giao dịch: {snapshot['paymentReference']}")
        if snapshot.get("receivedAt"):
            document.add_paragraph(f"Ngày ghi nhận: {display_value(snapshot['receivedAt'])}")
        document.add_paragraph(
            "Lưu ý: Hệ thống chỉ ghi nhận số liệu và chứng từ đối soát nội bộ, "
            "không thực hiện giao dịch thanh toán trực tuyến trong ứng dụng."
        )
    if document_type == "CONTRACT":
        document.add_heading("Tiến độ thanh toán dự kiến", level=1)
        for label, percent in (
            ("Đặt cọc khi ký", "30.000.000 VND (khấu trừ trong mốc 40%)"),
            ("Trước sản xuất", "Đạt 40% lũy kế"),
            ("Trước giao hàng", "Đạt 90% lũy kế"),
            ("Khi kiểm định và bàn giao", "Đạt 100% lũy kế"),
        ):
            document.add_paragraph(f"{label}: {percent}")
        document.add_paragraph("Thời hạn bảo hành tiêu chuẩn: 24 tháng kể từ ngày bàn giao.")
        document.add_heading("Xác nhận và chữ ký", level=1)
        document.add_paragraph(
            "Đại diện bên bán: ____________________     Đại diện khách hàng: ____________________"
        )
    document.add_paragraph(
        "Mẫu đề xuất của Meta Lift. Vui lòng đối chiếu với biểu mẫu "
        "và thông tin do khách hàng xác nhận."
    )
    for paragraph in document.paragraphs:
        for run in paragraph.runs:
            if run.font.name is None:
                run.font.name = "Arial"
    output = BytesIO()
    document.save(output)
    return output.getvalue()


# Chọn font tiếng Việt có dấu được cài trong image backend.
def register_vietnamese_font(font_path: str) -> str:
    try:
        pdfmetrics.getFont("MetaLiftSans")
    except KeyError:
        pdfmetrics.registerFont(TTFont("MetaLiftSans", font_path))
    return "MetaLiftSans"


# Vẽ mặt bằng và mặt cắt thang bằng các đối tượng vector PDF.
def _draw_elevators(
    canvas: Any, lifts: list[dict[str, Any]], page_size: tuple[float, float]
) -> None:
    _width, height = page_size
    canvas.setFont("MetaLiftSans", 8)
    top = height - 70 * mm
    for index, lift in enumerate(lifts):
        base_y = top - index * 112 * mm
        canvas.setFillColor(colors.HexColor("#14497d"))
        canvas.setFont("MetaLiftSans", 11)
        canvas.drawString(20 * mm, base_y, f"{lift.get('code', '')} — {lift.get('name', '')}")
        shaft_width = float(lift.get("shaftWidthMm") or 1800)
        shaft_depth = float(lift.get("shaftDepthMm") or 1800)
        scale = min(75 * mm / max(shaft_width, shaft_depth), 0.045)
        x = 26 * mm
        y = base_y - 48 * mm
        rect_width = shaft_width * scale
        rect_depth = shaft_depth * scale
        canvas.setStrokeColor(colors.HexColor("#1c5f93"))
        canvas.setLineWidth(1.4)
        canvas.rect(x, y, rect_width, rect_depth)
        canvas.setFillColor(colors.HexColor("#d8ecf8"))
        canvas.rect(
            x + 7 * mm,
            y + 7 * mm,
            max(rect_width - 14 * mm, 1),
            max(rect_depth - 14 * mm, 1),
            fill=1,
        )
        canvas.setFillColor(colors.black)
        canvas.setFont("MetaLiftSans", 7)
        canvas.drawCentredString(
            x + rect_width / 2,
            y - 5 * mm,
            f"Giếng {int(shaft_width)} x {int(shaft_depth)} mm",
        )
        section_x = 145 * mm
        section_width = 48 * mm
        levels = max(int(lift.get("floorCount") or 1), 1)
        section_height = min(74 * mm, max(18 * mm, levels * 9 * mm))
        canvas.setStrokeColor(colors.HexColor("#3f7fa8"))
        canvas.rect(section_x, y, section_width, section_height)
        canvas.setFillColor(colors.HexColor("#eef6fb"))
        canvas.rect(
            section_x + 3 * mm, y + 3 * mm, section_width - 6 * mm, section_height - 6 * mm, fill=1
        )
        for floor in range(levels + 1):
            floor_y = y + 4 * mm + floor * (section_height - 8 * mm) / levels
            canvas.setStrokeColor(colors.HexColor("#7c9eb5"))
            canvas.line(section_x, floor_y, section_x + section_width, floor_y)
            canvas.setFillColor(colors.black)
            canvas.drawString(section_x + section_width + 3 * mm, floor_y - 1 * mm, str(floor))
        canvas.setFillColor(colors.black)
        canvas.drawString(section_x, y - 5 * mm, f"PIT {display_value(lift.get('pitDepthMm'))} mm")
        canvas.drawString(
            section_x, y + section_height + 4 * mm, f"OH {display_value(lift.get('ohHeightMm'))} mm"
        )
        canvas.setFont("MetaLiftSans", 8)
        canvas.drawString(20 * mm, y - 14 * mm, "Mặt bằng")
        canvas.drawString(section_x, y - 14 * mm, "Mặt cắt đứng")


# Tạo PDF tiếng Việt từ bản chụp báo giá hoặc phương án.
def build_pdf(document_type: str, snapshot: dict[str, Any], font_path: str) -> bytes:
    font_name = register_vietnamese_font(font_path)
    output = BytesIO()
    page_size = landscape(A3) if document_type == "DRAWING" else A4
    story: list[Any] = []
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "MetaLiftTitle",
        parent=styles["Title"],
        fontName=font_name,
        fontSize=17,
        leading=22,
        textColor=colors.HexColor("#14497d"),
        alignment=TA_CENTER,
    )
    body_style = ParagraphStyle(
        "MetaLiftBody",
        parent=styles["BodyText"],
        fontName=font_name,
        fontSize=9,
        leading=13,
        alignment=TA_LEFT,
    )
    center_style = ParagraphStyle(
        "MetaLiftNotice",
        parent=body_style,
        textColor=colors.HexColor("#a44722"),
        alignment=TA_CENTER,
        fontSize=8,
        leading=11,
    )
    title_text = {
        "DRAWING": "PHƯƠNG ÁN THANG MÁY SƠ BỘ",
        "QUOTATION": "BÁO GIÁ THANG MÁY",
        "CONTRACT": "HỢP ĐỒNG CUNG CẤP VÀ LẮP ĐẶT",
        "PAYMENT_REQUEST": "ĐỀ NGHỊ THANH TOÁN",
        "PAYMENT_RECEIPT": "XÁC NHẬN ĐÃ NHẬN TIỀN",
    }.get(document_type, "HỒ SƠ META LIFT")
    story.extend((Paragraph(title_text, title_style), Spacer(1, 4 * mm)))
    if snapshot.get("draftNotice"):
        story.extend((Paragraph(str(snapshot["draftNotice"]), center_style), Spacer(1, 3 * mm)))
    if snapshot.get("companyName"):
        story.append(Paragraph(f"<b>{display_value(snapshot['companyName'])}</b>", body_style))
    for label, key in (
        ("Địa chỉ đơn vị", "companyAddress"),
        ("Mã số thuế", "taxCode"),
        ("Người đại diện", "representative"),
        ("Liên hệ", "contactInfo"),
    ):
        if snapshot.get(key):
            story.append(Paragraph(f"{label}: {display_value(snapshot[key])}", body_style))
    for label, key in (
        ("Mã hồ sơ", "documentNumber"),
        ("Hợp đồng", "contractNumber"),
        ("Khách hàng", "customerName"),
        ("Điện thoại", "customerPhone"),
        ("Địa chỉ", "customerAddress"),
        ("Công trình", "siteAddress"),
    ):
        if snapshot.get(key) is not None:
            story.append(Paragraph(f"{label}: {display_value(snapshot[key])}", body_style))
    if document_type == "DRAWING":
        lifts = snapshot.get("lifts", [])
        groups = [lifts[index : index + 2] for index in range(0, len(lifts), 2)]
        for _group in groups[1:]:
            story.append(PageBreak())
            story.append(Paragraph("PHƯƠNG ÁN THANG MÁY SƠ BỘ", title_style))
            story.append(Spacer(1, 4 * mm))

        # Vẽ tối đa hai cấu hình riêng trên mỗi trang A3 ngang.
        def _draw_elevators_on_page(canvas: Any, _document: Any) -> None:
            page_index = max(canvas.getPageNumber() - 1, 0)
            group = groups[page_index] if page_index < len(groups) else []
            _draw_elevators(canvas, group, page_size)

        SimpleDocTemplate(
            output,
            pagesize=page_size,
            leftMargin=16 * mm,
            rightMargin=16 * mm,
            topMargin=16 * mm,
            bottomMargin=16 * mm,
        ).build(
            story,
            onFirstPage=_draw_elevators_on_page,
            onLaterPages=_draw_elevators_on_page,
        )
        return output.getvalue()
    story.append(Spacer(1, 4 * mm))
    lines = snapshot.get("lineItems", [])
    if isinstance(lines, list) and lines:
        rows: list[list[Any]] = [["Hạng mục", "ĐVT", "SL", "Đơn giá", "Thành tiền"]]
        for line in lines:
            rows.append(
                [
                    Paragraph(
                        display_value(line.get("liftCode"))
                        + " — "
                        + display_value(line.get("description")),
                        body_style,
                    ),
                    display_value(line.get("unit")),
                    display_value(line.get("quantity")),
                    format_vnd(line.get("unitPrice")),
                    format_vnd(line.get("lineTotal")),
                ]
            )
        table = Table(rows, colWidths=[75 * mm, 18 * mm, 13 * mm, 35 * mm, 38 * mm], repeatRows=1)
        table.setStyle(
            TableStyle(
                [
                    ("FONTNAME", (0, 0), (-1, -1), font_name),
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#14497d")),
                    ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                    ("ALIGN", (2, 1), (-1, -1), "RIGHT"),
                    ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#b6c7d3")),
                    ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
                    ("TOPPADDING", (0, 0), (-1, -1), 6),
                    ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
                ]
            )
        )
        story.append(table)
        story.append(Spacer(1, 5 * mm))
    for label, key in (
        ("Tổng trước chiết khấu", "subtotal"),
        ("Chiết khấu", "discountAmount"),
        ("Thuế VAT", "vatAmount"),
        ("Tổng thanh toán", "totalAmount"),
    ):
        if key in snapshot:
            align_right = ParagraphStyle(
                "MetaLiftRight",
                parent=body_style,
                alignment=TA_RIGHT,
                fontName=font_name,
                fontSize=10 if key == "totalAmount" else 9,
            )
            story.append(Paragraph(f"{label}: <b>{format_vnd(snapshot.get(key))}</b>", align_right))
    if snapshot.get("totalAmount") is not None:
        story.append(
            Paragraph(f"Bằng chữ: {amount_in_words(int(snapshot['totalAmount']))}", body_style)
        )
    if snapshot.get("validUntil"):
        story.append(
            Paragraph(
                f"Hiệu lực báo giá đến: {display_value(snapshot.get('validUntil'))}",
                body_style,
            )
        )
    if "amount" in snapshot:
        story.append(Spacer(1, 3 * mm))
        story.append(Paragraph(f"Đợt: {display_value(snapshot.get('installment'))}", body_style))
        story.append(Paragraph(f"Số tiền: <b>{format_vnd(snapshot.get('amount'))}</b>", body_style))
        story.append(
            Paragraph(f"Bằng chữ: {amount_in_words(int(snapshot.get('amount') or 0))}", body_style)
        )
        if snapshot.get("paymentReference"):
            story.append(
                Paragraph(
                    f"Mã chứng từ / giao dịch: {display_value(snapshot['paymentReference'])}",
                    body_style,
                )
            )
        if snapshot.get("receivedAt"):
            story.append(
                Paragraph(f"Ngày ghi nhận: {display_value(snapshot['receivedAt'])}", body_style)
            )
        story.append(
            Paragraph(
                "Lưu ý: Hệ thống chỉ ghi nhận số liệu và chứng từ đối soát nội bộ, "
                "không thực hiện giao dịch thanh toán trực tuyến trong ứng dụng.",
                body_style,
            )
        )
    if document_type == "CONTRACT":
        story.extend(
            (
                Spacer(1, 4 * mm),
                Paragraph("Tiến độ thanh toán dự kiến", title_style),
                Paragraph("Đặt cọc khi ký: 30.000.000 VND (khấu trừ trong mốc 40%)", body_style),
                Paragraph("Trước sản xuất: đạt 40% lũy kế", body_style),
                Paragraph("Trước giao hàng: đạt 90% lũy kế", body_style),
                Paragraph("Khi kiểm định và bàn giao: đạt 100% lũy kế", body_style),
                Paragraph(
                    "Thời hạn bảo hành tiêu chuẩn: 24 tháng kể từ ngày bàn giao.",
                    body_style,
                ),
                Spacer(1, 10 * mm),
                Paragraph(
                    "Đại diện bên bán: ____________________     "
                    "Đại diện khách hàng: ____________________",
                    body_style,
                ),
            )
        )
    story.append(Spacer(1, 5 * mm))
    story.append(
        Paragraph(
            "Mẫu đề xuất của Meta Lift. Vui lòng đối chiếu với biểu mẫu "
            "và thông tin do khách hàng xác nhận.",
            body_style,
        )
    )
    SimpleDocTemplate(
        output,
        pagesize=page_size,
        leftMargin=17 * mm,
        rightMargin=17 * mm,
        topMargin=15 * mm,
        bottomMargin=15 * mm,
    ).build(story)
    return output.getvalue()
