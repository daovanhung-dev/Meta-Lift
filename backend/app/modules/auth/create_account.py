"""Tạo tài khoản đăng nhập từ CLI quản trị."""

import argparse
from getpass import getpass

from sqlalchemy.exc import SQLAlchemyError

from app.core.config import get_settings
from app.core.database import build_engine, build_session_factory, execute_query
from app.core.security.password import hash_password
from app.modules.auth.api_au01_login.query import CREATE_ACCOUNT
from app.modules.auth.api_au01_login.validate import normalize_identifier


# Tạo tài khoản hoạt động với định danh duy nhất và mật khẩu nhập ẩn.
def main() -> None:
    settings = get_settings()
    parser = argparse.ArgumentParser(description="Tạo tài khoản Meta Lift")
    parser.add_argument("--username")
    parser.add_argument("--phone")
    parser.add_argument("--display-name", required=True)
    parser.add_argument("--role", required=True, choices=settings.constants.login_roles)
    args = parser.parse_args()
    try:
        username = normalize_identifier(args.username) if args.username else None
        phone = normalize_identifier(args.phone) if args.phone else None
        if (username and username.startswith("+")) or (phone and not phone.startswith("+")):
            raise ValueError
        if not (username or phone) or not args.display_name.strip():
            raise ValueError
    except ValueError:
        parser.error("Tên tài khoản, số điện thoại hoặc tên hiển thị không hợp lệ.")

    password = getpass("Mật khẩu (ít nhất 12 ký tự): ")
    if not 12 <= len(password) <= 1024 or password != getpass("Xác nhận mật khẩu: "):
        parser.error("Mật khẩu không hợp lệ hoặc xác nhận không khớp.")

    engine = build_engine(settings)
    try:
        with build_session_factory(engine).begin() as db:
            account_id = execute_query(
                db,
                CREATE_ACCOUNT,
                {
                    "username": username,
                    "phone": phone,
                    "display_name": args.display_name.strip(),
                    "role": args.role,
                    "password_hash": hash_password(password),
                },
            ).scalar_one()
        print(f"Đã tạo tài khoản {account_id}.")
    except SQLAlchemyError:
        parser.exit(1, "Không thể tạo tài khoản. Kiểm tra kết nối và định danh trùng lặp.\n")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
