"""Điều phối API hồ sơ thương mại."""

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm10_list_proposals import query
from app.modules.commercial.shared import (
    DB,
    Sale,
    _missing_dimensions_from_payload,
)


# Liệt kê phương án và trạng thái bản vẽ sơ bộ trong phạm vi Sale hiện tại.
def list_proposals(principal: Sale, db: DB) -> ApiResponse:
    rows = query_many(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"sale": principal.user_id},
    )
    enriched = []
    for row in rows:
        missing = _missing_dimensions_from_payload(row.get("payload"))
        enriched.append(
            {
                **row,
                "isDraftOnly": bool(missing),
                "missingDimensions": missing,
            }
        )
    return success_response(data=enriched)
