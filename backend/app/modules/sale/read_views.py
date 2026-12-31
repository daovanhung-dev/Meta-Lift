"""View helpers cho các API Sale chỉ đọc dữ liệu nguồn đã lưu."""

from datetime import datetime

from fastapi.responses import JSONResponse

from app.core.config import Settings
from app.core.responses import error_response


# Kiểm tra khoảng thời gian có offset và kết thúc không đứng trước thời điểm bắt đầu.
def _valid_range(from_at: datetime | None, to_at: datetime | None) -> bool:
    for value in (from_at, to_at):
        if value is not None and (value.tzinfo is None or value.utcoffset() is None):
            return False
    return from_at is None or to_at is None or from_at <= to_at


# Trả lỗi validation an toàn cho khoảng thời gian không hợp lệ.
def _range_error(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=422,
        business_code=settings.constants.invalid_field,
        message="Khoảng thời gian cần có UTC offset và thỏa mãn from <= to.",
        settings=settings,
    )


# Trả lỗi resource không tồn tại theo response envelope dùng chung.
def _not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )
