"""Shared response envelope tests."""

import json

from app.core.config import Settings
from app.core.responses import ErrorDetail, error_response, success_response


# Xác nhận response thành công luôn có đủ trường của hợp đồng chung.
def test_success_response_contains_all_contract_fields() -> None:
    response = success_response(data={"status": "live"}, trace_id="trace-abc")

    assert set(response) == {
        "success",
        "businessCode",
        "message",
        "data",
        "meta",
        "traceId",
        "errors",
    }
    assert response["success"] is True
    assert response["errors"] == []
    assert response["traceId"] == "trace-abc"


# Xác nhận response lỗi giữ data rỗng và mã hóa chi tiết an toàn.
def test_error_response_keeps_data_null_and_serializes_safe_field_errors() -> None:
    response = error_response(
        status_code=422,
        business_code="ML-REQ-003",
        message="Một hoặc nhiều trường không hợp lệ.",
        trace_id="trace-xyz",
        errors=[
            ErrorDetail(
                field="email",
                code="ML-REQ-003",
                message="Giá trị trường không hợp lệ.",
                rejected_value="invalid@example",
            )
        ],
    )
    body = response.body.decode("utf-8")

    assert response.status_code == 422
    assert '"data":null' in body
    assert '"traceId":"trace-xyz"' in body
    assert '"rejectedValue":"invalid@example"' in body
    assert response.headers["X-Trace-Id"] == "trace-xyz"


# Xác nhận mã business mặc định được đọc qua Settings được truyền vào.
def test_default_business_codes_come_from_settings(settings: Settings) -> None:
    success = success_response(settings=settings)
    error = error_response(settings=settings)

    assert success["businessCode"] == settings.constants.success
    assert json.loads(error.body)["businessCode"] == settings.constants.system_error
