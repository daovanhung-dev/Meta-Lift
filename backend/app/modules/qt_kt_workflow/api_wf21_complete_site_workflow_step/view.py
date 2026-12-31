"""Điều phối API quy trình kỹ thuật."""

from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    ensure_payment_request,
)
from app.modules.qt_kt_workflow.api_wf21_complete_site_workflow_step import query
from app.modules.qt_kt_workflow.models import StepCompletion
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _bm05_measurements_valid,
    _checklist_passed,
    _confirmed_payment_total,
    _floor_measurements_valid,
    _form,
    _has_customer_notice,
    _has_delivery,
    _has_responsibility,
    _has_sent_task,
    _load_workflow,
    _measurement_row_valid,
    _positive_integer,
    _record_event,
    _require_before_arrival,
    _require_glass_preparation,
    _require_responsibility,
    _skip_step,
)


# Kiểm tra điều kiện của từng bước rồi chuyển site workflow đúng một bước.
def complete_site_workflow_step(
    site_id: Annotated[UUID, Path()],
    step_number: Annotated[int, Path(ge=1, le=16)],
    payload: StepCompletion,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(
            status_code=409, detail="Đối chiếu công trình cũ trước khi chuyển bước."
        )
    if workflow["currentStep"] != step_number:
        raise HTTPException(status_code=409, detail="Bước này không phải bước đang thực hiện.")
    warnings: list[str] = []
    verified_address = ""
    technical_manager = _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    if step_number == 1:
        if (
            not global_admin
            and not technical_manager
            and not (principal.role == "SALE" and workflow["saleId"] == principal.user_id)
        ):
            raise HTTPException(status_code=403, detail="Bước tiếp nhận do KD phụ trách.")
        if workflow["technicianId"] is None:
            raise HTTPException(status_code=409, detail="TP Kỹ thuật cần phân công Kỹ thuật viên.")
        if workflow["contractId"] is None:
            raise HTTPException(status_code=409, detail="Cần có hợp đồng đã ký.")
        if _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT"}) < 30_000_000:
            raise HTTPException(status_code=409, detail="Cần xác nhận đủ cọc 30 triệu.")
        if workflow["houseType"] == "RENOVATION":
            intake = _form(db, site_id, "BM-01")
            if intake is None or not _checklist_passed(
                intake["payload"], {"saleVisitedBeforePlan", "technicianVisitedBeforePlan"}
            ):
                raise HTTPException(
                    status_code=409,
                    detail=(
                        "Nhà cải tạo cần xác nhận KD và Kỹ thuật đã khảo sát "
                        "trước khi thống nhất phương án."
                    ),
                )
    elif step_number == 14:
        if (
            not global_admin
            and not technical_manager
            and not (principal.role == "SALE" and workflow["saleId"] == principal.user_id)
        ):
            raise HTTPException(
                status_code=403, detail="Bàn giao do KD phụ trách cùng TP Kỹ thuật."
            )
    elif step_number == 15:
        _require_responsibility(db, principal.user_id, "MATERIALS")
    elif step_number == 16:
        raise HTTPException(
            status_code=409,
            detail="Hoàn tất BM-11 qua lịch bảo trì đã được giao để lưu phiếu và tạo lịch kế tiếp.",
        )
    elif step_number in {2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13} and (
        workflow["technicianId"] != principal.user_id and not technical_manager and not global_admin
    ):
        raise HTTPException(
            status_code=403,
            detail="Chỉ Kỹ thuật viên phụ trách hoặc TP Kỹ thuật được chuyển bước.",
        )
    if step_number == 2:
        form = _form(db, site_id, "BM-01")
        drawing_refs = form["payload"].get("technicalDrawingRefs") if form is not None else None
        has_two_drawings = (
            isinstance(drawing_refs, list)
            and len(drawing_refs) == 2
            and all(isinstance(ref, str) and ref.strip() for ref in drawing_refs)
            and len({ref.strip() for ref in drawing_refs if isinstance(ref, str)}) == 2
        )
        drawing_count = (
            query_one(
                db,
                query.SELECT_SITE_WORKFLOW_EVIDENCE_01,
                {"site": site_id, "refs": drawing_refs},
            )
            if has_two_drawings
            else None
        )
        renovation_refs = (
            form["payload"].get("renovationSurveyEvidenceRefs") if form is not None else None
        )
        renovation_refs_list = (
            [ref for ref in renovation_refs if isinstance(ref, str)]
            if isinstance(renovation_refs, list)
            else []
        )
        renovation_ref_count = (
            query_one(
                db,
                query.SELECT_SITE_WORKFLOW_EVIDENCE_02,
                {"site": site_id, "refs": renovation_refs},
            )
            if isinstance(renovation_refs, list)
            and renovation_refs
            and all(isinstance(ref, str) and ref.strip() for ref in renovation_refs)
            else None
        )
        has_renovation_survey = False
        if workflow["houseType"] == "RENOVATION" and form is not None:
            measured_at = form["payload"].get("renovationSurveyMeasuredAt")
            notes = form["payload"].get("renovationSurveyNotes")
            try:
                measured_time = datetime.fromisoformat(str(measured_at))
                has_renovation_survey = (
                    measured_time.tzinfo is not None
                    and measured_time.utcoffset() is not None
                    and isinstance(notes, str)
                    and bool(notes.strip())
                    and renovation_ref_count is not None
                    and int(renovation_ref_count["total"]) == len(renovation_refs_list)
                )
            except (ValueError, TypeError):
                has_renovation_survey = False
        has_drawings = (
            has_two_drawings and drawing_count is not None and int(drawing_count["total"]) == 2
        )
        if (
            form is None
            or (not has_drawings and not has_renovation_survey)
            or not form["payload"].get("pitGuidanceSentAt")
            or not form["payload"].get("customerAcknowledgedAt")
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "BM-01 cần bản vẽ kỹ thuật; nhà cải tạo không có bản vẽ cần số đo "
                    "hiện trạng và ảnh/PDF khảo sát. Cả hai trường hợp cần gửi hướng dẫn PIT "
                    "và có xác nhận đã hiểu."
                ),
            )
        if not _has_customer_notice(db, site_id, 2):
            raise HTTPException(status_code=409, detail="Cần lưu tin Zalo gửi hướng dẫn cho khách.")
    if step_number == 3:
        form = _form(db, site_id, "BM-02", payload.sequenceNumber)
        if form is None:
            raise HTTPException(status_code=409, detail="Cần gửi BM-02 L1.")
        concrete_at = form["payload"].get("concreteCompletedAt")
        if not concrete_at:
            raise HTTPException(status_code=409, detail="BM-02 cần ngày giờ đổ bê tông xong.")
        try:
            concrete_time = datetime.fromisoformat(str(concrete_at))
            if concrete_time.tzinfo is None or concrete_time.utcoffset() is None:
                raise ValueError
            elapsed = datetime.now(UTC) - concrete_time.astimezone(UTC)
        except (ValueError, TypeError):
            raise HTTPException(
                status_code=422, detail="concreteCompletedAt không hợp lệ."
            ) from None
        if elapsed.total_seconds() < 72 * 3600:
            raise HTTPException(status_code=409, detail="L1 chỉ được hoàn tất sau đủ 72 giờ.")
        measurements = form["payload"].get("measurements")
        pit_dimensions = (
            "pitLengthMm",
            "pitWidthMm",
            "pitDepthMm",
            "diagonal1Mm",
            "diagonal2Mm",
        )
        pit_needs_squaring = form["payload"].get("pitIrregular", True)
        if not isinstance(pit_needs_squaring, bool):
            raise HTTPException(422, "Cần xác định hố có méo hay không.")
        squared_pit_complete = not pit_needs_squaring or (
            _checklist_passed(form["payload"], {"pitSquaredIfNeeded"})
            and all(
                _positive_integer(form["payload"].get(key))
                for key in ("squaredPitLengthMm", "squaredPitWidthMm")
            )
        )
        if (
            not isinstance(measurements, list)
            or not measurements
            or not _measurement_row_valid(measurements[0])
            or not all(_positive_integer(form["payload"].get(key)) for key in pit_dimensions)
            or not squared_pit_complete
            or not _checklist_passed(
                form["payload"],
                {
                    "concreteAtLeast72Hours",
                    "pitDimensionsMeasured",
                    "diagonalsMeasured",
                    "matchesDrawing",
                    "shaftMeasured",
                    "customerWarned",
                    "evidenceShared",
                },
            )
        ):
            raise HTTPException(
                status_code=409,
                detail="BM-02 cần đủ số đo pit, hai đường chéo, A/B/C/D/H và checklist L1.",
            )
        verified_address = form["payload"].get("verifiedAddress")
        if (
            form["payload"].get("siteAddressConfirmed") is not True
            or not isinstance(verified_address, str)
            or not verified_address.strip()
        ):
            raise HTTPException(
                status_code=409,
                detail="L1 là lượt đầu đến công trình; cần xác nhận địa chỉ thực tế trong BM-02.",
            )
        if not _has_customer_notice(db, site_id, 3, payload.sequenceNumber):
            raise HTTPException(
                status_code=409, detail="Cần lưu khuyến cáo L1 đã gửi khách qua Zalo."
            )
        verified_address = str(form["payload"]["verifiedAddress"]).strip()
    if step_number == 4:
        if workflow["floorCount"] is None:
            raise HTTPException(
                status_code=409, detail="Cần TP Kỹ thuật duyệt số tầng và lượt khảo sát."
            )
        expected = {3: [2], 4: [2], 5: [3], 6: [3, 5], 7: [3, 5]}.get(workflow["floorCount"])
        if expected is None:
            if workflow["measurementPlanApprovedAt"] is None:
                raise HTTPException(
                    status_code=409, detail="Nhà ngoài bảng cần TP Kỹ thuật lập và duyệt lượt."
                )
            expected = list(workflow["plannedMeasurementFloors"] or [])
        if expected:
            for floor in expected:
                record = _form(db, site_id, "BM-03", floor)
                if (
                    record is None
                    or record["payload"].get("floor") != floor
                    or not _floor_measurements_valid(record["payload"], floor)
                    or not _checklist_passed(
                        record["payload"],
                        {
                            "siteOverviewPhoto",
                            "shaftMeasurements",
                            "verticalAlignment",
                            "beamsChecked",
                            "lintelsChecked",
                            "roughDoorsChecked",
                            "customerWarned",
                            "issuesRecorded",
                            "evidenceShared",
                        },
                    )
                ):
                    raise HTTPException(
                        status_code=409, detail=f"Cần hoàn tất BM-03 lượt tầng {floor}."
                    )
                if not _has_customer_notice(db, site_id, 4, floor):
                    raise HTTPException(
                        status_code=409,
                        detail=f"Cần lưu khuyến cáo Zalo cho lượt khảo sát tầng {floor}.",
                    )
    if step_number == 5:
        form = _form(db, site_id, "BM-04")
        if (
            form is None
            or workflow["floorCount"] is None
            or not _positive_integer(form["payload"].get("ohHeightMm"))
            or not form["payload"].get("threePhaseRouteAgreed")
            or not _checklist_passed(
                form["payload"],
                {
                    "ohAgreed",
                    "machineRoom3dShared",
                    "overhead3dShared",
                    "roofChecked",
                    "ventChecked",
                    "liftingHookChecked",
                    "threePhaseRouteAgreed",
                    "shaftMeasured",
                    "customerWarned",
                    "evidenceShared",
                },
            )
            or not _floor_measurements_valid(form["payload"], int(workflow["floorCount"]))
        ):
            raise HTTPException(
                status_code=409, detail="BM-04 cần chiều cao OH và thống nhất đường điện 3P."
            )
        if not _has_customer_notice(db, site_id, 5):
            raise HTTPException(status_code=409, detail="Cần lưu khuyến cáo OH gửi khách qua Zalo.")
    if step_number == 6:
        form = _form(db, site_id, "BM-05", approved=True)
        if (
            form is None
            or workflow["productionApprovedAt"] is None
            or not form["payload"].get("measurementsSummary")
            or workflow["floorCount"] is None
            or not _bm05_measurements_valid(form["payload"], int(workflow["floorCount"]))
            or not _checklist_passed(form["payload"], {"pitCleanPhoto", "shaftClear", "roofAccess"})
        ):
            raise HTTPException(status_code=409, detail="Cần TP Kỹ thuật duyệt BM-05.")
        if workflow["totalAmount"] is None:
            raise HTTPException(
                status_code=409, detail="Cần ghi giá trị hợp đồng trước khi chốt L4."
            )
        minimum = (int(workflow["totalAmount"]) * 40 + 99) // 100
        if (
            _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT", "PRODUCTION"})
            < minimum
        ):
            raise HTTPException(status_code=409, detail="Cần Kế toán xác nhận đủ tổng 40%.")
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 6, "PRODUCTION"):
            raise HTTPException(
                status_code=409,
                detail="Cần lưu người gửi, thời điểm và bằng chứng đề nghị thanh toán 40% cho KD.",
            )
        if not _has_sent_task(db, site_id, "PRODUCTION_ORDER", 6):
            raise HTTPException(
                status_code=409,
                detail="TP Kỹ thuật cần ghi nhận đã gửi đơn đặt sản xuất kèm bằng chứng.",
            )
    if step_number == 7:
        if workflow["elevatorType"] not in {"GLASS", "MASONRY"}:
            raise HTTPException(
                status_code=409, detail="BM-01 cần xác định loại thang trước khi đặt hàng."
            )
        _require_before_arrival(
            db, site_id, "BM-06" if workflow["elevatorType"] == "GLASS" else "BM-07"
        )
    if step_number == 8:
        if workflow["elevatorType"] == "MASONRY":
            raise HTTPException(status_code=409, detail="Thang hố gạch bỏ qua bước lắp khung.")
        if not _has_delivery(db, site_id, "FRAME"):
            raise HTTPException(status_code=409, detail="Cần ghi nhận khung đã về công trình.")
        form = _form(db, site_id, "BM-06")
        if (
            form is None
            or form["payload"].get("frameWrapped") is not True
            or not _checklist_passed(
                form["payload"],
                {
                    "frameInstalledWrapped",
                    "gapChecked",
                    "frontStoneWarned",
                    "remainingRisksWarned",
                },
            )
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "Cần xác nhận khung đã lắp, bọc, kiểm tra khe hở và nhắc chủ nhà "
                    "về đá mặt tiền."
                ),
            )
    if step_number == 9:
        if not _has_delivery(db, site_id, "ELEVATOR"):
            raise HTTPException(status_code=409, detail="Cần ghi nhận thang đã về công trình.")
        form = _form(db, site_id, "BM-07")
        _require_before_arrival(db, site_id, "BM-07")
        if form is None:
            raise HTTPException(409, "Thiếu BM-07.")
        if form["payload"].get("mechanicalInstalledToUdPoint") is not True or not _checklist_passed(
            form["payload"], {"mechanicalInstalledToUdPoint"}
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "BM-07 cần xác nhận cơ khí đã lắp đến vị trí có thể chạy UD và có bằng chứng."
                ),
            )
        if workflow["totalAmount"] is None:
            warnings.append("Chưa có giá trị hợp đồng nên chưa tính được đợt 50%.")
        else:
            delivery_threshold = (int(workflow["totalAmount"]) * 90 + 99) // 100
            paid = _confirmed_payment_total(
                db,
                workflow["contractId"],
                {"DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"},
            )
            if paid < delivery_threshold:
                raise HTTPException(
                    status_code=409,
                    detail="Bước 9 cần Kế toán xác nhận đã thu đủ lũy kế 90% khi thang về.",
                )
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 9, "DELIVERY"):
            raise HTTPException(
                status_code=409,
                detail="Cần ghi nhận Kế toán đã giao và KD đã gửi đề nghị chuẩn bị 50% cho khách.",
            )
    if step_number == 10:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("manualRunPassed") is not True
            or not _checklist_passed(form["payload"], {"manualRunPassed"})
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận chạy UD trong BM-09.")
    if step_number == 11:
        form = _form(db, site_id, "BM-07")
        if (
            form is None
            or form["payload"].get("mechanicalComplete") is not True
            or not _checklist_passed(
                form["payload"], {"landingStainlessChecked", "reportPhotosComplete"}
            )
        ):
            raise HTTPException(
                status_code=409, detail="Cần xác nhận cơ khí hoàn thành trong BM-07."
            )
    if step_number == 12:
        code = "BM-08" if workflow["elevatorType"] == "GLASS" else "BM-07"
        form = _form(db, site_id, code)
        field = "glassInstallationPassed" if code == "BM-08" else "masonryFinishingPassed"
        required_checks = (
            {
                "mechanicalComplete",
                "frameAndFrontStoneReady",
                "stainlessUndamaged",
                "cornerTrimCorrect",
                "coverTrimJoined",
                "coverTrimUndamaged",
                "glassProjectionChecked",
                "floorSealDone",
                "frontAndDoorSealDone",
                "wallGapTrimDone",
                "ceilingTrimDone",
                "cabinGlassClean",
                "saleAppearanceReviewed",
            }
            if code == "BM-08"
            else {"masonryFinished", "callButtonHoleDrilled"}
        )
        if (
            form is None
            or form["payload"].get(field) is not True
            or not _checklist_passed(form["payload"], required_checks)
        ):
            raise HTTPException(status_code=409, detail=f"Cần hoàn tất checklist {code}.")
        if workflow["elevatorType"] == "MASONRY":
            finish_material = form["payload"].get("masonrySurfaceType")
            if finish_material not in {"TILE", "STONE"}:
                raise HTTPException(
                    status_code=409,
                    detail="BM-07 cần xác nhận mặt cửa hố gạch dùng ốp gạch hay ốp đá.",
                )
            if finish_material == "TILE" and not _checklist_passed(
                form["payload"], {"sillProtected"}
            ):
                raise HTTPException(
                    status_code=409,
                    detail="Ốp gạch cần xác nhận đã dán băng bảo vệ sill cửa.",
                )
            if form["payload"].get("masonryFinishingPassed") is not True:
                raise HTTPException(status_code=409, detail="Hố gạch chưa hoàn tất các mục BM-07.")
        else:
            _require_glass_preparation(db, site_id)
            if not _has_delivery(db, site_id, "GLASS"):
                raise HTTPException(
                    status_code=409, detail="Cần ghi nhận kính đã về trước khi lắp."
                )
    if step_number == 13:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("automaticRunStable") is not True
            or not _checklist_passed(
                form["payload"],
                {"automaticRunPassed", "doorsRunNormally", "safetyDevicesConnected"},
            )
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận chạy tự động ổn định.")
    if step_number == 14:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("inspectionPassed") is not True
            or form["payload"].get("customerHandoverComplete") is not True
            or not str(form["payload"].get("handoverNotes") or "").strip()
            or not form["payload"].get("handoverEvidenceRefs")
            or not _checklist_passed(
                form["payload"],
                {
                    "inspectionScheduled",
                    "inspectionPassed",
                    "customerHandoverComplete",
                    "paymentRequested",
                    "paymentComplete",
                },
            )
        ):
            raise HTTPException(status_code=409, detail="Cần đạt kiểm định và bàn giao theo BM-09.")
        if workflow["elevatorType"] == "GLASS" and _form(db, site_id, "BM-08") is None:
            raise HTTPException(status_code=409, detail="Thang kính cần BM-08 đã gửi.")
        if workflow["customerId"] is None:
            raise HTTPException(
                status_code=409, detail="Cần liên kết tài khoản khách trước bàn giao."
            )
        contract = query_one(
            db,
            query.SELECT_CONTRACTS_03,
            {"project": workflow["projectId"]},
        )
        if contract is None or contract["total_amount"] is None:
            raise HTTPException(status_code=409, detail="Cần ghi giá trị hợp đồng.")
        if (
            _confirmed_payment_total(
                db,
                contract["id"],
                {"DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"},
            )
            < contract["total_amount"]
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận đã thu đủ giá trị hợp đồng.")
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 14, "HANDOVER"):
            raise HTTPException(
                status_code=409,
                detail="Cần ghi nhận đề nghị thu 10% cuối đã được gửi cho khách.",
            )
    if step_number == 15 and workflow["maintenanceAcceptedAt"] is None:
        raise HTTPException(
            status_code=409, detail="Phòng Bảo trì cần xác nhận tiếp nhận công trình."
        )
    result = query_one(
        db,
        query.UPDATE_SITE_WORKFLOW_STEPS_04,
        {
            "site": site_id,
            "step": step_number,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    if result is None:
        raise HTTPException(
            status_code=409, detail="Bước đã được hoàn tất hoặc chuyển bởi người khác."
        )
    if step_number == 7 and workflow["elevatorType"] == "MASONRY":
        _skip_step(db, site_id, 8, principal, "Không áp dụng với thang hố gạch.")
        next_step = 9
    else:
        next_step = step_number + 1
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOWS_05,
        {"site": site_id, "next": min(next_step, 16)},
    )
    if next_step == 9 and workflow["contractId"] is not None:
        ensure_payment_request(
            db,
            workflow["contractId"],
            "DELIVERY",
            site_id=site_id,
            actor_id=principal.user_id,
        )
    if step_number == 3:
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_06,
            {"site": site_id},
        )
        execute_query(
            db,
            query.UPDATE_PROJECTS_07,
            {"project": workflow["projectId"]},
        )
    if step_number == 3:
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_08,
            {
                "site": site_id,
                "actor": principal.user_id,
                "address": verified_address,
            },
        )
    if step_number == 6:
        execute_query(
            db,
            query.UPDATE_PROJECTS_09,
            {"project": workflow["projectId"]},
        )
    if step_number == 14:
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_10,
            {"site": site_id},
        )
    if step_number == 9:
        execute_query(
            db,
            query.UPDATE_PROJECTS_11,
            {"project": workflow["projectId"]},
        )
    if step_number == 15:
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_12,
            {"site": site_id},
        )
        execute_query(
            db,
            query.UPDATE_PROJECTS_13,
            {"project": workflow["projectId"]},
        )
    _record_event(
        db,
        site_id,
        principal,
        "STEP_COMPLETED",
        step=step_number,
        details={"sequenceNumber": payload.sequenceNumber, "fields": payload.fields},
    )
    db.commit()
    return success_response(
        data={
            "siteId": site_id,
            "completedStep": step_number,
            "currentStep": min(next_step, 16),
            "warnings": warnings,
        },
        settings=request.app.state.settings,
    )
