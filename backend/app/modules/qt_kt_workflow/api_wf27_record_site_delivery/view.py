"""Điều phối API quy trình kỹ thuật."""

import json
from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf27_record_site_delivery import query
from app.modules.qt_kt_workflow.models import DeliveryRecord
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _load_workflow,
    _record_event,
    _require_before_arrival,
    _require_glass_preparation,
    _require_site_evidence,
)


# Ghi riêng thời điểm khung, thang hoặc kính thực tế đến công trình.
def record_site_delivery(
    site_id: Annotated[UUID, Path()],
    payload: DeliveryRecord,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Đối chiếu công trình trước khi ghi hàng về.")
    if workflow["technicianId"] != principal.user_id and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(status_code=403, detail="Chỉ KT phụ trách hoặc TP KT ghi hàng về.")
    if workflow["currentStep"] < 7:
        raise HTTPException(status_code=409, detail="Chưa đến bước rà soát trước khi hàng về.")
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if payload.arrivedAt > datetime.now(UTC) + tolerance:
        raise HTTPException(status_code=422, detail="Thời điểm hàng về không thể ở tương lai.")
    if payload.deliveryType == "FRAME":
        if workflow["elevatorType"] != "GLASS":
            raise HTTPException(status_code=409, detail="Thang hố gạch không có đợt khung.")
        if workflow["currentStep"] < 8:
            raise HTTPException(status_code=409, detail="Cần hoàn tất rà soát khung trước.")
    elif payload.deliveryType == "ELEVATOR" and workflow["currentStep"] < 9:
        raise HTTPException(status_code=409, detail="Cần hoàn tất rà soát thang trước.")
    elif payload.deliveryType == "GLASS" and (
        workflow["elevatorType"] != "GLASS" or workflow["currentStep"] < 12
    ):
        raise HTTPException(status_code=409, detail="Chỉ ghi đợt kính tại bước hoàn thiện kính.")
    if payload.deliveryType == "GLASS":
        _require_glass_preparation(db, site_id)
    else:
        _require_before_arrival(
            db, site_id, "BM-06" if payload.deliveryType == "FRAME" else "BM-07"
        )
    _require_site_evidence(db, site_id, payload.evidenceRefs, "PHOTO")
    duplicate = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_DELIVERIES_01,
        {
            "site": site_id,
            "type": payload.deliveryType,
            "sequence": payload.sequenceNumber,
        },
    )
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Đợt hàng này đã được ghi nhận.")
    delivery = query_one(
        db,
        query.INSERT_SITE_WORKFLOW_DELIVERIES_02,
        {
            "site": site_id,
            "type": payload.deliveryType,
            "sequence": payload.sequenceNumber,
            "arrived": payload.arrivedAt.astimezone(UTC),
            "actor": principal.user_id,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if delivery is None:
        raise HTTPException(status_code=500, detail="Không lưu được đợt hàng về.")
    column = {
        "FRAME": "frame_arrived_at",
        "ELEVATOR": "elevator_arrived_at",
    }.get(payload.deliveryType)
    if column is not None:
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_03.format(column=column),
            {"site": site_id, "arrived": payload.arrivedAt.astimezone(UTC)},
        )
    _record_event(
        db,
        site_id,
        principal,
        "DELIVERY_RECORDED",
        step=workflow["currentStep"],
        entity_id=delivery["id"],
        details={"deliveryType": payload.deliveryType, "sequenceNumber": payload.sequenceNumber},
    )
    db.commit()
    return success_response(data=delivery, settings=request.app.state.settings)
