"""Kiểm thử unit và tích hợp DB cho các rào cản phát hành đã khắc phục."""

import os
from io import BytesIO
from uuid import uuid4

import pytest
from docx import Document
from fastapi.testclient import TestClient
from pydantic import ValidationError
from sqlalchemy import text

from app.core.config import Settings
from app.core.database import build_engine, build_session_factory
from app.main import create_app
from app.modules.admin.api_ad57_decide_customer_registration.models import (
    CustomerRegistrationDecisionRequest,
)
from app.modules.commercial.models import CommercialProfileInput
from app.modules.guest.api_gu01_register_customer.models import CustomerRegistrationRequest
from app.modules.qt_kt_workflow.api_wf32_seed_maintenance_templates.view import (
    default_bm11_items,
)
from app.service.commercial_documents import build_docx


# Đảm bảo APP_ENV=production từ chối MEDIA_PUBLIC_BASE_URL trỏ loopback nội bộ.
def test_production_settings_rejects_loopback_media_url() -> None:
    with pytest.raises(ValidationError):
        Settings(
            app_env="production",
            database_url="postgresql+psycopg://u:p@127.0.0.1:5432/db",
            jwt_secret_key="a" * 40,
            refresh_token_pepper="b" * 40,
            media_public_base_url="http://127.0.0.1:8000",
        )


# Đảm bảo APP_ENV=production chấp nhận URL HTTPS công khai và đọc mật khẩu khách từ env.
def test_production_settings_accepts_https_media_url_and_custom_initial_password() -> None:
    settings = Settings(
        app_env="production",
        database_url="postgresql+psycopg://u:p@127.0.0.1:5432/db",
        jwt_secret_key="a" * 40,
        refresh_token_pepper="b" * 40,
        media_public_base_url="https://metalift.s2w.click",
        customer_initial_password="CustomTempPass123",
    )
    assert settings.media_public_base_url == "https://metalift.s2w.click"
    assert settings.customer_initial_password == "CustomTempPass123"


# Kiểm tra chuẩn hóa dữ liệu tự đăng ký khách hàng (SĐT Việt Nam, username, mật khẩu).
def test_customer_registration_request_normalizes_and_validates() -> None:
    req = CustomerRegistrationRequest(
        fullName="Nguyễn Văn Khách",
        birthYear=1990,
        phone="0912 345 678",
        username="Khach.Test01",
        password="Password@12345",
    )
    assert req.phone == "+84912345678"
    assert req.username == "khach.test01"

    with pytest.raises(ValidationError):
        CustomerRegistrationRequest(
            fullName="Nguyễn Văn Khách",
            birthYear=1990,
            phone="0912345678",
            username="khach_ngan",
            password="short",
        )


# Kiểm tra quy tắc bắt buộc Sale khi duyệt và lý do khi từ chối đăng ký.
def test_customer_registration_decision_validation() -> None:
    with pytest.raises(ValidationError):
        CustomerRegistrationDecisionRequest(decision="APPROVE")
    with pytest.raises(ValidationError):
        CustomerRegistrationDecisionRequest(decision="REJECT", reason="Sai")
    approved = CustomerRegistrationDecisionRequest(decision="APPROVE", saleId=uuid4())
    assert approved.decision == "APPROVE"
    rejected = CustomerRegistrationDecisionRequest(decision="REJECT", reason="Số không liên lạc")
    assert rejected.decision == "REJECT"


# Đảm bảo mẫu BM-11 chuẩn có đúng 10 mục GLASS và 9 mục MASONRY theo Bảng 6B.
def test_default_bm11_items_match_forms_table_6b() -> None:
    glass = default_bm11_items("GLASS")
    masonry = default_bm11_items("MASONRY")
    assert len(glass) == 10
    assert len(masonry) == 9
    assert glass[:9] == masonry
    assert "kính" in glass[9].lower()


# Đảm bảo DOCX thương mại bỏ thông tin tài khoản ngân hàng và hiển thị thông tin liên hệ.
def test_commercial_docx_omits_bank_details_and_includes_contact_info() -> None:
    profile = CommercialProfileInput(
        companyName="CÔNG TY TNHH THANG MÁY VÀ NỘI THẤT META",
        companyAddress="Số 126, Hà Lâm 2, Xã Thư Lâm, Hà Nội",
        taxCode="0110997958",
        representative="Ông Đinh Hữu Tuấn — Giám đốc",
        contactInfo="Hotline: 0971.423.865 | Email: Thangmaymetalift@gmail.com",
    )
    snapshot = profile.model_dump() | {
        "documentNumber": "DNTT-TEST",
        "contractNumber": "HD-TEST",
        "customerName": "Khách Test",
        "installment": "DEPOSIT",
        "amount": 30_000_000,
        "bankName": "Ngân hàng không được phép hiển thị",
        "bankAccountNumber": "9999999999",
    }
    raw = build_docx("PAYMENT_REQUEST", snapshot)
    parsed = Document(BytesIO(raw))
    full_text = "\n".join(paragraph.text for paragraph in parsed.paragraphs)
    assert "Thông tin chuyển khoản" not in full_text
    assert "Số tài khoản" not in full_text
    assert "9999999999" not in full_text
    assert "Hotline: 0971.423.865" in full_text
    assert "không thực hiện giao dịch thanh toán trực tuyến" in full_text


