"""Kiểm thử luồng Guest gửi VisitFeedback."""

from unittest.mock import Mock
from uuid import UUID

import pytest
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from pydantic import ValidationError

from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.guest.api_gu12_submit_visit_feedback import view
from app.modules.guest.api_gu12_submit_visit_feedback.models import SubmitVisitFeedbackRequest


# Chặn rating ngoài miền và chuẩn hóa comment trước khi gọi database.
def test_feedback_request_validates_rating_and_trims_comment() -> None:
    payload = SubmitVisitFeedbackRequest.model_validate({"rating": 5, "comment": "  Tốt  "})

    assert payload.comment == "Tốt"
    try:
        SubmitVisitFeedbackRequest.model_validate({"rating": 6})
    except ValidationError:
        pass
    else:
        raise AssertionError("rating ngoài khoảng 1-5 phải bị từ chối")


# Ghi feedback cho SiteVisit được công nhận và lưu command cùng audit trong transaction.
def test_customer_feedback_is_saved_for_linked_completed_visit(
    app: FastAPI,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    visit_id = UUID("550e8400-e29b-41d4-a716-446655440010")
    project_id = UUID("550e8400-e29b-41d4-a716-446655440011")
    customer_id = UUID("550e8400-e29b-41d4-a716-446655440012")
    feedback_id = UUID("550e8400-e29b-41d4-a716-446655440013")
    database = Mock()
    query_rows = iter(
        [
            {
                "siteVisitId": visit_id,
                "projectId": project_id,
                "technicianId": UUID("550e8400-e29b-41d4-a716-446655440014"),
                "customerDisplayName": "Khách hàng A",
            },
            {
                "feedbackId": feedback_id,
                "siteVisitId": visit_id,
                "rating": 5,
                "comment": "Tốt",
                "submittedAt": "2026-12-24T12:00:00Z",
            },
        ]
    )
    monkeypatch.setattr(view, "_validate_idempotency_key", lambda *_args: None)
    monkeypatch.setattr(view, "_command_start", lambda *_args: None)
    command_complete = Mock()
    audit_write = Mock()
    monkeypatch.setattr(view, "_command_complete", command_complete)
    monkeypatch.setattr(view, "query_one", lambda *_args: next(query_rows))
    monkeypatch.setattr(view, "execute_query", audit_write)
    request = Request({"type": "http", "app": app, "headers": []})

    response = view.submit_visit_feedback(
        project_id,
        visit_id,
        SubmitVisitFeedbackRequest.model_validate({"rating": 5, "comment": "Tốt"}),
        request,
        AuthenticatedPrincipal(user_id=customer_id, role="CUSTOMER"),
        database,
        "guest-feedback-001",
    )

    assert isinstance(response, dict)
    assert response["success"] is True
    assert response["data"]["feedbackId"] == str(feedback_id)
    command_complete.assert_called_once()
    audit_write.assert_called_once()
    database.commit.assert_called_once()


# Không để cùng Customer gửi feedback thứ hai bằng idempotency key mới.
def test_customer_cannot_submit_duplicate_feedback(
    app: FastAPI,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    visit_id = UUID("550e8400-e29b-41d4-a716-446655440020")
    project_id = UUID("550e8400-e29b-41d4-a716-446655440021")
    customer_id = UUID("550e8400-e29b-41d4-a716-446655440022")
    database = Mock()
    query_rows = iter(
        [
            {
                "siteVisitId": visit_id,
                "projectId": project_id,
                "technicianId": UUID("550e8400-e29b-41d4-a716-446655440023"),
                "customerDisplayName": "Khách hàng B",
            },
            None,
        ]
    )
    monkeypatch.setattr(view, "_validate_idempotency_key", lambda *_args: None)
    monkeypatch.setattr(view, "_command_start", lambda *_args: None)
    monkeypatch.setattr(view, "query_one", lambda *_args: next(query_rows))
    request = Request({"type": "http", "app": app, "headers": []})

    response = view.submit_visit_feedback(
        project_id,
        visit_id,
        SubmitVisitFeedbackRequest.model_validate({"rating": 4}),
        request,
        AuthenticatedPrincipal(user_id=customer_id, role="CUSTOMER"),
        database,
        "guest-feedback-002",
    )

    assert isinstance(response, JSONResponse)
    assert response.status_code == 409
    database.rollback.assert_called_once()
    database.commit.assert_not_called()
