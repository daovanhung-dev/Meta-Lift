"""Kiểm thử tính tiền báo giá và sinh hồ sơ thương mại."""

from io import BytesIO
from pathlib import Path

import pytest
from docx import Document

from app.modules.commercial.models import LiftInput, PriceBookInput, ProposalInput, QuotationInput
from app.modules.commercial.shared import calculate_quote_totals
from app.service.commercial_documents import amount_in_words, build_docx, build_pdf


# Tính hợp đồng hai thang với chiết khấu và VAT đến đồng.
def test_quote_totals_for_two_lifts() -> None:
    totals = calculate_quote_totals(500_000_000, 20_000_000, 1_000)

    assert totals == {
        "subtotal": 500_000_000,
        "discountAmount": 20_000_000,
        "taxableAmount": 480_000_000,
        "vatAmount": 48_000_000,
        "totalAmount": 528_000_000,
    }


# Làm tròn nửa đồng lên theo quy tắc ROUND_HALF_UP.
def test_quote_vat_rounds_half_up_to_vnd() -> None:
    totals = calculate_quote_totals(5, 0, 1_000)

    assert totals["vatAmount"] == 1


# Từ chối tổng, chiết khấu và thuế suất nằm ngoài khoảng cho phép.
@pytest.mark.parametrize(
    ("subtotal", "discount", "rate"),
    [(-1, 0, 0), (100, 101, 0), (100, 0, 10_001)],
)
def test_quote_totals_reject_invalid_values(subtotal: int, discount: int, rate: int) -> None:
    with pytest.raises(ValueError):
        calculate_quote_totals(subtotal, discount, rate)


# Giữ VAT và ngày hiệu lực trong giới hạn khi kiểm tra bảng giá.
def test_price_book_validates_tax_and_effective_dates() -> None:
    with pytest.raises(ValueError):
        PriceBookInput.model_validate(
            {
                "name": "QA price book",
                "vatRateBasisPoints": 10_001,
                "validFrom": "2026-12-30",
                "validUntil": "2026-12-29",
                "items": [{"code": "BASE", "label": "Cabin", "unitPrice": 1}],
            }
        )


# Một phương án có thể giữ nhiều cấu hình thang độc lập.
def test_proposal_accepts_multiple_lifts_with_separate_dimensions() -> None:
    proposal = ProposalInput.model_validate(
        {
            "siteAddress": "QA site",
            "houseType": "NEW",
            "lifts": [
                {
                    "code": "A",
                    "name": "Nhà chính",
                    "elevatorType": "GLASS",
                    "capacityKg": 450,
                    "speedMetersPerSecond": 1,
                    "floorCount": 4,
                    "stops": 4,
                    "selectedPriceItemIds": [],
                },
                {
                    "code": "B",
                    "name": "Nhà phụ",
                    "elevatorType": "MASONRY",
                    "capacityKg": 630,
                    "speedMetersPerSecond": 0.75,
                    "floorCount": 3,
                    "stops": 3,
                    "selectedPriceItemIds": [],
                },
            ],
        }
    )

    assert len(proposal.lifts) == 2
    assert proposal.lifts[0].elevatorType != proposal.lifts[1].elevatorType


# Từ chối kích thước tầng và mã thang không nhất quán.
def test_lift_and_proposal_reject_invalid_dimensions() -> None:
    with pytest.raises(ValueError):
        LiftInput.model_validate(
            {
                "code": "A",
                "name": "QA lift",
                "elevatorType": "GLASS",
                "capacityKg": 450,
                "speedMetersPerSecond": 1,
                "floorCount": 3,
                "stops": 3,
                "floorHeightsMm": [3200],
            }
        )
    with pytest.raises(ValueError):
        ProposalInput.model_validate(
            {
                "siteAddress": "QA site",
                "houseType": "NEW",
                "lifts": [
                    {
                        "code": "A",
                        "name": "One",
                        "elevatorType": "GLASS",
                        "capacityKg": 450,
                        "speedMetersPerSecond": 1,
                        "floorCount": 1,
                        "stops": 1,
                    },
                    {
                        "code": "A",
                        "name": "Two",
                        "elevatorType": "MASONRY",
                        "capacityKg": 630,
                        "speedMetersPerSecond": 1,
                        "floorCount": 1,
                        "stops": 1,
                    },
                ],
            }
        )


