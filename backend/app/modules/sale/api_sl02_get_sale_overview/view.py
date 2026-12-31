"""Điều phối API nghiệp vụ Sale."""

from datetime import UTC, datetime, timedelta
from typing import Annotated
from zoneinfo import ZoneInfo

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl02_get_sale_overview import query
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Tổng hợp lead, hợp đồng, lịch ký, hỗ trợ bàn giao và notification của Sale hiện tại.
def get_sale_overview(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings = request.app.state.settings
    as_of = datetime.now(UTC)
    counts = (
        query_one(
            db,
            query.SQL_01,
            {"sale_id": principal.user_id},
        )
        or {}
    )
    business_zone = ZoneInfo(settings.constants.business_timezone)
    local_as_of = as_of.astimezone(business_zone)
    next_week = local_as_of.date() + timedelta(days=7)
    week_end = datetime.combine(next_week + timedelta(days=1), datetime.min.time(), business_zone)
    related = (
        query_one(
            db,
            query.SQL_02,
            {
                "sale_id": principal.user_id,
                "today": local_as_of.date(),
                "week_end": week_end.date(),
            },
        )
        or {}
    )
    return success_response(
        data={"leadCounts": counts, **related, "asOf": as_of}, settings=settings
    )
