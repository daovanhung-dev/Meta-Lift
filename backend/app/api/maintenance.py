"""Đăng ký các API bảo trì."""

from fastapi import APIRouter

from app.modules.maintenance.api_mt01_assign.view import assign
from app.modules.maintenance.api_mt02_checkin.view import checkin
from app.modules.maintenance.api_mt03_review.view import review
from app.modules.maintenance.api_mt04_reschedule.view import reschedule
from app.modules.maintenance.api_mt05_complete.view import complete
from app.modules.maintenance.api_mt06_history.view import history
from app.modules.maintenance.api_mt07_maintenance_detail.view import maintenance_detail
from app.modules.maintenance.api_mt08_submit_maintenance_feedback.view import (
    submit_maintenance_feedback,
)

router = APIRouter(tags=["maintenance"])

router.add_api_route("/admin/sites/{site}/maintenance", assign, methods=["POST"])
router.add_api_route("/engineer/service-schedules/{identifier}/checkin", checkin, methods=["POST"])
router.add_api_route("/admin/maintenance-schedules/{identifier}/review", review, methods=["POST"])
router.add_api_route(
    "/engineer/service-schedules/{identifier}/reschedule", reschedule, methods=["POST"]
)
router.add_api_route(
    "/engineer/service-schedules/{identifier}/complete", complete, methods=["POST"]
)
router.add_api_route("/guest/projects/{project}/maintenance", history, methods=["GET"])
router.add_api_route(
    "/guest/projects/{project}/maintenance/{schedule_id}", maintenance_detail, methods=["GET"]
)
router.add_api_route(
    "/guest/projects/{project}/maintenance/{schedule_id}/feedback",
    submit_maintenance_feedback,
    methods=["POST"],
    status_code=201,
)
