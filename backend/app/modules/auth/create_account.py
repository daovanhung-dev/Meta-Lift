"""Tạo tài khoản đăng nhập từ CLI quản trị."""

import argparse
from getpass import getpass
from uuid import UUID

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
    parser.add_argument("--admin-scope", choices=("GLOBAL", "SALES_MANAGER"))
    parser.add_argument("--managed-sale-id", action="append", default=[])
    args = parser.parse_args()
    try:
        username = normalize_identifier(args.username) if args.username else None
        phone = normalize_identifier(args.phone) if args.phone else None
        if (username and username.startswith("+")) or (phone and not phone.startswith("+")):
            raise ValueError
        if not (username or phone) or not args.display_name.strip():
            raise ValueError
        if args.role == "ADMIN":
            admin_scope = args.admin_scope or "GLOBAL"
            if admin_scope == "GLOBAL" and args.managed_sale_id:
                raise ValueError
            if admin_scope == "SALES_MANAGER" and not args.managed_sale_id:
                raise ValueError
        elif args.admin_scope is not None or args.managed_sale_id:
            raise ValueError
        else:
            admin_scope = None
        managed_sale_ids = [str(UUID(value)) for value in args.managed_sale_id]
        if len(set(managed_sale_ids)) != len(managed_sale_ids):
            raise ValueError
    except ValueError:
        parser.error("Định danh/tên hoặc cấu hình scope Admin không hợp lệ.")

    minimum_password_length = 10 if args.role == "ADMIN" else 12
    password = getpass(f"Mật khẩu (ít nhất {minimum_password_length} ký tự): ")
    if not minimum_password_length <= len(password) <= 1024 or password != getpass(
        "Xác nhận mật khẩu: "
    ):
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
                    "admin_scope": admin_scope,
                },
            ).scalar_one()
            for sale_id in managed_sale_ids:
                selected_sale = execute_query(
                    db,
                    """
                    INSERT INTO metalift.admin_managed_sales (admin_id, sale_id)
                    SELECT :admin_id, id
                    FROM metalift.user_accounts
                    WHERE id = :sale_id AND role = 'SALE' AND is_active = TRUE
                    RETURNING sale_id
                    """,
                    {"admin_id": account_id, "sale_id": sale_id},
                ).scalar_one_or_none()
                if selected_sale is None:
                    raise ValueError("Sale không tồn tại hoặc không hoạt động.")
        print(f"Đã tạo tài khoản {account_id}.")
    except ValueError as exc:
        parser.exit(2, f"Không thể tạo tài khoản: {exc}\n")
    except SQLAlchemyError:
        parser.exit(1, "Không thể tạo tài khoản. Kiểm tra kết nối và định danh trùng lặp.\n")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
