"""Kiểm thử trigger Push bằng PostgreSQL QA riêng."""

import os
from collections import Counter
from uuid import UUID, uuid4

import pytest
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

from app.core.security.password import hash_password


# Kiểm tra caller role thực sự có thể tạo notification và enqueue delivery.
@pytest.mark.skipif(
    not os.getenv("METALIFT_QA_DB") or not os.getenv("METALIFT_QA_APP"),
    reason="Cần PostgreSQL QA riêng và DATABASE_URL của metalift_app",
)
def test_push_triggers_enqueue_only_active_devices() -> None:
    owner_url = os.environ["METALIFT_QA_DB"]
    app_url = os.environ["METALIFT_QA_APP"]
    assert make_url(app_url).username == "metalift_app"

    owner_engine = create_engine(owner_url)
    app_engine = create_engine(app_url)
    suffix = uuid4().hex
    roles = ["ADMIN", "SALE", "TECHNICIAN", "CUSTOMER", "SALE", "SALE"]
    account_ids: list[UUID] = []

    with owner_engine.begin() as db:
        for index, role in enumerate(roles):
            account_id = db.execute(
                text(
                    """INSERT INTO metalift.user_accounts
                    (role,username,display_name,password_hash,is_active,admin_scope)
                    VALUES (:role,:username,:display_name,:password,true,:scope)
                    RETURNING id"""
                ),
                {
                    "role": role,
                    "username": f"qaPush{suffix}{index}",
                    "display_name": f"QA Push {role}",
                    "password": hash_password(uuid4().hex),
                    "scope": "GLOBAL" if role == "ADMIN" else None,
                },
            ).scalar_one()
            account_ids.append(account_id)

    notice_specs = [
        ("admin_notifications", "recipient_admin_id", 0, "AI_FINDING"),
        ("sale_notifications", "recipient_sale_id", 1, "CARE_INSIGHT"),
        ("engineer_notifications", "recipient_technician_id", 2, "PROJECT_ASSIGNED"),
        ("guest_notifications", "recipient_user_id", 3, "INITIAL_SURVEY_SCHEDULED"),
        ("sale_notifications", "recipient_sale_id", 4, "CARE_INSIGHT"),
        ("sale_notifications", "recipient_sale_id", 5, "CARE_INSIGHT"),
    ]
    device_ids: dict[int, str] = {}
    notification_ids: dict[int, tuple[str, str]] = {}

    with app_engine.begin() as db:
        for index in range(4):
            device_id = db.execute(
                text(
                    """INSERT INTO metalift.push_devices
                    (user_id,token,platform,is_active)
                    VALUES (:user_id,:token,'ANDROID',true)
                    RETURNING id"""
                ),
                {"user_id": account_ids[index], "token": f"qa-push-{suffix}-{index}"},
            ).scalar_one()
            device_ids[index] = str(device_id)

        inactive_device_id = db.execute(
            text(
                """INSERT INTO metalift.push_devices
                (user_id,token,platform,is_active)
                VALUES (:user_id,:token,'ANDROID',false)
                RETURNING id"""
            ),
            {"user_id": account_ids[5], "token": f"qa-push-{suffix}-inactive"},
        ).scalar_one()
        device_ids[5] = str(inactive_device_id)

        for table, recipient_column, account_index, kind in notice_specs:
            extra_columns = ",reference_type,reference_id" if table == "guest_notifications" else ""
            extra_values = ", 'PROJECT', :reference_id" if table == "guest_notifications" else ""
            statement = text(
                f"""INSERT INTO metalift.{table}
                ({recipient_column},kind,message{extra_columns})
                VALUES (:recipient_id,:kind,:message{extra_values})
                RETURNING id"""
            )
            notification_id = db.execute(
                statement,
                {
                    "recipient_id": account_ids[account_index],
                    "kind": kind,
                    "message": f"Kiểm thử Push QA {suffix}",
                    "reference_id": str(uuid4()),
                },
            ).scalar_one()
            notification_ids[account_index] = (table, str(notification_id))

    with owner_engine.begin() as db:
        deliveries = (
            db.execute(
                text(
                    """SELECT source_table,user_id,device_id,source_notification_id
                FROM metalift.push_delivery_outbox
                WHERE user_id = ANY(:user_ids)"""
                ),
                {"user_ids": account_ids},
            )
            .mappings()
            .all()
        )

    assert len(deliveries) == 4
    counts = Counter(row["source_table"] for row in deliveries)
    assert counts == Counter(
        {
            "admin_notifications": 1,
            "sale_notifications": 1,
            "engineer_notifications": 1,
            "guest_notifications": 1,
        }
    )
    for index in range(4):
        table, notification_id = notification_ids[index]
        matches = [row for row in deliveries if row["source_table"] == table]
        assert len(matches) == 1
        assert matches[0]["user_id"] == account_ids[index]
        assert str(matches[0]["device_id"]) == device_ids[index]
        assert str(matches[0]["source_notification_id"]) == notification_id

    owner_engine.dispose()
    app_engine.dispose()
