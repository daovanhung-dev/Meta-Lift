"""Điều phối API bảo trì."""

from io import BytesIO
from typing import Annotated
from uuid import UUID

from fastapi import Form, HTTPException, Request, UploadFile
from PIL import Image

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance import service
from app.modules.maintenance.api_mt02_checkin import query
from app.modules.maintenance.service import (
    DB,
    Tech,
)
from app.utils.geo import distance_meters


# Chấp nhận GPS đúng ngưỡng, giữ ảnh riêng tư để Admin duyệt ngoại lệ.
def checkin(
    identifier: UUID,
    request: Request,
    db: DB,
    tech: Tech,
    latitude: Annotated[float | None, Form(ge=-90, le=90)] = None,
    longitude: Annotated[float | None, Form(ge=-180, le=180)] = None,
    accuracy: Annotated[float | None, Form(ge=0, le=100000)] = None,
    reason: Annotated[str, Form(max_length=1000)] = "",
    photo: UploadFile | None = None,
) -> ApiResponse:
    settings = request.app.state.settings
    row = service.due(db, identifier, tech.user_id)
    distance = None
    if latitude is not None and longitude is not None and accuracy is not None:
        distance = distance_meters(
            float(str(row["latitude"])), float(str(row["longitude"])), latitude, longitude
        )
    limit = settings.constants.gps_max_distance_meters
    approved = (
        distance is not None and accuracy is not None and distance <= limit and accuracy <= limit
    )
    image = None
    if not approved:
        if not reason.strip() or not photo:
            raise HTTPException(422, "Cần ảnh tại công trình và lý do để Admin duyệt.")
        image = photo.file.read(settings.constants.media_max_upload_bytes + 1)
        if len(image) > settings.constants.media_max_upload_bytes:
            raise HTTPException(413)
        try:
            with Image.open(BytesIO(image)) as picture:
                if picture.format not in {"JPEG", "PNG", "WEBP"}:
                    raise ValueError
                picture.verify()
        except (OSError, ValueError, Image.DecompressionBombError) as exc:
            raise HTTPException(422, "Ảnh không hợp lệ.") from exc
    status = "APPROVED" if approved else "PENDING"
    inserted = query_one(
        db,
        query.SQL_01,
        dict(
            id=identifier,
            tech=tech.user_id,
            lat=latitude,
            lon=longitude,
            accuracy=accuracy,
            distance=distance,
            reason=reason,
            image=image,
            status=status,
        ),
    )
    if not inserted:
        raise HTTPException(409)
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_CHECKIN",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(data={"status": status, "distance": distance}, settings=settings)
