"""Điều phối API mẫu lắp đặt."""

from typing import Annotated

from fastapi import Query, Request

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad56_list_installation_templates import query
from app.modules.admin.installation_templates import (
    DB,
    Admin,
)


# Liệt kê mẫu checklist lắp đặt; mặc định trả mẫu ACTIVE để tương thích màn phân công.
def list_installation_templates(
    request: Request,
    db: DB,
    admin: Admin,
    include_all: Annotated[bool, Query(alias="includeAll")] = False,
) -> ApiResponse:
    rows = query_many(
        db,
        query.SQL_01,
        {"include_all": include_all},
    )
    return success_response(data=rows, settings=request.app.state.settings)
