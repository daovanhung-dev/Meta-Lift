"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    ensure_payment_request,
    issue_payment_request,
)
from app.modules.qt_kt_workflow.api_wf07_create_workflow_task import query
from app.modules.qt_kt_workflow.models import WorkflowTaskCreate
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _confirmed_payment_total,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Giao việc thanh toán hoặc đặt sản xuất cho đúng người phụ trách nội bộ.
def create_workflow_task(
    site_id: Annotated[UUID, Path()],
    payload: WorkflowTaskCreate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    if payload.taskType == "PAYMENT_REQUEST":
        if not global_admin:
            _require_responsibility(db, principal.user_id, "ACCOUNTING")
        allowed_current_steps = {
            6: {6},
            9: {7, 8, 9},
            14: {14},
        }
        if workflow["currentStep"] not in allowed_current_steps[payload.stepNumber]:
            raise HTTPException(
                status_code=409,
                detail="Chỉ giao đề nghị thanh toán trong giai đoạn tương ứng của QT-KT-01.",
            )
        assignee = workflow["saleId"]
        if assignee is None:
            raise HTTPException(status_code=409, detail="Công trình chưa có KD phụ trách.")
        if workflow["contractId"] is None:
            raise HTTPException(status_code=409, detail="Công trình chưa có hợp đồng đã ký.")
        if payload.installment is None:
            raise HTTPException(status_code=422, detail="Đề nghị thanh toán cần có đợt thu.")
        payment_request = ensure_payment_request(
            db,
            workflow["contractId"],
            payload.installment,
            site_id=site_id,
            actor_id=principal.user_id,
        )
        if payment_request is None:
            raise HTTPException(
                status_code=409,
                detail="Không còn số tiền phải đề nghị ở mốc thanh toán này.",
            )
        if payment_request["status"] == "DRAFT":
            payment_request = issue_payment_request(db, payment_request["id"], principal.user_id)
        payment_request_id = payment_request["id"]
        instructions = payload.instructions.strip()
    else:
        if not global_admin:
            _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
        if workflow["currentStep"] != 6:
            raise HTTPException(status_code=409, detail="Đơn sản xuất chỉ được giao ở bước L4.")
        if (
            workflow["contractId"] is None
            or workflow["totalAmount"] is None
            or workflow["productionApprovedAt"] is None
        ):
            raise HTTPException(
                status_code=409,
                detail="Cần TP Kỹ thuật duyệt BM-05 và có giá trị hợp đồng trước khi đặt sản xuất.",
            )
        minimum = (int(workflow["totalAmount"]) * 40 + 99) // 100
        if (
            _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT", "PRODUCTION"})
            < minimum
        ):
            raise HTTPException(
                status_code=409,
                detail="Chưa xác nhận đủ 40% nên chưa được gửi đơn sản xuất.",
            )
        assignee = principal.user_id
        instructions = payload.instructions.strip()
        payment_request_id = None
    duplicate = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_TASKS_01,
        {
            "site": site_id,
            "type": payload.taskType,
            "step": payload.stepNumber,
            "installment": payload.installment,
            "assignee": assignee,
        },
    )
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Đã có giao việc đang chờ xử lý cho đợt này.")
    task = query_one(
        db,
        query.INSERT_SITE_WORKFLOW_TASKS_02,
        {
            "site": site_id,
            "type": payload.taskType,
            "step": payload.stepNumber,
            "installment": payload.installment,
            "assignee": assignee,
            "actor": principal.user_id,
            "instructions": instructions,
            "payment_request": payment_request_id,
        },
    )
    if task is None:
        raise HTTPException(status_code=500, detail="Không tạo được giao việc nội bộ.")
    _record_event(
        db,
        site_id,
        principal,
        "TASK_CREATED",
        step=payload.stepNumber,
        entity_id=task["id"],
        details={"taskType": payload.taskType, "installment": payload.installment},
    )
    db.commit()
    return success_response(data=task, settings=request.app.state.settings)
