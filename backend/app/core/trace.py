"""Trace ID context shared by HTTP middleware, handlers and response helpers."""

import re
from contextvars import ContextVar, Token
from uuid import uuid4

TRACE_ID_HEADER = b"x-trace-id"
_TRACE_ID_PATTERN = re.compile(rb"[A-Za-z0-9._-]{1,128}\Z")
_trace_id: ContextVar[str | None] = ContextVar("metalift_trace_id", default=None)


def create_trace_id() -> str:
    """Create a new opaque correlation identifier."""
    return str(uuid4())


def set_trace_id(value: str) -> Token[str | None]:
    """Set the trace ID for the current async context."""
    return _trace_id.set(value)


def reset_trace_id(token: Token[str | None]) -> None:
    """Restore the trace ID context after request processing."""
    _trace_id.reset(token)


def get_trace_id() -> str | None:
    """Read the current request trace ID, if middleware has set one."""
    return _trace_id.get()


def resolve_trace_id(value: str | None = None) -> str:
    """Resolve an explicit trace ID, the request context, or a generated ID."""
    return value or get_trace_id() or create_trace_id()


def accept_trace_id(value: bytes | None) -> str:
    """Accept only bounded, header-safe client trace IDs; otherwise generate one."""
    if value is not None and _TRACE_ID_PATTERN.fullmatch(value):
        return value.decode("ascii")
    return create_trace_id()
