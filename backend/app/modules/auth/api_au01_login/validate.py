"""Chuẩn hóa định danh đăng nhập."""

import re


# Chuẩn hóa tên tài khoản hoặc số điện thoại về dạng lưu trong database.
def normalize_identifier(value: str) -> str:
    value = value.strip()
    if re.fullmatch(r"0[0-9]{9}", value):
        value = "+84" + value[1:]
    if re.fullmatch(r"\+[1-9][0-9]{7,14}", value):
        return value
    if re.fullmatch(r"[A-Za-z][A-Za-z0-9_.-]{0,99}", value):
        return value.lower()
    raise ValueError("Định danh đăng nhập không hợp lệ.")
