"""Media API dùng chung cho Sale, Admin, Kỹ thuật và Khách hàng."""

import hashlib
import hmac
from io import BytesIO

from fastapi.responses import JSONResponse
from PIL import Image

from app.core.config import Settings
from app.core.responses import error_response


# Ký mediaRef và thời điểm hết hạn bằng khóa riêng của dịch vụ.
def _sign_media_url(media_ref: str, expires: int, secret: str) -> str:
    message = f"metalift-media-v1:{media_ref}:{expires}".encode()
    return hmac.new(secret.encode("utf-8"), message, hashlib.sha256).hexdigest()


# Trả lỗi không tìm thấy media mà không tiết lộ parent resource.
def _media_not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )


# Nhận diện định dạng ảnh từ chữ ký byte thay vì tin MIME do client khai báo.
def _detect_image_type(content: bytes) -> str | None:
    if content.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if content.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if len(content) >= 12 and content[:4] == b"RIFF" and content[8:12] == b"WEBP":
        return "image/webp"
    return None


# Kiểm tra ảnh thực sự giải mã được và giới hạn bộ nhớ từ kích thước pixel.
def _validate_image_content(content: bytes, content_type: str, settings: Settings) -> bool:
    try:
        with Image.open(BytesIO(content)) as image:
            if (
                image.format is None
                or Image.MIME.get(image.format) != content_type
                or image.width <= 0
                or image.height <= 0
                or image.width * image.height > settings.constants.media_max_image_pixels
            ):
                return False
            image.verify()
        with Image.open(BytesIO(content)) as image:
            if image.format is None or Image.MIME.get(image.format) != content_type:
                return False
            image.load()
        return True
    except (Image.DecompressionBombError, OSError, SyntaxError, ValueError):
        return False