# Báo giá có chiết khấu phải ghi lý do để Admin kiểm tra.
def test_quotation_requires_discount_reason() -> None:
    with pytest.raises(ValueError):
        QuotationInput.model_validate({"discountAmount": 1_000_000, "validUntil": "2027-01-31"})


# Render báo giá thành file Word hợp lệ với thông tin tổng tiền.
def test_build_docx_contains_quote_amount() -> None:
    data = {
        "documentNumber": "QA-BG-01",
        "customerName": "QA Customer",
        "lineItems": [
            {
                "liftCode": "A",
                "description": "Passenger lift",
                "unit": "bộ",
                "quantity": 1,
                "unitPrice": 100_000_000,
                "lineTotal": 100_000_000,
            }
        ],
        "subtotal": 100_000_000,
        "discountAmount": 0,
        "vatAmount": 10_000_000,
        "totalAmount": 110_000_000,
        "draftNotice": "DRAFT QA",
    }

    generated = Document(BytesIO(build_docx("QUOTATION", data)))
    text = " ".join(paragraph.text for paragraph in generated.paragraphs)

    assert "110.000.000 VND" in text
    assert generated.tables


# Phiếu nhận tiền ghi rõ khoản thu, mã giao dịch và số tiền bằng chữ.
def test_build_receipt_docx_contains_reconciled_payment() -> None:
    generated = Document(
        BytesIO(
            build_docx(
                "PAYMENT_RECEIPT",
                {
                    "documentNumber": "QA-XNTT-01",
                    "customerName": "QA Customer",
                    "installment": "DEPOSIT",
                    "amount": 30_000_000,
                    "paymentReference": "QA-TRANSFER-01",
                    "draftNotice": "DRAFT QA",
                },
            )
        )
    )
    text = " ".join(paragraph.text for paragraph in generated.paragraphs)

    assert "30.000.000 VND" in text
    assert "QA-TRANSFER-01" in text
    assert "Ba mươi triệu đồng" in text


# Render tiếng Việt và sơ đồ vector thành tệp PDF có cấu trúc hợp lệ.
def test_build_pdf_contains_header_and_vector_drawing() -> None:
    font_path = Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    if not font_path.is_file():
        pytest.skip("Font DejaVu được cài trong image server, không có trên máy test.")
    data = {
        "documentNumber": "QA-PA-01",
        "draftNotice": "BẢN VẼ SƠ BỘ — KHÔNG DÙNG ĐỂ THI CÔNG",
        "lifts": [
            {
                "code": "A",
                "name": "Thang QA",
                "floorCount": 3,
                "shaftWidthMm": 1800,
                "shaftDepthMm": 1600,
                "pitDepthMm": 1200,
                "ohHeightMm": 4200,
            }
        ],
    }

    generated = build_pdf("DRAWING", data, str(font_path))

    assert generated.startswith(b"%PDF-")
    assert b"/MediaBox" in generated


# Mỗi trang bản vẽ giữ tối đa hai cấu hình để không cắt mất thang thứ ba.
def test_multi_lift_drawing_creates_multiple_pages() -> None:
    font_path = Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    if not font_path.is_file():
        pytest.skip("Font DejaVu được cài trong image server, không có trên máy test.")
    lifts = [
        {
            "code": f"{index}",
            "name": f"Thang {index}",
            "floorCount": 4,
            "shaftWidthMm": 1800,
            "shaftDepthMm": 1600,
            "pitDepthMm": 1200,
            "ohHeightMm": 4200,
        }
        for index in range(3)
    ]

    generated = build_pdf(
        "DRAWING",
        {"documentNumber": "QA-PA-MULTI", "lifts": lifts},
        str(font_path),
    )

    assert b"/Count 2" in generated


# Đọc các mốc tiền phổ biến bằng chữ tiếng Việt.
@pytest.mark.parametrize(
    ("value", "expected"),
    [
        (0, "Không đồng"),
        (30_000_000, "Ba mươi triệu đồng"),
        (528_000_000, "Năm trăm hai mươi tám triệu đồng"),
    ],
)
def test_amount_in_words(value: int, expected: str) -> None:
    assert amount_in_words(value) == expected
