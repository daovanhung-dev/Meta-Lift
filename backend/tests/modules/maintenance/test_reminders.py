"""Kiểm thử enqueue và hủy reminder bảo trì bền vững."""

from datetime import datetime, timedelta
from types import SimpleNamespace
from unittest.mock import Mock
from uuid import uuid4
from zoneinfo import ZoneInfo

import pytest

from app.core.config import Settings
from app.modules.maintenance import reminders


# Ghi đúng ba ngày reminder theo lịch địa phương và không gọi provider gửi tin.
def test_service_reminders_are_written_for_d_minus_three_to_one(
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    calls: list[dict[str, object]] = []

    # Lưu tham số SQL để xác minh reminder được ghi đúng ngày.
    def capture(_db: object, _sql: str, params: dict[str, object]) -> SimpleNamespace:
        calls.append(params)
        return SimpleNamespace(rowcount=1)

    monkeypatch.setattr(reminders, "execute_query", capture)
    business_timezone = ZoneInfo(settings.constants.business_timezone)
    service_date = datetime.now(business_timezone).date() + timedelta(days=10)
    schedule_id = uuid4()
    technician_id = uuid4()

    inserted = reminders.enqueue_service_reminders(
        Mock(), schedule_id, technician_id, service_date, settings
    )

    assert inserted == 3
    assert [row["scheduled_date"] for row in calls] == [
        service_date - timedelta(days=3),
        service_date - timedelta(days=2),
        service_date - timedelta(days=1),
    ]
    assert all(row["schedule_id"] == schedule_id for row in calls)


# Đánh dấu reminder chưa gửi thành SUPERSEDED khi lịch đổi hoặc bị hủy.
def test_service_reminders_are_superseded_without_rewriting_sent_rows(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    execute = Mock(return_value=SimpleNamespace(rowcount=2))
    monkeypatch.setattr(reminders, "execute_query", execute)

    superseded = reminders.supersede_service_reminders(Mock(), uuid4())

    assert superseded == 2
    assert "status IN ('PENDING', 'FAILED')" in execute.call_args.args[1]
