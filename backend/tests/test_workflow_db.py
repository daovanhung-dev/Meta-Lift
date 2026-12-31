"""Kiểm thử qua HTTP với PostgreSQL riêng đã áp dụng migration."""

import json
import os
from datetime import UTC, date, datetime, time, timedelta
from io import BytesIO
from uuid import uuid4
from zoneinfo import ZoneInfo

import pytest
from fastapi.testclient import TestClient
from PIL import Image
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.security.access_token import decode_access_token
from app.core.security.password import hash_password
from app.main import create_app
from app.modules.maintenance import service as maintenance_service
from app.modules.maintenance.api_mt05_complete import view as maintenance_complete
from app.modules.maintenance.worker import publish


# Kiểm tra hồ sơ xuyên suốt bốn vai trò bằng dữ liệu độc lập từng lượt.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
@pytest.mark.parametrize("kind, floors", [("GLASS", 6), ("MASONRY", 4)])
def test_signed_project(tmp_path, monkeypatch, kind, floors):
    url = os.environ["METALIFT_QA_DB"]
    settings = Settings(
        _env_file=None,
        database_url=os.getenv("METALIFT_QA_APP", url),
        media_storage_root=str(tmp_path),
    )
    prefix = uuid4().hex
    phone = "+849" + str(uuid4().int)[:8]
    password = uuid4().hex
    with create_engine(url).begin() as db:
        for role, suffix in (
            ("ADMIN", ""),
            ("SALE", ""),
            ("TECHNICIAN", ""),
            ("CUSTOMER", ""),
            ("CUSTOMER", "-OTHER"),
        ):
            db.execute(
                text("""INSERT INTO metalift.user_accounts
                (role,username,display_name,password_hash,is_active,admin_scope)
                VALUES (:role,:name,:role,:password,true,:scope)"""),
                dict(
                    role=role,
                    name="QA-S003-" + prefix + "-" + role + suffix,
                    password=hash_password(password),
                    scope="GLOBAL" if role == "ADMIN" else None,
                ),
            )
    client_ip = "198.51.100." + str(uuid4().int % 254 + 1)
    app = create_app(settings)
    with TestClient(app, client=(client_ip, 54321)) as client:
        # Gửi lệnh kèm khóa và kiểm tra mã HTTP trước khi đọc dữ liệu.
        def call(path, body, token="", code=200, method="POST", **kwargs):
            headers = {"Idempotency-Key": str(uuid4())}
            if token:
                headers["Authorization"] = "Bearer " + token
            r = client.request(method, "/api/v1/" + path, headers=headers, json=body, **kwargs)
            assert r.status_code == code, (path, r.status_code, r.json())
            return r.json()["data"]

        # Đăng nhập bằng tài khoản thử nghiệm riêng.
        def login(role, suffix=""):
            return call(
                "auth/login",
                dict(identifier="QA-S003-" + prefix + "-" + role + suffix, password=password),
            )

        manager = login("ADMIN")
        admin = manager["accessToken"]
        sale = login("SALE")
        tech = login("TECHNICIAN")
        other_customer = login("CUSTOMER", "-OTHER")
        st = sale["accessToken"]
        lead = dict(
            phone=phone,
            fullName="Khách QA",
            age=35,
            address="Địa chỉ QA",
            objective="Lắp thang",
            initialPotential="UNKNOWN",
        )
        batch = call("admin/leads/bulk", dict(rows=[lead, lead, {}]), admin)
        assert [r["status"] for r in batch["results"]] == ["CREATED", "DUPLICATE", "INVALID"]
        lid = batch["results"][0]["leadId"]
        call("admin/leads/assignments", dict(leadIds=[lid], saleId=sale["user"]["id"]), admin)
        code = call(f"chat/leads/{lid}/invite", {}, st)["code"]
        msg = dict(clientId=str(uuid4()), text="Chào anh chị")
        sent = call(f"chat/leads/{lid}/messages", msg, st)
        assert call(f"chat/leads/{lid}/messages", msg, st) == sent
        reply = client.post(
            "/api/v1/chat/guest",
            headers={"X-Chat-Invite": code},
            json=dict(clientId=str(uuid4()), text="Tôi muốn lắp thang"),
        )
        assert reply.status_code == 200
        owner = dict(
            fullName=lead["fullName"],
            age=35,
            address=lead["address"],
            nationalId="000000000001",
            serviceName="Thang máy",
        )
        request = call("sale/contract-creation-requests", dict(leadId=lid, customer=owner), st, 201)
        rid = request["requestId"]
        call(f"admin/contract-creation-requests/{rid}/decision", dict(decision="APPROVE"), admin)
        now = datetime.now(UTC)
        record = call(
            f"sale/contract-creation-requests/{rid}/signing-records",
            dict(plannedDate=now.date().isoformat()),
            st,
        )
        signing = "sale/signing-records/" + record["recordId"]
        photo = BytesIO()
        Image.new("RGB", (640, 480)).save(photo, "JPEG")
        uploaded = call(
            signing + "/photos",
            None,
            st,
            201,
            files={"file": ("qa.jpg", photo.getvalue(), "image/jpeg")},
            data={"metadata": json.dumps({"capturedAt": now.isoformat()})},
        )
        project = call(
            signing + "/confirm", dict(signedAt=now.isoformat(), photoIds=[uploaded["photoId"]]), st
        )["projectId"]
        profile = call(
            f"sale/projects/{project}/owner",
            dict(fullName=owner["fullName"], address=owner["address"], floorCount=floors),
            st,
        )
        initial = dict(
            identifier=profile["username"], password=settings.constants.customer_initial_password
        )
        call("auth/login", initial | {"identifier": phone}, code=401)
        ticket = call("auth/login", initial)
        assert ticket["mustChangePassword"] and "accessToken" not in ticket
        change = dict(changeTicket=ticket["changeTicket"], newPassword=password)
        call("auth/first-password", change)
        call("auth/first-password", change, code=401)
        guest = call("auth/login", dict(identifier=phone, password=password))["accessToken"]
        # Chỉ Customer được liên kết mới nhìn thấy Project và tiến độ của mình.
        own_project = client.get(
            f"/api/v1/guest/projects/{project}",
            headers={"Authorization": "Bearer " + guest},
        )
        assert own_project.status_code == 200, own_project.text
        foreign_list = client.get(
            "/api/v1/guest/projects",
            headers={"Authorization": "Bearer " + other_customer["accessToken"]},
        )
        assert foreign_list.status_code == 200, foreign_list.text
        assert all(row["projectId"] != project for row in foreign_list.json()["data"])
        for path in (
            f"/api/v1/guest/projects/{project}",
            f"/api/v1/guest/projects/{project}/progress",
        ):
            foreign_detail = client.get(
                path,
                headers={"Authorization": "Bearer " + other_customer["accessToken"]},
            )
            assert foreign_detail.status_code == 404, (path, foreign_detail.text)
        handover = dict(
            projectId=project,
            ownerDetails=dict(fullName=owner["fullName"], address=owner["address"], phone=phone),
        )
        call("sale/project-requests", handover, st, 409)
        call(f"guest/projects/{project}/address", dict(revision=1, confirmed=True), guest)
        request = call("sale/project-requests", handover, st, 201)
        call(
            f"admin/project-requests/{request['requestId']}/assignments",
            dict(technicianId=tech["user"]["id"]),
            admin,
            201,
        )
        result = client.get(
            "/api/v1/engineer/projects/" + project,
            headers={"Authorization": "Bearer " + tech["accessToken"]},
        )
        assert result.status_code == 200
        assert result.json()["data"]["stage"] == "INITIAL_SURVEY"
        assert len(result.json()["data"]["sites"]) == 1
        pre_maintenance_schedules = client.get(
            "/api/v1/engineer/service-schedules",
            headers={"Authorization": "Bearer " + tech["accessToken"]},
        )
        assert pre_maintenance_schedules.status_code == 200, pre_maintenance_schedules.text
        assert client.get("/api/v1/chat/guest", headers={"X-Chat-Invite": code}).status_code == 401
        customer_id = call("auth/login", dict(identifier=phone, password=password))["user"]["id"]
        history = client.get(
            f"/api/v1/chat/leads/{lid}/messages",
            params={"peer": sale["user"]["id"]},
            headers={"Authorization": "Bearer " + guest},
        )
        assert len(history.json()["data"]) == 2
        call(
            f"chat/leads/{lid}/messages",
            dict(clientId=str(uuid4()), recipientId=customer_id, text="Hẹn khảo sát"),
            tech["accessToken"],
        )
        call(
            f"chat/leads/{lid}/messages",
            dict(clientId=str(uuid4()), recipientId=tech["user"]["id"], text="Đồng ý"),
            guest,
        )
        timeline = client.get(
            f"/api/v1/admin/projects/{project}/timeline",
            params={"page": 1, "pageSize": 30},
            headers={"Authorization": "Bearer " + admin},
        )
        assert timeline.status_code == 200, timeline.text
        assert timeline.json()["success"] is True

        site = result.json()["data"]["sites"][0]["siteId"]
        tt = tech["accessToken"]
        workflow = f"sites/{site}/workflow"
        contract = call(workflow, None, st, method="GET")["workflow"]["contractId"]
        payment = f"contracts/{contract}"
        for role, user in [
            ("ACCOUNTING", manager),
            ("TECHNICAL_MANAGER", manager),
            ("MATERIALS", manager),
            ("MAINTENANCE", tech),
        ]:
            call(
                f"admin/staff/{user['user']['id']}/responsibilities",
                dict(responsibility=role),
                admin,
                method="PUT",
            )
        call(
            f"engineer/projects/{project}/sites/{site}/location",
            dict(
                address=owner["address"],
                latitude=21.0285,
                longitude=105.8542,
                reason="Xác nhận công trình",
            ),
            tt,
            method="PATCH",
        )
        call(payment + "/amount", dict(totalAmount=100_000_000), st, method="PUT")

        # Tải chứng cứ qua API thật để kiểm tra quyền và liên kết công trình.
        def evidence(kind="PHOTO", token=tt):
            return call(
                f"media/sites/{site}/workflow-evidence",
                None,
                token,
                201,
                files={"file": ("qa.jpg", photo.getvalue(), "image/jpeg")},
                data={"evidenceType": kind},
            )["mediaRef"]

        ref = evidence()
        timestamp = now.isoformat()

        # Ghi khoản thu và đối soát bằng tài khoản có chức trách kế toán.
        def pay(installment, amount):
            receipt = call(
                payment + "/payments",
                dict(
                    installment=installment, amount=amount, receivedAt=timestamp, evidenceRefs=[ref]
                ),
                st,
                201,
            )
            call(payment + "/payments/" + receipt["receiptId"] + "/confirm", {}, admin)

        # Thực hiện giao việc và ghi nhận người gửi bên ngoài.
        def task(step, installment=None):
            body = dict(
                stepNumber=step, taskType="PRODUCTION_ORDER", instructions="Gửi hồ sơ đã xác nhận"
            )
            if installment:
                body.update(taskType="PAYMENT_REQUEST", installment=installment)
            job = call(workflow + "/tasks", body, admin, 201)
            sent = dict(sentAt=timestamp, evidenceRefs=[ref])
            call(workflow + "/tasks/" + job["id"] + "/sent", sent, tt, 403)
            call(workflow + "/tasks/" + job["id"] + "/sent", sent, st if installment else admin)

        # Lưu phiên bản biểu mẫu theo từng lượt, giữ dữ liệu đã xác nhận.
        def form(number, checks="", token=tt, sequence=1, **fields):
            key = (number, sequence)
            data = records.setdefault(key, {"checks": {}})
            data["checks"].update({name: True for name in checks.split()})
            data.update(fields)
            if number != 1:
                data["evidenceRefs"] = [ref]
            versions[key] = versions.get(key, 0) + 1
            call(
                f"{workflow}/forms/BM-{number:02}",
                dict(sequenceNumber=sequence, version=versions[key], submit=True, payload=data),
                token,
                method="PUT",
            )

        # Xác nhận chuyển bước, kể cả trường hợp API phải từ chối.
        def step(number, token=tt, code=200):
            return call(f"{workflow}/steps/{number}/complete", {}, token, code)

        # Ghi khuyến cáo từng lượt bằng bằng chứng Zalo của đúng công trình.
        def notice(number, sequence=1):
            call(
                workflow + "/notices",
                dict(
                    stepNumber=number,
                    sequenceNumber=sequence,
                    recipientGroup="CUSTOMER",
                    message="Khuyến cáo khe hở",
                    sentAt=timestamp,
                    evidenceRefs=[evidence("ZALO", st)],
                ),
                st,
                201,
            )

        # Ghi nhận từng đợt hàng kèm ảnh.
        def delivery(name, code=201):
            call(
                workflow + "/deliveries",
                dict(deliveryType=name, arrivedAt=timestamp, evidenceRefs=[ref]),
                tt,
                code,
            )

        records = {}
        versions = {}
        glass = kind == "GLASS"
        step(1, st, 409)
        pay("DEPOSIT", 30_000_000)
        call(workflow + "/assignments", dict(technicianId=tech["user"]["id"]), admin)
        form(
            1,
            "" if glass else "saleVisitedBeforePlan technicianVisitedBeforePlan",
            st,
            houseType="NEW" if glass else "RENOVATION",
            elevatorType=kind,
        )
        step(1, st)
        step(2, guest, 403)
        form(
            1,
            pitGuidanceSentAt=timestamp,
            customerAcknowledgedAt=timestamp,
            **(
                dict(technicalDrawingRefs=[evidence("DRAWING"), evidence("DRAWING")])
                if glass
                else dict(
                    renovationSurveyMeasuredAt=timestamp,
                    renovationSurveyNotes="Số đo hiện trạng",
                    renovationSurveyEvidenceRefs=[ref],
                )
            ),
        )
        notice(2)
        step(2)
        row = dict(A=100, B=200, C=300, D=400, H=3000)
        form(
            2,
            (
                "concreteAtLeast72Hours pitDimensionsMeasured diagonalsMeasured "
                "matchesDrawing shaftMeasured customerWarned evidenceShared"
            ),
            concreteCompletedAt=(now - timedelta(hours=71)).isoformat(),
            pitLengthMm=1500,
            pitWidthMm=1500,
            pitDepthMm=1000,
            diagonal1Mm=2121,
            diagonal2Mm=2121,
            measurements=[row],
            siteAddressConfirmed=True,
            verifiedAddress=owner["address"],
            pitIrregular=not glass,
        )
        notice(3)
        issue = call(
            workflow + "/issues",
            dict(
                stepNumber=3,
                summary="Khe hở",
                gapMillimeters=50,
                resolutionOwner="KT",
                dueDate=now.date().isoformat(),
                evidenceRefs=[ref],
            ),
            tt,
            201,
        )
        decision = workflow + "/issues/" + issue["id"] + "/gap-decision"
        assessment = dict(
            responsibility="COMPANY",
            evidenceAssessment="INCOMPLETE",
            reason="Chưa đủ khuyến cáo từ L1 đến OH",
        )
        call(decision, assessment, tt, 403)
        call(decision, assessment | {"reason": ""}, admin, 422)
        assert call(decision, assessment, admin)["missingTurns"]
        review = workflow + "/issues/review"
        call(review, dict(notes="Đã rà soát"), tt, 403)
        assert call(review, dict(notes="Đã rà soát"), admin)["reviewedCount"] == 1
        assert (
            call(workflow, None, admin, method="GET")["lastIssueReview"]["details"]["notes"]
            == "Đã rà soát"
        )
        step(3, tt, 409)
        form(2, concreteCompletedAt=(now - timedelta(days=4)).isoformat())
        if not glass:
            step(3, tt, 409)
            form(2, "pitSquaredIfNeeded", squaredPitLengthMm=1490, squaredPitWidthMm=1490)
        step(3)
        for floor in [3, 5] if glass else [2]:
            form(
                3,
                (
                    "siteOverviewPhoto shaftMeasurements verticalAlignment beamsChecked "
                    "lintelsChecked roughDoorsChecked customerWarned issuesRecorded "
                    "evidenceShared"
                ),
                sequence=floor,
                floor=floor,
                measurementsByFloor=[dict(row, floor=i) for i in range(1, floor + 1)],
            )
            notice(4, floor)
        step(4)
        form(
            4,
            (
                "ohAgreed machineRoom3dShared overhead3dShared roofChecked ventChecked "
                "liftingHookChecked threePhaseRouteAgreed shaftMeasured customerWarned "
                "evidenceShared"
            ),
            ohHeightMm=3800,
            threePhaseRouteAgreed=True,
            measurementsByFloor=[dict(row, floor=i) for i in range(1, floors + 1)],
        )
        notice(5)
        step(5)
        result = call(
            decision,
            assessment
            | {
                "evidenceAssessment": "COMPLETE",
                "responsibility": "HOMEOWNER",
                "reason": "Đủ khuyến cáo qua các lượt khảo sát",
            },
            admin,
        )
        assert not result["missingTurns"]
        events = call(workflow, None, admin, method="GET")["events"]
        decisions = [
            event["details"] for event in events if "gapResponsibility" in event["details"]
        ]
        assert len(decisions) == 2
        assert all(n["evidenceRefs"] for n in decisions[0]["notices"])
        form(
            5,
            "pitCleanPhoto shaftClear roofAccess",
            measurementsSummary="Kích thước đã đo",
            measurementsByFloor=[
                dict(row, level=level) for level in ["TUM", *map(str, range(floors, 0, -1)), "PIT"]
            ],
            minimumMeasurements=row,
        )
        step(6, tt, 409)
        call(workflow + "/forms/BM-05/decision", dict(decision="APPROVE"), admin)
        task(6, "PRODUCTION")
        pay("PRODUCTION", 9_999_999)
        step(6, tt, 409)
        pay("PRODUCTION", 1)
        task(6)
        step(6)
        before = (
            "threePhaseReady storageAreaReady pitReady liftingStructureReady "
            "roughWorkReady machineRoomDoorReady houseDoorReady"
        )
        if glass:
            form(
                6,
                "pitClean waterproofingDone stairsStoneNotStarted siteReady risksWarned",
                beforeArrivalPassed=True,
            )
        else:
            form(7, before, beforeArrivalPassed=True, threePhaseReady=True)
        task(9, "DELIVERY")
        assert step(7)["currentStep"] == (8 if glass else 9)
        if glass:
            delivery("FRAME")
            form(
                6,
                "frameInstalledWrapped gapChecked frontStoneWarned remainingRisksWarned",
                frameWrapped=True,
            )
            step(8)
            delivery("ELEVATOR", 409)
            form(7, before, beforeArrivalPassed=True, threePhaseReady=True)
        delivery("ELEVATOR")
        pay("DELIVERY", 50_000_000)
        step(9, tt, 409)
        form(7, "mechanicalInstalledToUdPoint", mechanicalInstalledToUdPoint=True)
        step(9)
        form(9, "manualRunPassed", manualRunPassed=True)
        step(10)
        form(7, "landingStainlessChecked reportPhotosComplete", mechanicalComplete=True)
        step(11)
        if glass:
            delivery("GLASS", 409)
            form(6, "stairsStoneDone ceilingStyleDone sideWallPlastered sideWallPainted")
            form(7, "glassFrameWrapped glassPreparationFinished frontStoneFinished")
            delivery("GLASS")
            form(
                8,
                (
                    "mechanicalComplete frameAndFrontStoneReady stainlessUndamaged "
                    "cornerTrimCorrect coverTrimJoined coverTrimUndamaged "
                    "glassProjectionChecked floorSealDone frontAndDoorSealDone "
                    "wallGapTrimDone ceilingTrimDone cabinGlassClean saleAppearanceReviewed"
                ),
                glassInstallationPassed=True,
            )
        else:
            form(
                7,
                "masonryFinished callButtonHoleDrilled",
                masonrySurfaceType="TILE",
                masonryFinishingPassed=True,
            )
            step(12, tt, 409)
            form(7, masonrySurfaceType="STONE")
        step(12)
        form(
            9, "automaticRunPassed doorsRunNormally safetyDevicesConnected", automaticRunStable=True
        )
        step(13)
        call(
            workflow + "/forms/BM-09",
            dict(version=3, submit=True, payload=records[9, 1] | {"manualRunPassed": False}),
            st,
            403,
            method="PUT",
        )
        form(
            9,
            "inspectionScheduled inspectionPassed paymentRequested paymentComplete",
            inspectionPassed=True,
        )
        form(
            9,
            "customerHandoverComplete",
            st,
            customerHandoverComplete=True,
            handoverNotes="Đã bàn giao",
            handoverEvidenceRefs=[evidence(token=st)],
        )
        task(14, "HANDOVER")
        step(14, st, 409)
        pay("HANDOVER", 10_000_000)
        step(14, st)
        step(15, admin, 409)
        call(
            workflow + "/maintenance-acceptance",
            dict(acceptedAt=timestamp, notes="Đã tiếp nhận hồ sơ"),
            tt,
        )
        step(15, admin)
        items = ["Kiểm tra cửa", "Kiểm tra an toàn"]
        template = call(
            "workflow/maintenance-templates", dict(elevatorType=kind, items=items), tt, 201
        )
        call(
            "workflow/maintenance-templates/" + template["id"] + "/decision",
            dict(decision="APPROVE"),
            admin,
        )
        plan = call(f"admin/sites/{site}/maintenance", dict(technicianId=tech["user"]["id"]), admin)
        service_id = plan["serviceScheduleId"]
        admin_schedules = client.get(
            "/api/v1/admin/maintenance-schedules",
            headers={"Authorization": "Bearer " + admin},
        )
        assert admin_schedules.status_code == 200, admin_schedules.text
        admin_detail = client.get(
            f"/api/v1/admin/maintenance-schedules/{service_id}",
            headers={"Authorization": "Bearer " + admin},
        )
        assert admin_detail.status_code == 200, admin_detail.text
        tech = login("TECHNICIAN")
        assert tech["user"]["role"] == "TECHNICIAN"
        assert decode_access_token(tech["accessToken"], settings=settings)["role"] == "TECHNICIAN"
        engineer_project = client.get(
            f"/api/v1/engineer/projects/{project}",
            headers={"Authorization": "Bearer " + tech["accessToken"]},
        )
        assert engineer_project.status_code == 200, engineer_project.text
        schedules = client.get(
            "/api/v1/engineer/service-schedules",
            headers={"Authorization": "Bearer " + tech["accessToken"]},
        )
        assert schedules.status_code == 200, schedules.text
        detail = client.get(
            f"/api/v1/engineer/service-schedules/{service_id}",
            headers={"Authorization": "Bearer " + tech["accessToken"]},
        )
        assert detail.status_code == 200, detail.text
        assert detail.json()["data"]["serviceKind"] == "MAINTENANCE"
        scheduled_date = date.fromisoformat(detail.json()["data"]["serviceDate"])
        assert scheduled_date == maintenance_service._add_calendar_months(
            now.astimezone(ZoneInfo(settings.constants.business_timezone)).date(), 2
        )
        with Session(create_engine(settings.database_url.get_secret_value())) as db:
            reminder_count = db.execute(
                text("""SELECT count(*) FROM metalift.service_reminder_outbox
                WHERE schedule_id=:schedule"""),
                {"schedule": service_id},
            ).scalar_one()
            assert reminder_count == 4
        timezone = ZoneInfo(settings.constants.business_timezone)
        with Session(create_engine(settings.database_url.get_secret_value())) as db:
            for days_before in (3, 2, 1, 0):
                reminder_day = scheduled_date - timedelta(days=days_before)
                publish(db, datetime.combine(reminder_day, time(10), tzinfo=timezone))
            notification_count = db.execute(
                text("""SELECT count(*) FROM metalift.engineer_notifications
                WHERE reference_id=:schedule AND kind='SERVICE_REMINDER'"""),
                {"schedule": service_id},
            ).scalar_one()
            assert notification_count == 4
        original_due = maintenance_service.due
        monkeypatch.setattr(
            maintenance_service,
            "due",
            lambda db, identifier, technician: original_due(
                db, identifier, technician, today=scheduled_date
            ),
        )
        checked = client.post(
            f"/api/v1/engineer/service-schedules/{service_id}/checkin",
            headers={"Authorization": "Bearer " + tech["accessToken"]},
            data={"latitude": "21.0285", "longitude": "105.8542", "accuracy": "5"},
        )
        assert checked.status_code == 200, checked.text
        assert checked.json()["data"]["status"] == "APPROVED"

        # Dịch ngày nghiệp vụ trong tiến trình QA để kiểm tra kỳ bảo trì đầu tiên.
        class ServiceClock(datetime):
            # Cố định thời điểm sau giờ thực hiện trên ngày hẹn.
            @classmethod
            def now(cls, tz=None):
                return datetime.combine(scheduled_date, time(12), tzinfo=timezone).astimezone(tz)

        monkeypatch.setattr(maintenance_complete, "datetime", ServiceClock)
        complete = call(
            f"engineer/service-schedules/{service_id}/complete",
            dict(
                notes="Đã kiểm tra an toàn và chạy thử.",
                templateId=template["id"],
                performedAt=ServiceClock.now(UTC).isoformat(),
                homeownerName=owner["fullName"],
                homeownerSignatureRef=evidence("SIGNATURE"),
                technicianSignatureRef=evidence("SIGNATURE"),
                photos={
                    key: evidence() for key in ["machineRoom", "carTop", "pit", "doors", "cabin"]
                },
                checklist=[dict(item=item, completed=True) for item in items],
            ),
            tech["accessToken"],
        )
        assert complete["nextScheduleId"] != service_id
        assert (
            complete["nextScheduledAt"]
            == maintenance_service._add_calendar_months(scheduled_date, 2).isoformat()
        )
        history = client.get(
            f"/api/v1/guest/projects/{project}/maintenance",
            headers={"Authorization": "Bearer " + guest},
        )
        assert history.status_code == 200
        assert len(history.json()["data"]) == 2
        state = call(workflow, None, tt, method="GET")
        assert [s["status"] for s in state["steps"]] == [
            "SKIPPED" if not glass and i == 8 else "COMPLETED" for i in range(1, 17)
        ]
        assert call(workflow, None, guest, method="GET")["tasks"] == []

        # Kiểm tra refresh-token xoay vòng và phát hiện replay trên DB QA thật.
        auth_user = login("CUSTOMER")
        refreshed = call("auth/refresh", {"refreshToken": auth_user["refreshToken"]})
        assert refreshed["accessToken"]
        assert refreshed["refreshToken"] != auth_user["refreshToken"]
        call("auth/refresh", {"refreshToken": auth_user["refreshToken"]}, code=401)

        # Tài khoản bị vô hiệu hóa không thể đăng nhập hoặc làm mới phiên.
        with create_engine(url).begin() as db:
            db.execute(
                text("UPDATE metalift.user_accounts SET is_active=false WHERE username=:username"),
                {"username": "QA-S003-" + prefix + "-CUSTOMER-OTHER"},
            )
        try:
            call(
                "auth/login",
                dict(identifier="QA-S003-" + prefix + "-CUSTOMER-OTHER", password=password),
                code=401,
            )
            call(
                "auth/refresh",
                {"refreshToken": other_customer["refreshToken"]},
                code=401,
            )
        finally:
            with create_engine(url).begin() as db:
                db.execute(
                    text(
                        "UPDATE metalift.user_accounts SET is_active=true WHERE username=:username"
                    ),
                    {"username": "QA-S003-" + prefix + "-CUSTOMER-OTHER"},
                )
