"""Tích hợp sinh kết quả JSON từ Ollama."""

import json
from typing import Any
from urllib.request import Request, urlopen

from app.core.config import Settings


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
