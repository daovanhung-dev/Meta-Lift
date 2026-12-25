"""Cập nhật phạm vi thao tác của tài khoản Admin từ CLI quản trị."""

import argparse
from uuid import UUID

from sqlalchemy.exc import SQLAlchemyError

from app.core.config import get_settings
from app.core.database import build_engine, build_session_factory, execute_query, query_one


# Cập nhật scope và toàn bộ Sale được quản lý trong cùng một transaction.
def main() -> None:
    settings = get_settings()
    parser = argparse.ArgumentParser(description="Cấu hình phạm vi Admin Meta Lift")
    parser.add_argument("--admin-id", required=True)
    parser.add_argument("--admin-scope", required=True, choices=("GLOBAL", "SALES_MANAGER"))
    parser.add_argument("--managed-sale-id", action="append", default=[])
    args = parser.parse_args()
    try:
        admin_id = UUID(args.admin_id)
        sale_ids = [UUID(value) for value in args.managed_sale_id]
        if len(set(sale_ids)) != len(sale_ids):
            raise ValueError
        if args.admin_scope == "GLOBAL" and sale_ids:
            raise ValueError
        if args.admin_scope == "SALES_MANAGER" and not sale_ids:
            raise ValueError
    except ValueError:
        parser.error("Admin ID, scope hoặc danh sách Sale không hợp lệ.")

    engine = build_engine(settings)
    try:
        with build_session_factory(engine).begin() as db:
            account = query_one(
                db,
                """
                SELECT id, role, is_active
                FROM metalift.user_accounts
                WHERE id = :admin_id
                FOR UPDATE
                """,
                {"admin_id": admin_id},
            )
            if account is None or account["role"] != "ADMIN" or not account["is_active"]:
                raise ValueError("Tài khoản Admin không tồn tại hoặc không hoạt động.")
            sale_rows: list[UUID] = []
            if sale_ids:
                sale_rows = list(
                    execute_query(
                        db,
                        """
                    SELECT id
                    FROM metalift.user_accounts
                    WHERE id = ANY(:sale_ids) AND role = 'SALE' AND is_active = TRUE
                    FOR SHARE
                    """,
                        {"sale_ids": sale_ids},
                    )
                    .scalars()
                    .all()
                )
            if set(sale_rows) != set(sale_ids):
                raise ValueError("Danh sách chứa Sale không tồn tại hoặc không hoạt động.")
            execute_query(
                db,
                "UPDATE metalift.user_accounts SET admin_scope = :scope WHERE id = :admin_id",
                {"scope": args.admin_scope, "admin_id": admin_id},
            )
            execute_query(
                db,
                "DELETE FROM metalift.admin_managed_sales WHERE admin_id = :admin_id",
                {"admin_id": admin_id},
            )
            for sale_id in sale_ids:
                execute_query(
                    db,
                    """
                    INSERT INTO metalift.admin_managed_sales (admin_id, sale_id)
                    VALUES (:admin_id, :sale_id)
                    """,
                    {"admin_id": admin_id, "sale_id": sale_id},
                )
        print(f"Đã cập nhật scope {args.admin_scope} cho Admin {admin_id}.")
    except ValueError as exc:
        parser.exit(2, f"Không thể cấu hình Admin: {exc}\n")
    except SQLAlchemyError:
        parser.exit(1, "Không thể cấu hình Admin. Kiểm tra kết nối database.\n")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