# Kiểm tra tuyến Admin duyệt đăng ký được bảo vệ khi thiếu token.
def test_customer_registration_admin_routes_require_auth(client: TestClient) -> None:
    assert client.get("/api/v1/admin/customer-registrations").status_code == 401
    assert (
        client.post(
            f"/api/v1/admin/customer-registrations/{uuid4()}/decision",
            json={"decision": "REJECT", "reason": "Không hợp lệ"},
            headers={"Idempotency-Key": "test-key-123"},
        ).status_code
        == 401
    )


# Kiểm thử trọn luồng DB thật: tự đăng ký -> Admin duyệt -> phân Sale -> khách đăng nhập -> BM-11.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
def test_customer_self_registration_and_bm11_seed_db() -> None:
    owner_url = os.environ["METALIFT_QA_DB"]
    settings = Settings(
        database_url=os.getenv("METALIFT_QA_APP", owner_url),
        jwt_secret_key="x" * 40,
        refresh_token_pepper="y" * 40,
    )
    owner_engine = build_engine(
        Settings(
            database_url=owner_url,
            jwt_secret_key="x" * 40,
            refresh_token_pepper="y" * 40,
        )
    )
    owner_factory = build_session_factory(owner_engine)
    suffix = uuid4().hex[:8]
    admin_user = f"adm_reg_{suffix}"
    sale_user = f"sale_reg_{suffix}"
    guest_user = f"guest_reg_{suffix}"
    guest_phone = "+849" + str(int(uuid4().hex[:8], 16) % 100_000_000).zfill(8)
    password = "QaPassword@1234"
    from app.core.security.password import hash_password

    with owner_factory.begin() as db:
        admin_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active, admin_scope)
                   VALUES (:u, 'Admin QA', 'ADMIN', :p, TRUE, 'GLOBAL') RETURNING id"""
            ),
            {"u": admin_user, "p": hash_password(password)},
        ).scalar_one()
        sale_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'Sale QA', 'SALE', :p, TRUE) RETURNING id"""
            ),
            {"u": sale_user, "p": hash_password(password)},
        ).scalar_one()

    try:
        app = create_app(settings)
        with TestClient(app) as api:
            reg = api.post(
                "/api/v1/guest/registrations",
                json={
                    "fullName": "Chủ nhà QA",
                    "birthYear": 1988,
                    "phone": guest_phone,
                    "username": guest_user,
                    "password": password,
                },
            )
            assert reg.status_code == 201, reg.text
            reg_id = reg.json()["data"]["registrationId"]

            # Gửi trùng số điện thoại phải bị chặn 409.
            dup = api.post(
                "/api/v1/guest/registrations",
                json={
                    "fullName": "Chủ nhà QA Trùng",
                    "birthYear": 1989,
                    "phone": guest_phone,
                    "username": f"other_{suffix}",
                    "password": password,
                },
            )
            assert dup.status_code == 409, dup.text

            admin_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": admin_user, "password": password},
            ).json()["data"]["accessToken"]
            admin_headers = {"Authorization": f"Bearer {admin_token}"}

            pending = api.get(
                "/api/v1/admin/customer-registrations?status=PENDING",
                headers=admin_headers,
            )
            assert pending.status_code == 200, pending.text
            assert any(item["registrationId"] == reg_id for item in pending.json()["data"])

            decided = api.post(
                f"/api/v1/admin/customer-registrations/{reg_id}/decision",
                json={"decision": "APPROVE", "saleId": str(sale_id)},
                headers=admin_headers | {"Idempotency-Key": f"approve-{suffix}"},
            )
            assert decided.status_code == 200, decided.text
            lead_id = decided.json()["data"]["createdLeadId"]

            # Khách đăng nhập được ngay bằng mật khẩu tự đặt.
            guest_login = api.post(
                "/api/v1/auth/login",
                json={"identifier": guest_user, "password": password},
            )
            assert guest_login.status_code == 200, guest_login.text
            assert guest_login.json()["data"]["user"]["role"] == "CUSTOMER"

            # Sale nhìn thấy Lead mới được phân công.
            sale_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": sale_user, "password": password},
            ).json()["data"]["accessToken"]
            sale_lead = api.get(
                f"/api/v1/sale/leads/{lead_id}",
                headers={"Authorization": f"Bearer {sale_token}"},
            )
            assert sale_lead.status_code == 200, sale_lead.text

            # Nạp mẫu BM-11 chuẩn bằng quyền Admin GLOBAL.
            seeded = api.post(
                "/api/v1/workflow/maintenance-templates/seed-defaults",
                headers=admin_headers,
            )
            assert seeded.status_code == 200, seeded.text
            by_type = {row["elevatorType"]: row for row in seeded.json()["data"]}
            assert len(by_type["GLASS"]["items"]) == 10
            assert len(by_type["MASONRY"]["items"]) == 9
            assert by_type["GLASS"]["status"] == "ACTIVE"
            assert by_type["MASONRY"]["status"] == "ACTIVE"
    finally:
        with owner_factory.begin() as db:
            db.execute(
                text(
                    "DELETE FROM metalift.service_maintenance_templates "
                    "WHERE created_by = :admin_id"
                ),
                {"admin_id": admin_id},
            )
            db.execute(
                text("DELETE FROM metalift.customer_registration_requests WHERE username = :u"),
                {"u": guest_user},
            )
            db.execute(
                text("DELETE FROM metalift.leads WHERE phone = :p"),
                {"p": guest_phone},
            )
            db.execute(
                text("DELETE FROM metalift.user_accounts WHERE id = ANY(:ids) OR username = :g"),
                {"ids": [admin_id, sale_id], "g": guest_user},
            )
        owner_engine.dispose()
