"""Các câu SQL phục vụ tạo nhân viên, audit và idempotency."""

import json
from typing import Any
from uuid import UUID

from sqlalchemy.orm import Session

from app.core.database import execute_query, query_one

INSERT_EMPLOYEE = """
INSERT INTO metalift.user_accounts
    (username, phone, display_name, role, password_hash, is_active)
VALUES
    (:username, :phone, :display_name, :role, :password_hash, TRUE)
RETURNING id, display_name, role, username, phone, is_active, created_at
"""

RESERVE_IDEMPOTENCY = """
INSERT INTO metalift.api_idempotency
    (actor_id, operation, idempotency_key, request_hash, expires_at)
VALUES
    (
        :actor_id,
        :operation,
        :idempotency_key,
        :request_hash,
        clock_timestamp() + make_interval(hours => :ttl_hours)
    )
ON CONFLICT (actor_id, operation, idempotency_key)
DO UPDATE SET
    request_hash = EXCLUDED.request_hash,
    response_status = NULL,
    response_data = NULL,
    created_at = clock_timestamp(),
    expires_at = EXCLUDED.expires_at
WHERE metalift.api_idempotency.expires_at <= clock_timestamp()
RETURNING TRUE AS is_new, request_hash, response_status, response_data
"""

FIND_IDEMPOTENCY = """
SELECT FALSE AS is_new, request_hash, response_status, response_data
FROM metalift.api_idempotency
WHERE actor_id = :actor_id
  AND operation = :operation
  AND idempotency_key = :idempotency_key
FOR UPDATE
"""

COMPLETE_IDEMPOTENCY = """
UPDATE metalift.api_idempotency
SET response_status = :response_status,
    response_data = CAST(:response_data AS jsonb)
WHERE actor_id = :actor_id
  AND operation = :operation
  AND idempotency_key = :idempotency_key
  AND request_hash = :request_hash
  AND response_status IS NULL
RETURNING 1
"""

INSERT_AUDIT_EVENT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, occurred_at)
VALUES
    (:actor_id, :actor_role, :action, :entity_type, :entity_id, clock_timestamp())
"""

DELETE_EXPIRED_IDEMPOTENCY = """
DELETE FROM metalift.api_idempotency
WHERE actor_id = :actor_id
  AND expires_at <= clock_timestamp()
"""


# Giữ hoặc đọc kết quả của command theo actor, endpoint và idempotency key.
def reserve_idempotency(
    db: Session,
    *,
    actor_id: UUID,
    operation: str,
    idempotency_key: str,
    request_hash: str,
    ttl_hours: int,
) -> dict[str, Any]:
    execute_query(db, DELETE_EXPIRED_IDEMPOTENCY, {"actor_id": actor_id})
    inserted = query_one(
        db,
        RESERVE_IDEMPOTENCY,
        {
            "actor_id": actor_id,
            "operation": operation,
            "idempotency_key": idempotency_key,
            "request_hash": request_hash,
            "ttl_hours": ttl_hours,
        },
    )
    if inserted is not None:
        return inserted

    existing = query_one(
        db,
        FIND_IDEMPOTENCY,
        {
            "actor_id": actor_id,
            "operation": operation,
            "idempotency_key": idempotency_key,
        },
    )
    if existing is None:
        raise RuntimeError("Idempotency record disappeared before it could be read.")
    return existing


# Tạo account nhân viên và trả lại các trường an toàn cho client.
def insert_employee(
    db: Session,
    *,
    username: str | None,
    phone: str | None,
    display_name: str,
    role: str,
    password_hash: str,
) -> dict[str, Any]:
    employee = query_one(
        db,
        INSERT_EMPLOYEE,
        {
            "username": username,
            "phone": phone,
            "display_name": display_name,
            "role": role,
            "password_hash": password_hash,
        },
    )
    if employee is None:
        raise RuntimeError("Employee account insert did not return a row.")
    return employee


# Ghi audit event bất biến trong cùng transaction với account.
def insert_audit_event(
    db: Session,
    *,
    actor_id: UUID,
    actor_role: str,
    entity_id: UUID,
) -> None:
    execute_query(
        db,
        INSERT_AUDIT_EVENT,
        {
            "actor_id": actor_id,
            "actor_role": actor_role,
            "action": "EMPLOYEE_CREATED",
            "entity_type": "USER_ACCOUNT",
            "entity_id": entity_id,
        },
    )


# Lưu kết quả đã tạo để request gửi lại nhận đúng resource ban đầu.
def complete_idempotency(
    db: Session,
    *,
    actor_id: UUID,
    operation: str,
    idempotency_key: str,
    request_hash: str,
    response_status: int,
    response_data: dict[str, Any],
) -> None:
    result = execute_query(
        db,
        COMPLETE_IDEMPOTENCY,
        {
            "actor_id": actor_id,
            "operation": operation,
            "idempotency_key": idempotency_key,
            "request_hash": request_hash,
            "response_status": response_status,
            "response_data": json.dumps(response_data),
        },
    )
    if result.scalar_one_or_none() is None:
        raise RuntimeError("Idempotency result was not stored.")
