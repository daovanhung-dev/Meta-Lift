"""Tích hợp sinh kết quả JSON và hội thoại tiếng Việt từ Ollama."""

import json
import re
from typing import Any
from urllib.request import Request, urlopen

from app.core.config import Settings

_THINK_TAG_RE = re.compile(r"<think>.*?</think>", re.DOTALL | re.IGNORECASE)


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
            settings.ollama_url + "/api/generate",
            data=data,
            headers={"Content-Type": "application/json"},
        ),
        timeout=90,
    ) as response:
        result = json.loads(json.load(response)["response"])
    if not isinstance(result, dict):
        raise ValueError
    return result


# Gửi lịch sử hội thoại tới Ollama để sinh câu trả lời tiếng Việt tự nhiên.
def chat_reply(
    settings: Settings,
    system_prompt: str,
    messages: list[dict[str, str]],
) -> str:
    model_name = settings.ollama_chat_model.strip() or settings.ollama_model
    payload_messages = [{"role": "system", "content": system_prompt}, *messages]
    data = json.dumps(
        {
            "model": model_name,
            "messages": payload_messages,
            "stream": False,
            "keep_alive": "30m",
            "options": {"temperature": 0.25, "num_ctx": 2048, "num_predict": 240},
        }
    ).encode()
    with urlopen(
        Request(
            settings.ollama_url + "/api/chat",
            data=data,
            headers={"Content-Type": "application/json"},
        ),
        timeout=30,
    ) as response:
        body = json.load(response)
    content = str((body.get("message") or {}).get("content") or "")
    cleaned = _THINK_TAG_RE.sub("", content).strip()
    if not cleaned:
        raise ValueError("Ollama trả nội dung rỗng.")
    return cleaned
