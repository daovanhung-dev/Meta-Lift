"""Điều phối API quy trình kỹ thuật."""

from uuid import UUID

from fastapi import Request

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf28_review_workflow_issues import query
from app.modules.qt_kt_workflow.models import IssueReview
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Lưu lần rà soát tuần của TP KT vào lịch sử công trình.
def review_workflow_issues(
    site_id: UUID, payload: IssueReview, principal: Principal, db: DB, request: Request
) -> ApiResponse:
    _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    issues = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_ISSUES_01,
        {"site": site_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        details={"review": "BM-10", "notes": payload.notes, "issues": issues},
    )
    db.commit()
    return success_response(
        data={"reviewedCount": len(issues)}, settings=request.app.state.settings
    )
