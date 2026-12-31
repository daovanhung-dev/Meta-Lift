"""Chuẩn hóa và kiểm tra dữ liệu khách hàng tự đăng ký."""

import re


# Chuẩn hóa số điện thoại về định dạng E.164 (+84... hoặc +<quốc gia>...).
def normalize_customer_phone(value: str) -> str:
    cleaned = re.sub(r"[\s.-]", "", value.strip())
    if re.fullmatch(r"0[0-9]{9}", cleaned):
        return "+84" + cleaned[1:]
    if re.fullmatch(r"\+[1-9][0-9]{7,14}", cleaned):
        return cleaned
    raise ValueError("Số điện thoại không hợp lệ (ví dụ: 0912345678 hoặc +84912345678).")


# Chuẩn hóa tên đăng nhập chỉ gồm ký tự ASCII hợp lệ và tối thiểu 3 ký tự.
def normalize_customer_username(value: str) -> str:
    normalized = value.strip().lower()
    if not re.fullmatch(r"[a-z][a-z0-9_.-]{2,99}", normalized):
        raise ValueError(
            "Tên tài khoản phải bắt đầu bằng chữ cái, dài 3-100 ký tự "
            "và chỉ gồm chữ, số, '.', '_' hoặc '-'."
        )
    return normalized
