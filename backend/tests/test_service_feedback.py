"""Kiểm thử validation và phân quyền cho đánh giá bảo trì của khách hàng."""

import os
from datetime import date
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError
from sqlalchemy import create_engine, text

from app.core.config import Settings
from app.core.security.password import hash_password
from app.main import create_app
from app.modules.maintenance.service import ServiceFeedbackRequest


# Kiểm tra chuẩn hóa comment và giới hạn rating 1 đến 5.
def test_service_feedback_request_validation() -> None:
    valid = ServiceFeedbackRequest(rating=5, comment="  Kỹ thuật làm việc chu đáo.  ")
    assert valid.rating == 5
    assert valid.comment == "Kỹ thuật làm việc chu đáo."

    empty_comment = ServiceFeedbackRequest(rating=4, comment="   ")
    assert empty_comment.comment is None

    for bad_rating in (0, 6, -1):
        with pytest.raises(ValidationError):
            ServiceFeedbackRequest(rating=bad_rating, comment="Không hợp lệ")

    with pytest.raises(ValidationError):
        ServiceFeedbackRequest(rating=3, comment="a" * 2001)


# Kiểm tra luồng gửi, chặn sớm, chặn trùng, cách ly khách và đọc lại từ Admin/KTV.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
def test_service_feedback_end_to_end_db(tmp_path) -> None:
    url = os.environ["METALIFT_QA_DB"]
    settings = Settings(
        _env_file=None,
        database_url=os.getenv("METALIFT_QA_APP", url),
        media_storage_root=str(tmp_path),
    )
    prefix = uuid4().hex[:10]
    password = uuid4().hex
    pw_hash = hash_password(password)
    with create_engine(url).begin() as db:
        admin_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active, admin_scope)
                   VALUES (:u, 'Admin QA', 'ADMIN', :p, TRUE, 'GLOBAL') RETURNING id"""
            ),
            {"u": f"sf_admin_{prefix}", "p": pw_hash},
        ).scalar_one()
        sale_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'Sale QA', 'SALE', :p, TRUE) RETURNING id"""
            ),
            {"u": f"sf_sale_{prefix}", "p": pw_hash},
        ).scalar_one()
        tech_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'KTV Bảo Trì QA', 'TECHNICIAN', :p, TRUE) RETURNING id"""
            ),
            {"u": f"sf_tech_{prefix}", "p": pw_hash},
        ).scalar_one()
        cust_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'Chủ nhà QA', 'CUSTOMER', :p, TRUE) RETURNING id"""
            ),
            {"u": f"sf_cust_{prefix}", "p": pw_hash},
        ).scalar_one()
        db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'Khách khác QA', 'CUSTOMER', :p, TRUE)"""
            ),
            {"u": f"sf_other_{prefix}", "p": pw_hash},
        )
        phone = "+849" + str(uuid4().int)[:8]
        lead_id = db.execute(
            text(
                """INSERT INTO metalift.leads
                   (full_name, phone, sale_id, age, address, objective, initial_potential)
                   VALUES ('Chủ nhà QA', :phone, :sale, 35, '123 Test', 'Lắp thang kính', 'UNKNOWN')
                   RETURNING id"""
            ),
            {"phone": phone, "sale": sale_id},
        ).scalar_one()
        customer_row_id = db.execute(
            text(
                """INSERT INTO metalift.customers
                   (source_lead_id, customer_account_id, full_name, phone, age, address,
                    service_name)
                   VALUES (:lead, :cust, 'Chủ nhà QA', :phone, 35, '123 Test', 'Lắp thang kính')
                   RETURNING id"""
            ),
            {"lead": lead_id, "cust": cust_id, "phone": phone},
        ).scalar_one()
        project_id = db.execute(
            text(
                """INSERT INTO metalift.projects
                   (customer_id, sale_id, stage, owner_full_name, owner_phone, owner_address)
                   VALUES (:c, :s, 'COMPLETED', 'Chủ nhà QA', :phone, '123 Test')
                   RETURNING id"""
            ),
            {"c": customer_row_id, "s": sale_id, "phone": phone},
        ).scalar_one()
        site_id = db.execute(
            text(
                """INSERT INTO metalift.sites
                   (project_id, address, latitude, longitude, floor_count)
                   VALUES (:p, '123 Test', 21.0, 105.8, 4) RETURNING id"""
            ),
            {"p": project_id},
        ).scalar_one()
        db.execute(
            text(
                """UPDATE metalift.site_workflows
                   SET house_type = 'NEW', elevator_type = 'GLASS', floor_count = 4,
                       current_step = 16, technician_id = :t
                   WHERE site_id = :site"""
            ),
            {"site": site_id, "t": tech_id},
        )
        db.execute(
            text(
                """INSERT INTO metalift.project_customer_links
                   (project_id, customer_id, customer_account_id, linked_by, link_source)
                   VALUES (:p, :c, :cust, :sale, 'QA')"""
            ),
            {"p": project_id, "c": customer_row_id, "cust": cust_id, "sale": sale_id},
        )
        scheduled_id = db.execute(
            text(
                """INSERT INTO metalift.service_schedules
                   (project_id, site_id, customer_id, technician_id, service_kind,
                    scheduled_at, status, created_by)
                   VALUES (:p, :site, :c, :t, 'MAINTENANCE', :d, 'SCHEDULED', :admin)
                   RETURNING id"""
            ),
            {
                "p": project_id,
                "site": site_id,
                "c": customer_row_id,
                "t": tech_id,
                "d": date(2027, 5, 15),
                "admin": admin_id,
            },
        ).scalar_one()
        completed_id = db.execute(
            text(
                """INSERT INTO metalift.service_schedules
                   (project_id, site_id, customer_id, technician_id, service_kind,
                    scheduled_at, status, completed_at, created_by)
                   VALUES (:p, :site, :c, :t, 'MAINTENANCE', :d, 'COMPLETED', now(), :admin)
                   RETURNING id"""
            ),
            {
                "p": project_id,
                "site": site_id,
                "c": customer_row_id,
                "t": tech_id,
                "d": date(2027, 3, 15),
                "admin": admin_id,
            },
        ).scalar_one()
        db.execute(
            text(
                """INSERT INTO metalift.service_records
                   (schedule_id, technician_id, performed_at, completion_status, notes,
                    checklist, evidence_refs)
                   VALUES (:s, :t, now(), 'COMPLETED', 'Hoàn tất bảo trì QA',
                           '[]'::jsonb, '[]'::jsonb)"""
            ),
            {"s": completed_id, "t": tech_id},
        )

    app = create_app(settings)
    with TestClient(app) as client:
        # Đăng nhập lấy header Bearer cho từng tài khoản QA.
        def auth(username: str) -> dict[str, str]:
            resp = client.post(
                "/api/v1/auth/login",
                json={"identifier": username, "password": password},
            )
            assert resp.status_code == 200, resp.text
            token = resp.json()["data"]["accessToken"]
            return {"Authorization": f"Bearer {token}"}

        cust_h = auth(f"sf_cust_{prefix}")
        other_h = auth(f"sf_other_{prefix}")
        tech_h = auth(f"sf_tech_{prefix}")
        admin_h = auth(f"sf_admin_{prefix}")

        # Lịch SCHEDULED chưa được phép đánh giá.
        early = client.post(
            f"/api/v1/guest/projects/{project_id}/maintenance/{scheduled_id}/feedback",
            headers=cust_h,
            json={"rating": 5, "comment": "Thử sớm"},
        )
        assert early.status_code == 409, early.text

        # Khách hàng khác không thuộc dự án bị từ chối.
        forbidden = client.post(
            f"/api/v1/guest/projects/{project_id}/maintenance/{completed_id}/feedback",
            headers=other_h,
            json={"rating": 4, "comment": "Sai quyền"},
        )
        assert forbidden.status_code == 404, forbidden.text

        # Đánh giá hợp lệ trả 201 và lưu bất biến.
        created = client.post(
            f"/api/v1/guest/projects/{project_id}/maintenance/{completed_id}/feedback",
            headers=cust_h,
            json={"rating": 5, "comment": "Bảo trì rất đúng giờ và sạch sẽ."},
        )
        assert created.status_code == 201, created.text
        assert created.json()["data"]["rating"] == 5

        # Gửi trùng bị chặn 409.
        dup = client.post(
            f"/api/v1/guest/projects/{project_id}/maintenance/{completed_id}/feedback",
            headers=cust_h,
            json={"rating": 4, "comment": "Gửi lại"},
        )
        assert dup.status_code == 409, dup.text

        # Danh sách và chi tiết của Khách hàng đều trả myFeedback.
        hist = client.get(f"/api/v1/guest/projects/{project_id}/maintenance", headers=cust_h)
        assert hist.status_code == 200, hist.text
        items = {item["serviceScheduleId"]: item for item in hist.json()["data"]}
        assert items[str(completed_id)]["myFeedback"]["rating"] == 5
        assert items[str(scheduled_id)]["myFeedback"] is None

        detail = client.get(
            f"/api/v1/guest/projects/{project_id}/maintenance/{completed_id}", headers=cust_h
        )
        assert detail.status_code == 200, detail.text
        assert detail.json()["data"]["myFeedback"]["comment"] == "Bảo trì rất đúng giờ và sạch sẽ."

        # Admin AD51 và KTV EN24 đều nhìn thấy đánh giá của khách hàng.
        admin_hist = client.get(
            f"/api/v1/admin/projects/{project_id}/maintenance-history", headers=admin_h
        )
        assert admin_hist.status_code == 200, admin_hist.text
        admin_rows = admin_hist.json()["data"]
        assert any(
            r["scheduleId"] == str(completed_id) and r["feedback"]["rating"] == 5
            for r in admin_rows
        )

        tech_detail = client.get(
            f"/api/v1/engineer/service-schedules/{completed_id}", headers=tech_h
        )
        assert tech_detail.status_code == 200, tech_detail.text
        assert tech_detail.json()["data"]["customerFeedback"]["rating"] == 5
