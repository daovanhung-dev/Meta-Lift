"""Pure ASGI middleware for safe trace ID propagation."""

from collections.abc import Awaitable, Callable
from typing import Any

from app.core.trace import TRACE_ID_HEADER, accept_trace_id, reset_trace_id, set_trace_id

ASGIMessage = dict[str, Any]
ASGIReceive = Callable[[], Awaitable[ASGIMessage]]
ASGISend = Callable[[ASGIMessage], Awaitable[None]]


class TraceIdMiddleware:
    """Attach one validated trace ID to every HTTP request and response."""

    def __init__(self, app: Callable[..., Awaitable[None]]) -> None:
        self.app = app

    async def __call__(
        self,
        scope: dict[str, Any],
        receive: ASGIReceive,
        send: ASGISend,
    ) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        incoming_headers = dict(scope.get("headers", []))
        trace_id = accept_trace_id(incoming_headers.get(TRACE_ID_HEADER))
        context_token = set_trace_id(trace_id)

        async def send_with_trace(message: ASGIMessage) -> None:
            if message["type"] == "http.response.start":
                headers = [
                    (name, value)
                    for name, value in message.get("headers", [])
                    if name.lower() != TRACE_ID_HEADER
                ]
                headers.append((TRACE_ID_HEADER, trace_id.encode("ascii")))
                message = {**message, "headers": headers}
            await send(message)

        try:
            await self.app(scope, receive, send_with_trace)
        finally:
            reset_trace_id(context_token)
