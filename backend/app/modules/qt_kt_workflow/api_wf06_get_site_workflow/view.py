"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated, Any
from uuid import UUID

from fastapi import Path

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf06_get_site_workflow import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
)


# Trả tiến độ, các lần biểu mẫu, phân công, chứng cứ Zalo và sự kiện.
def get_site_workflow(
    site_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    steps = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_STEPS_01,
        {"site": site_id},
    )
    forms = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_FORMS_02,
        {"site": site_id},
    )
    events = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_EVENTS_03,
        {"site": site_id},
    )
    notices = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_NOTICES_04,
        {"site": site_id},
    )
    deliveries = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_DELIVERIES_05,
        {"site": site_id},
    )
    tasks = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_TASKS_06,
        {"site": site_id, "actor": principal.user_id},
    )
    issues = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_ISSUES_07,
        {"site": site_id},
    )
    legacy_snapshot = (
        query_one(
            db,
            query.SELECT_SITE_WORKFLOW_LEGACY_SNAPSHOTS_08,
            {"site": site_id},
        )
        if workflow["legacyReviewRequired"]
        else None
    )
    public_workflow = dict(workflow)
    if principal.role == "CUSTOMER":
        for private_key in ("saleId", "customerId", "contractId", "totalAmount"):
            public_workflow.pop(private_key, None)
        steps = [
            {key: value for key, value in item.items() if key not in {"completedBy", "reason"}}
            for item in steps
        ]
    data: dict[str, Any] = {
        "workflow": public_workflow,
        "steps": steps,
        "forms": forms,
        "events": events,
        "notices": notices,
        "issues": issues,
        "deliveries": deliveries,
        "tasks": tasks,
        "legacySnapshot": legacy_snapshot,
    }
    if principal.role != "CUSTOMER":
        data["lastIssueReview"] = query_one(
            db,
            query.SELECT_SITE_WORKFLOW_EVENTS_09,
            {"site": site_id},
        )
    if principal.role == "CUSTOMER":
        data["forms"] = [
            {key: value for key, value in item.items() if key != "payload"} for item in forms
        ]
        data["events"] = []
        data["issues"] = []
        data["deliveries"] = []
        data["tasks"] = []
        data["legacySnapshot"] = None
        data["notices"] = [item for item in notices if item["recipientGroup"] == "CUSTOMER"]
    return success_response(data=data)
