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
from app.modules.maintenance.worker import publish


# Kiểm tra hồ sơ xuyên suốt bốn vai trò bằng dữ liệu độc lập từng lượt.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
def test_signed_project(tmp_path, monkeypatch):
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
        for role in ("ADMIN", "SALE", "TECHNICIAN"):
            db.execute(
                text("""INSERT INTO metalift.user_accounts
                (role,username,display_name,password_hash,is_active,admin_scope)
                VALUES (:role,:name,:role,:password,true,:scope)"""),
                dict(
                    role=role,
                    name="qa" + prefix + role,
                    password=hash_password(password),
                    scope="GLOBAL" if role == "ADMIN" else None,
                ),
            )
    client_ip = "198.51.100." + str(uuid4().int % 254 + 1)
    app = create_app(settings)
    with TestClient(app, client=(client_ip, 54321)) as client:
        # Gửi lệnh kèm khóa và kiểm tra mã HTTP trước khi đọc dữ liệu.
        def call(path, body, token="", code=200, **kwargs):
            headers = {"Idempotency-Key": str(uuid4())}
            if token:
                headers["Authorization"] = "Bearer " + token
            r = client.post("/api/v1/" + path, headers=headers, json=body, **kwargs)
            assert r.status_code == code, (path, r.status_code, r.json())
            return r.json()["data"]

        # Đăng nhập bằng tài khoản thử nghiệm riêng.
        def login(role):
            return call("auth/login", dict(identifier="qa" + prefix + role, password=password))

        admin = login("ADMIN")["accessToken"]
        sale = login("SALE")
        tech = login("TECHNICIAN")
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
            dict(fullName=owner["fullName"], address=owner["address"], floorCount=3),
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

        # Kiểm thử bảo trì với ngày nghiệp vụ riêng mà không đổi đồng hồ thiết bị.
        with create_engine(url).begin() as db:
            site = db.execute(
                text("""UPDATE metalift.sites SET latitude=21.0285,longitude=105.8542
                WHERE project_id=:project RETURNING id"""),
                {"project": project},
            ).scalar_one()
            db.execute(
                text("""UPDATE metalift.projects SET stage='COMPLETED',completed_at=now()
                WHERE id=:project"""),
                {"project": project},
            )
        plan = call(
            f"admin/sites/{site}/maintenance",
            dict(technicianId=tech["user"]["id"], intervalDays=45),
            admin,
        )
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
        assert (scheduled_date - date.today()).days in range(44, 47)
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
        complete = call(
            f"engineer/service-schedules/{service_id}/complete",
            dict(
                notes="Đã kiểm tra an toàn và chạy thử.",
                checklist=["door", "drive", "safety", "test"],
            ),
            tech["accessToken"],
        )
        assert complete["nextScheduleId"] != service_id
        history = client.get(
            f"/api/v1/guest/projects/{project}/maintenance",
            headers={"Authorization": "Bearer " + guest},
        )
        assert history.status_code == 200
        assert len(history.json()["data"]) == 2
