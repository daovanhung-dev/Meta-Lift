from unittest.mock import Mock
from uuid import uuid4

from fastapi import Request

from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad54_bulk_create_leads import view as bulk_view
from app.modules.admin.api_ad54_bulk_create_leads.models import BulkLeadImportRequest
from app.modules.admin.api_ad55_assign_leads import view as assign_view
from app.modules.admin.api_ad55_assign_leads.models import AssignLeadsRequest


# Tạo Lead hợp lệ, bỏ qua số trùng và báo lỗi validation theo từng dòng.
def test_bulk_lead_import_returns_partial_row_results(app, settings, monkeypatch) -> None:
    created_id = uuid4()
    monkeypatch.setattr(bulk_view.shared, "_validate_idempotency_key", lambda *_args: None)
    monkeypatch.setattr(bulk_view.shared, "_command_start", lambda *_args: None)
    monkeypatch.setattr(bulk_view.shared, "_command_complete", lambda *_args: None)
    monkeypatch.setattr(
        bulk_view.query,
        "find_lead_by_phone",
        lambda _db, phone: {"id": uuid4()} if phone == "+84901111111" else None,
    )
    monkeypatch.setattr(
        bulk_view.query,
        "insert_unassigned_lead",
        lambda *_args: {"leadId": created_id, "phone": "+84902222222", "fullName": "Khách mới"},
    )
    monkeypatch.setattr(bulk_view.query, "insert_audit", lambda *_args, **_kwargs: None)
    payload = BulkLeadImportRequest(
        rows=[
            {
                "phone": "0902222222",
                "fullName": "Khách mới",
                "age": 30,
                "address": "Địa chỉ mới",
                "objective": "Lắp thang máy",
                "initialPotential": "UNKNOWN",
            },
            {
                "phone": "+84901111111",
                "fullName": "Khách trùng",
                "age": 30,
                "address": "Địa chỉ",
                "objective": "Nhu cầu",
                "initialPotential": "UNKNOWN",
            },
            {"phone": "bad", "fullName": "Thiếu trường"},
        ]
    )
    request = Request({"type": "http", "app": app, "headers": []})
    db = Mock()

    response = bulk_view.bulk_create_leads(
        payload,
        request,
        AuthenticatedPrincipal(user_id=uuid4(), role="ADMIN", admin_scope="GLOBAL"),
        db,
        "bulk-import-1",
    )

    assert response["success"] is True
    assert response["data"]["createdCount"] == 1
    assert response["data"]["duplicateCount"] == 1
    assert response["data"]["invalidCount"] == 1
    assert [row["status"] for row in response["data"]["results"]] == [
        "CREATED",
        "DUPLICATE",
        "INVALID",
    ]
    db.commit.assert_called_once()


# Phân công nhiều Lead chưa giao cùng một Sale và ghi nhận audit.
def test_bulk_assignment_updates_selected_unassigned_leads(app, monkeypatch) -> None:
    lead_ids = [uuid4(), uuid4()]
    sale_id = uuid4()
    monkeypatch.setattr(assign_view.shared, "_validate_idempotency_key", lambda *_args: None)
    monkeypatch.setattr(assign_view.shared, "_command_start", lambda *_args: None)
    monkeypatch.setattr(assign_view.shared, "_command_complete", lambda *_args: None)
    monkeypatch.setattr(
        assign_view.query,
        "find_sale",
        lambda *_args: {"display_name": "Sale A", "is_active": True},
    )
    monkeypatch.setattr(
        assign_view.query,
        "find_unassigned_leads",
        lambda *_args: [{"id": lead_id} for lead_id in lead_ids],
    )
    monkeypatch.setattr(
        assign_view.query,
        "assign_leads",
        lambda *_args, **_kwargs: [{"leadId": lead_id, "saleId": sale_id} for lead_id in lead_ids],
    )
    monkeypatch.setattr(
        assign_view.query, "insert_assignment_audit", lambda *_args, **_kwargs: None
    )
    payload = AssignLeadsRequest(leadIds=lead_ids, saleId=sale_id)
    request = Request({"type": "http", "app": app, "headers": []})
    db = Mock()

    response = assign_view.assign_leads(
        payload,
        request,
        AuthenticatedPrincipal(user_id=uuid4(), role="ADMIN", admin_scope="GLOBAL"),
        db,
        "assign-batch-1",
    )

    assert response["success"] is True
    assert response["data"]["assignedCount"] == 2
    assert response["data"]["saleName"] == "Sale A"
    db.commit.assert_called_once()


# SALES_MANAGER chỉ được giao Lead cho Sale nằm trong managed_sale_ids.
def test_sales_manager_cannot_assign_to_unmanaged_sale(app, settings, monkeypatch) -> None:
    sale_id = uuid4()
    monkeypatch.setattr(assign_view.shared, "_validate_idempotency_key", lambda *_args: None)
    monkeypatch.setattr(
        assign_view.query,
        "find_sale",
        lambda *_args: {"display_name": "Sale B", "is_active": True},
    )
    request = Request({"type": "http", "app": app, "headers": []})
    db = Mock()

    response = assign_view.assign_leads(
        AssignLeadsRequest(leadIds=[uuid4()], saleId=sale_id),
        request,
        AuthenticatedPrincipal(
            user_id=uuid4(), role="ADMIN", admin_scope="SALES_MANAGER", managed_sale_ids=()
        ),
        db,
        "assign-outside-scope",
    )

    assert response.status_code == 404
    db.commit.assert_not_called()
