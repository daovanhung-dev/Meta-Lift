"""Tích hợp sinh kết quả JSON, hội thoại và streaming tiếng Việt từ Ollama."""

import json
import re
import time
from collections.abc import Iterator
from typing import Any
from urllib.request import Request, urlopen

from app.core.config import Settings

_THINK_TAG_RE = re.compile(r"<think>.*?</think>", re.DOTALL | re.IGNORECASE)
_HEALTH_CACHE: dict[str, tuple[float, dict[str, Any]]] = {}
_HEALTH_CACHE_TTL_SECONDS = 15.0


# Bộ lọc trạng thái giúp loại bỏ khối <think>...</think> khi nhận dữ liệu streaming.
class _ThinkStreamFilter:
    # Khởi tạo bộ đệm tách thẻ suy nghĩ nội bộ theo từng chunk.
    def __init__(self) -> None:
        self._buffer = ""
        self._in_think = False

    # Đưa một mảnh văn bản vào bộ lọc và trả về phần nội dung an toàn để hiển thị.
    def feed(self, chunk: str) -> str:
        if not chunk:
            return ""
        self._buffer += chunk
        output: list[str] = []
        while self._buffer:
            lowered = self._buffer.lower()
            if self._in_think:
                end_idx = lowered.find("</think>")
                if end_idx == -1:
                    if len(self._buffer) > 8:
                        self._buffer = self._buffer[-8:]
                    break
                self._buffer = self._buffer[end_idx + len("</think>") :]
                self._in_think = False
                continue
            start_idx = lowered.find("<think>")
            if start_idx == -1:
                partial_len = self._partial_tag_suffix_len(lowered, "<think>")
                emit_end = len(self._buffer) - partial_len
                if emit_end > 0:
                    output.append(self._buffer[:emit_end])
                    self._buffer = self._buffer[emit_end:]
                break
            if start_idx > 0:
                output.append(self._buffer[:start_idx])
            self._buffer = self._buffer[start_idx + len("<think>") :]
            self._in_think = True
        return "".join(output)

    # Xả phần nội dung còn sót lại khi kết thúc luồng stream.
    def flush(self) -> str:
        if self._in_think:
            self._buffer = ""
            return ""
        remaining = self._buffer
        self._buffer = ""
        return remaining

    # Tìm độ dài hậu tố khớp đầu thẻ mở để không cắt nhầm thẻ qua 2 chunk.
    @staticmethod
    def _partial_tag_suffix_len(text: str, tag: str) -> int:
        max_len = min(len(text), len(tag) - 1)
        for length in range(max_len, 0, -1):
            if tag.startswith(text[-length:]):
                return length
        return 0


# Chọn tên model hội thoại hiệu lực từ cấu hình hệ thống.
def resolve_chat_model(settings: Settings) -> str:
    return settings.ollama_chat_model.strip() or settings.ollama_model


# Kiểm tra nhanh trạng thái Ollama và model đang nạp để hiển thị cho Admin.
def check_ollama_health(settings: Settings, *, force: bool = False) -> dict[str, Any]:
    model_name = resolve_chat_model(settings)
    base_url = settings.ollama_url.rstrip("/")
    cache_key = f"{base_url}|{model_name}"
    now = time.monotonic()
    cached = _HEALTH_CACHE.get(cache_key)
    if not force and cached is not None and now - cached[0] < _HEALTH_CACHE_TTL_SECONDS:
        return dict(cached[1])
    status: dict[str, Any] = {
        "online": False,
        "loaded": False,
        "model": model_name,
    }
    try:
        with urlopen(Request(f"{base_url}/api/ps"), timeout=1.5) as response:
            body = json.load(response)
        models = body.get("models") if isinstance(body, dict) else []
        loaded_names = {
            str(item.get("name") or "") for item in (models or []) if isinstance(item, dict)
        }
        status["online"] = True
        status["loaded"] = model_name in loaded_names
    except Exception:
        pass
    _HEALTH_CACHE[cache_key] = (now, status)
    return dict(status)


# Xây dựng payload gọi Ollama /api/chat tối ưu cho CPU 2 core và hội thoại ngắn gọn.
def _build_chat_payload(
    settings: Settings,
    system_prompt: str,
    messages: list[dict[str, str]],
    *,
    stream: bool,
    max_tokens: int,
    temperature: float,
) -> bytes:
    model_name = resolve_chat_model(settings)
    payload: dict[str, Any] = {
        "model": model_name,
        "messages": [{"role": "system", "content": system_prompt}, *messages],
        "stream": stream,
        "keep_alive": "30m",
        "options": {
            "temperature": temperature,
            "num_ctx": 2048,
            "num_predict": max_tokens,
            "repeat_penalty": 1.12,
        },
    }
    if model_name.lower().startswith("qwen3"):
        payload["think"] = False
    return json.dumps(payload).encode("utf-8")


# Yêu cầu mô hình trả dữ liệu JSON và giới hạn thời gian chờ.
def generate(settings: Settings, prompt: str) -> dict[str, Any]:
    data = json.dumps(
        {
            "model": settings.ollama_model,
            "prompt": prompt,
            "stream": False,
            "format": "json",
            "options": {"temperature": 0, "num_ctx": 2048, "num_predict": 450},
        }
    ).encode()
    with urlopen(
        Request(
            settings.ollama_url.rstrip("/") + "/api/generate",
            data=data,
            headers={"Content-Type": "application/json"},
        ),
        timeout=90,
    ) as response:
        result = json.loads(json.load(response)["response"])
    if not isinstance(result, dict):
        raise ValueError
    return result


# Mở luồng streaming NDJSON từ Ollama và phát dần từng mảnh nội dung tiếng Việt sạch.
def stream_chat_reply(
    settings: Settings,
    system_prompt: str,
    messages: list[dict[str, str]],
    *,
    max_tokens: int = 240,
    temperature: float = 0.22,
    timeout: int = 40,
) -> Iterator[str]:
    data = _build_chat_payload(
        settings,
        system_prompt,
        messages,
        stream=True,
        max_tokens=max_tokens,
        temperature=temperature,
    )
    think_filter = _ThinkStreamFilter()
    emitted = False
    with urlopen(
        Request(
            settings.ollama_url.rstrip("/") + "/api/chat",
            data=data,
            headers={"Content-Type": "application/json"},
        ),
        timeout=timeout,
    ) as response:
        for raw_line in response:
            line = raw_line.strip()
            if not line:
                continue
            body = json.loads(line.decode("utf-8"))
            if body.get("error"):
                raise RuntimeError(str(body["error"]))
            chunk = str((body.get("message") or {}).get("content") or "")
            cleaned = think_filter.feed(chunk)
            if cleaned:
                emitted = True
                yield cleaned
            if body.get("done"):
                break
    tail = think_filter.flush()
    if tail:
        emitted = True
        yield tail
    if not emitted:
        raise ValueError("Ollama trả nội dung rỗng.")


# Gửi lịch sử hội thoại tới Ollama để sinh câu trả lời tiếng Việt hoàn chỉnh qua luồng stream.
def chat_reply(
    settings: Settings,
    system_prompt: str,
    messages: list[dict[str, str]],
    *,
    max_tokens: int = 240,
    temperature: float = 0.22,
    timeout: int = 40,
) -> str:
    parts = list(
        stream_chat_reply(
            settings,
            system_prompt,
            messages,
            max_tokens=max_tokens,
            temperature=temperature,
            timeout=timeout,
        )
    )
    cleaned = _THINK_TAG_RE.sub("", "".join(parts)).strip()
    if not cleaned:
        raise ValueError("Ollama trả nội dung rỗng.")
    return cleaned
