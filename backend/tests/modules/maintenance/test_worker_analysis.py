"""Kiểm thử nội dung gợi ý và bằng chứng do worker AI tạo."""

import pytest

from app.modules.maintenance.worker import (
    _advice_for_sale,
    _build_analysis_prompt,
    _build_criteria,
    _criterion_quote_matches,
)


# Thiếu hoặc sai trích dẫn nhận 0 điểm nhưng vẫn lưu đủ mười tiêu chí.
def test_worker_builds_fixed_criteria_without_inventing_evidence() -> None:
    source = "Chào khách hàng. Em xin hỏi công trình có sáu tầng không?"
    evidence = ["Chào khách hàng", "không có trong nguồn", "công trình có sáu tầng không?", "   "]

    criteria, score = _build_criteria(evidence, source, "qa-conversation")

    assert len(criteria) == 10
    assert score == 20
    assert [item["score"] for item in criteria] == [10, 0, 10, 0, 0, 0, 0, 0, 0, 0]
    assert criteria[0]["evidenceRefs"] == [
        {"contentRef": "qa-conversation", "excerpt": "Chào khách hàng"}
    ]
    assert criteria[1]["evidenceRefs"] == []
    assert all(item["evidenceRefs"] == [] for item in criteria[3:])


# Từ chối trích dẫn có trong nguồn nhưng không chứng minh đúng tiêu chí.
def test_worker_rejects_verbatim_quote_for_wrong_criterion() -> None:
    source = "QA-SYNTHETIC: khách muốn tư vấn sau khi có bản vẽ."
    evidence = [source] + [""] * 9

    criteria, score = _build_criteria(evidence, source, "qa-conversation")

    assert score == 0
    assert criteria[0]["score"] == 0
    assert criteria[0]["evidenceRefs"] == []


# Kiểm tra từng tiêu chí nhận tín hiệu ngôn ngữ phù hợp ở mức tối thiểu.
@pytest.mark.parametrize(
    ("index", "quote"),
    [
        (0, "Em chào anh."),
        (1, "Em ghi nhận nhu cầu của anh."),
        (2, "Em xin hỏi anh cần loại thang nào?"),
        (3, "Em đề xuất phương án phù hợp."),
        (4, "Em xin trả lời câu hỏi này."),
        (5, "Em hiểu băn khoăn của anh ạ."),
        (6, "Em hiểu anh còn băn khoăn về giá cao."),
        (7, "Em sẽ gửi bản vẽ."),
        (8, "Mình thống nhất bước tiếp theo nhé."),
        (9, "Cảm ơn anh, hẹn gặp lại."),
    ],
)
def test_worker_accepts_criterion_specific_language_signal(index: int, quote: str) -> None:
    assert _criterion_quote_matches(index, quote)


# Coi response evidence sai kiểu là thiếu bằng chứng và không phát sinh điểm.
def test_worker_invalid_evidence_type_scores_zero() -> None:
    criteria, score = _build_criteria("not-a-list", "Câu nguồn.", "qa-conversation")

    assert len(criteria) == 10
    assert score == 0
    assert all(item["score"] == 0 for item in criteria)


# Chỉ dẫn nêu rõ thứ tự tiêu chí và chỉ trích dẫn nguyên văn từ tin Sale.
def test_worker_prompt_requires_ordered_verbatim_sale_evidence() -> None:
    prompt = _build_analysis_prompt("Context from the conversation.", "Message from Sale.")

    assert "mảng đúng 10 chuỗi theo thứ tự C01 đến C10" in prompt
    assert "đoạn liên tục sao chép nguyên văn từ trường sale" in prompt
    assert "không gán lời khách trong context cho Sale" in prompt
    assert '"sale": "Message from Sale."' in prompt


# Gợi ý tiếng Trung được thay bằng hướng dẫn tiếng Việt không suy diễn dữ liệu.
def test_worker_replaces_chinese_advice_with_vietnamese_fallback() -> None:
    advice = _advice_for_sale("请提供更多的信息以进行准确的预测。")

    assert advice == (
        "Hãy tiếp tục trao đổi bằng tiếng Việt, xác nhận nhu cầu của khách "
        "và thống nhất bước tiếp theo trước khi tư vấn."
    )


# Thay gợi ý tiếng Anh bằng hướng dẫn tiếng Việt trước khi lưu insight.
def test_worker_replaces_english_advice_with_vietnamese_fallback() -> None:
    advice = _advice_for_sale("We will review the site layout before the survey.")

    assert advice == (
        "Hãy tiếp tục trao đổi bằng tiếng Việt, xác nhận nhu cầu của khách "
        "và thống nhất bước tiếp theo trước khi tư vấn."
    )


# Gợi ý hợp lệ bằng tiếng Việt được giữ nguyên nội dung mô hình trả về.
def test_worker_preserves_vietnamese_advice() -> None:
    advice = "Khách muốn nhận tư vấn sau khi có bản vẽ."

    assert _advice_for_sale(advice) == advice


# Thiếu gợi ý vẫn làm lần phân tích thất bại để worker có thể thử lại.
def test_worker_rejects_empty_advice() -> None:
    with pytest.raises(ValueError):
        _advice_for_sale("  ")
