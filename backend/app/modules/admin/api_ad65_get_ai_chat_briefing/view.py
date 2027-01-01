"""View điều phối API lấy bản tin điều hành tức thì cho Trợ lý AI của Admin."""

from datetime import datetime
from typing import Annotated
from zoneinfo import ZoneInfo

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.admin.ai_chat_reader import build_briefing_payload
from app.modules.admin.shared import get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Trả KPI sống, cảnh báo nóng, gợi ý động và trạng thái Ollama mà không gọi LLM.
def get_ai_chat_briefing(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    _ = principal
    settings = request.app.state.settings
    now_ict = datetime.now(ZoneInfo(settings.constants.business_timezone))
    data = build_briefing_payload(db, settings, now_ict)
    return success_response(
        message="Tải bản tin điều hành AI thành công.",
        data=data,
        settings=settings,
    )
