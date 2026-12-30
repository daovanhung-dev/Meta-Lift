"""Regression checks for the guarded QA installation-template provisioner."""

import pytest

from scripts.provision_qa_installation_templates import (
    QA_INSTALLATION_TEMPLATES,
    ProvisionConflict,
    template_action,
    validate_qa_target,
)


# Xác nhận seed chỉ chứa hai nhánh QA có phiên bản và đủ các mốc lắp đặt 10 đến 14.
def test_qa_templates_cover_both_installation_branches() -> None:
    assert {template.shaft_type for template in QA_INSTALLATION_TEMPLATES} == {
        "GLASS",
        "MASONRY",
    }
    for template in QA_INSTALLATION_TEMPLATES:
        assert template.version == "QA-D2"
        assert [milestone.sequence for milestone in template.milestones] == [
            10,
            11,
            12,
            13,
            14,
        ]
        assert all(milestone.required and milestone.items for milestone in template.milestones)
        assert all(
            "QA ONLY" in milestone.scope_label
            and "QT-KT-01 Draft 2 V261226" in milestone.scope_label
            for milestone in template.milestones
        )


# Giữ riêng biểu mẫu và điều kiện hoàn thành khác nhau của nhánh kính và nhánh hố gạch.
def test_step_12_records_glass_and_masonry_specific_forms() -> None:
    templates = {template.shaft_type: template for template in QA_INSTALLATION_TEMPLATES}
    glass = next(
        milestone for milestone in templates["GLASS"].milestones if milestone.sequence == 12
    )
    masonry = next(
        milestone for milestone in templates["MASONRY"].milestones if milestone.sequence == 12
    )

    assert [item.code for item in glass.items] == ["BM08_GLASS_BRANCH", "BM10_GLASS_EXCEPTION"]
    assert [item.code for item in masonry.items] == [
        "BM07_MASONRY_BRANCH",
        "CALL_STATION_OPENING",
        "BM10_MASONRY_EXCEPTION",
    ]
    assert "BM-08" in glass.scope_label
    assert "BM-07" in masonry.scope_label


# Tạo mới khi chưa có bản ghi để giữ lần provision đầu tiên có thể chạy trong transaction.
def test_missing_template_is_created() -> None:
    expected = QA_INSTALLATION_TEMPLATES[0]

    assert template_action(None, None, expected) == "create"


# Chạy lại seed trên đúng dữ liệu active chỉ đọc xác nhận và không tạo bản sao.
def test_exact_active_template_is_reused() -> None:
    expected = QA_INSTALLATION_TEMPLATES[0]

    assert template_action("ACTIVE", expected.milestones, expected) == "reuse"


# Từ chối thay thế template đã đổi nội dung hoặc đang ở trạng thái khác ACTIVE.
@pytest.mark.parametrize("status", ["DRAFT", "RETIRED"])
def test_inactive_template_is_preserved(status: str) -> None:
    expected = QA_INSTALLATION_TEMPLATES[0]

    with pytest.raises(ProvisionConflict):
        template_action(status, expected.milestones, expected)


# Dừng khi template active cùng phiên bản đã có nội dung khác seed QA dự kiến.
def test_drifted_active_template_is_preserved() -> None:
    expected = QA_INSTALLATION_TEMPLATES[0]

    with pytest.raises(ProvisionConflict):
        template_action("ACTIVE", (), expected)


# Chỉ cho phép ghi khi cờ xác nhận, APP_ENV, database và database role đều đúng QA.
def test_qa_target_guard_rejects_non_qa_or_unconfirmed_writes() -> None:
    for target in [
        ("production", "metalift", "metalift_app", "postgres", 5432, "metalift-bd-qa", True),
        ("test", "other_database", "metalift_app", "postgres", 5432, "metalift-bd-qa", True),
        ("test", "metalift", "postgres", "postgres", 5432, "metalift-bd-qa", True),
        ("test", "metalift", "metalift_app", "remote-postgres", 5432, "metalift-bd-qa", True),
        ("test", "metalift", "metalift_app", "postgres", 5433, "metalift-bd-qa", True),
        ("test", "metalift", "metalift_app", "postgres", 5432, "", True),
        ("test", "metalift", "metalift_app", "postgres", 5432, "metalift-bd-qa", False),
    ]:
        with pytest.raises(ProvisionConflict):
            validate_qa_target(*target)


# Cho phép đúng đích QA sau khi người vận hành xác nhận rõ phạm vi seed.
def test_qa_target_guard_accepts_confirmed_qa() -> None:
    validate_qa_target("test", "metalift", "metalift_app", "postgres", 5432, "metalift-bd-qa", True)
