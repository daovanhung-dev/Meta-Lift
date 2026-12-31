"""Gửi Android push qua Firebase Cloud Messaging và outbox bền vững."""

from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.modules.notifications import push_delivery_query as sql_queries
from app.service.firebase import InvalidFcmToken, _send_fcm_message


# Xử lý tối đa một delivery, giữ retry bền vững và không lộ token trong log.
def process_push_outbox(db: Session, settings: Settings) -> None:
    configured_json = settings.fcm_service_account_json
    service_account_json = configured_json.get_secret_value().strip() if configured_json else ""
    if not service_account_json:
        db.rollback()
        return

    row = query_one(
        db,
        sql_queries.SQL_PROCESS_PUSH_OUTBOX_1,
        {},
    )
    if row is None:
        db.rollback()
        return

    try:
        _send_fcm_message(service_account_json, str(row["token"]), row)
    except InvalidFcmToken:
        execute_query(
            db,
            sql_queries.SQL_PROCESS_PUSH_OUTBOX_2,
            {"device_id": row["device_id"]},
        )
        execute_query(
            db,
            sql_queries.SQL_PROCESS_PUSH_OUTBOX_3,
            {"id": row["id"]},
        )
        db.commit()
        return
    except Exception as error:
        attempts = int(row["attempt_count"]) + 1
        execute_query(
            db,
            sql_queries.SQL_PROCESS_PUSH_OUTBOX_4,
            {
                "id": row["id"],
                "attempts": attempts,
                "last_error": type(error).__name__[:64],
            },
        )
        db.commit()
        return

    execute_query(
        db,
        sql_queries.SQL_PROCESS_PUSH_OUTBOX_5,
        {"id": row["id"]},
    )
    db.commit()
