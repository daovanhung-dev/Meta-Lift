"""Pure ASGI middleware for safe trace ID propagation."""

from collections.abc import Awaitable, Callable
from typing import Any

from app.core.config import Settings, get_settings
from app.core.trace import accept_trace_id, reset_trace_id, set_trace_id

ASGIMessage = dict[str, Any]
ASGIReceive = Callable[[], Awaitable[ASGIMessage]]
ASGISend = Callable[[ASGIMessage], Awaitable[None]]


# Gắn một trace ID đã kiểm tra vào mỗi request và response HTTP.
class TraceIdMiddleware:
    """Attach one validated trace ID to every HTTP request and response."""

    # Lưu ứng dụng ASGI và Settings để các hằng số được đọc tập trung.
    def __init__(
        self,
        app: Callable[..., Awaitable[None]],
        settings: Settings | None = None,
    ) -> None:
        self.app = app
        self.settings = settings or get_settings()

    # Bọc luồng request HTTP để kiểm tra và phát lại trace ID.
    async def __call__(
        self,
        scope: dict[str, Any],
        receive: ASGIReceive,
        send: ASGISend,
    ) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        trace_header = self.settings.constants.trace_id_header
        incoming_headers = dict(scope.get("headers", []))
        trace_id = accept_trace_id(
            incoming_headers.get(trace_header),
            settings=self.settings,
        )
        context_token = set_trace_id(trace_id)

        # Thay trace header trả về bằng giá trị đã kiểm tra của request.
        async def send_with_trace(message: ASGIMessage) -> None:
            if message["type"] == "http.response.start":
                headers = [
                    (name, value)
                    for name, value in message.get("headers", [])
                    if name.lower() != trace_header
                ]
                headers.append((trace_header, trace_id.encode("ascii")))
                message = {**message, "headers": headers}
            await send(message)

        try:
            await self.app(scope, receive, send_with_trace)
        finally:
            reset_trace_id(context_token)
