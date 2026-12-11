"""Trace ID context shared by HTTP middleware, handlers and response helpers."""

from contextvars import ContextVar, Token
from uuid import uuid4

from app.core.config import Settings, get_settings

_trace_id: ContextVar[str | None] = ContextVar("metalift_trace_id", default=None)


# Tạo mã định danh mới để liên kết log và phản hồi của một request.
def create_trace_id() -> str:
    """Create a new opaque correlation identifier."""
    return str(uuid4())


# Lưu trace ID vào ngữ cảnh bất đồng bộ hiện tại.
def set_trace_id(value: str) -> Token[str | None]:
    """Set the trace ID for the current async context."""
    return _trace_id.set(value)


# Khôi phục trace ID trước đó sau khi xử lý xong request.
def reset_trace_id(token: Token[str | None]) -> None:
    """Restore the trace ID context after request processing."""
    _trace_id.reset(token)


# Đọc trace ID đã được middleware gắn với ngữ cảnh hiện tại.
def get_trace_id() -> str | None:
    """Read the current request trace ID, if middleware has set one."""
    return _trace_id.get()


# Chọn trace ID được truyền vào, trong ngữ cảnh hoặc tạo mã mới.
def resolve_trace_id(value: str | None = None) -> str:
    """Resolve an explicit trace ID, the request context, or a generated ID."""
    return value or get_trace_id() or create_trace_id()


# Chỉ chấp nhận trace ID an toàn theo header và cấu hình Settings.
def accept_trace_id(value: bytes | None, *, settings: Settings | None = None) -> str:
    """Chấp nhận trace ID hợp lệ theo cấu hình hoặc thay bằng mã mới."""
    config = settings or get_settings()
    if value is not None and config.constants.trace_id_pattern.fullmatch(value):
        return value.decode("ascii")
    return create_trace_id()
