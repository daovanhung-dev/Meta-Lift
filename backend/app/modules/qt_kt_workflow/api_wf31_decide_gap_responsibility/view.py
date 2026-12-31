"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf31_decide_gap_responsibility import query
from app.modules.qt_kt_workflow.models import GapDecision
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# TP Kỹ thuật adjudicate trách nhiệm khe hở từ 50 mm theo mức đủ của chứng cứ.
def decide_gap_responsibility(
    site_id: Annotated[UUID, Path()],
    issue_id: Annotated[UUID, Path()],
    payload: GapDecision,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    issue = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_ISSUES_01,
        {"id": issue_id, "site": site_id},
    )
    if issue is None or issue["gap_millimeters"] is None or float(issue["gap_millimeters"]) < 50:
        raise HTTPException(
            status_code=409, detail="Quyết định này chỉ áp dụng cho khe hở từ 50 mm."
        )
    notices = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_NOTICES_02,
        {"site": site_id},
    )
    expected_floors = {
        3: [2],
        4: [2],
        5: [3],
        6: [3, 5],
        7: [3, 5],
    }.get(workflow["floorCount"])
    if expected_floors is None:
        expected_floors = list(workflow["plannedMeasurementFloors"] or [])
    expected_turns = [{"stepNumber": 3, "sequenceNumber": 1}]
    expected_turns.extend({"stepNumber": 4, "sequenceNumber": floor} for floor in expected_floors)
    expected_turns.append({"stepNumber": 5, "sequenceNumber": 1})
    present_turns = {
        (notice["stepNumber"], notice["sequenceNumber"])
        for notice in notices
        if notice["recipientGroup"] == "CUSTOMER" and notice["evidenceRefs"]
    }
    missing_turns = [
        turn
        for turn in expected_turns
        if (turn["stepNumber"], turn["sequenceNumber"]) not in present_turns
    ]
    reason = f"{payload.evidenceAssessment}: {payload.reason.strip()}"
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOW_ISSUES_03,
        {
            "responsibility": payload.responsibility,
            "actor": principal.user_id,
            "reason": reason,
            "issue": issue_id,
            "site": site_id,
        },
    )
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        entity_id=issue_id,
        details={
            "gapResponsibility": payload.responsibility,
            "evidenceAssessment": payload.evidenceAssessment,
            "reason": payload.reason,
            "noticeCount": len(notices),
            "expectedTurns": expected_turns,
            "missingTurns": missing_turns,
            "notices": notices,
        },
    )
    db.commit()
    return success_response(
        data={
            "issueId": issue_id,
            "responsibility": payload.responsibility,
            "evidenceAssessment": payload.evidenceAssessment,
            "noticeCount": len(notices),
            "expectedTurns": expected_turns,
            "missingTurns": missing_turns,
        },
        settings=request.app.state.settings,
    )
