"""Các câu SQL xóa phiên chat AI và ghi audit event."""

SQL_DELETE_SESSION = """
DELETE FROM metalift.ai_chat_sessions
WHERE id = :session_id AND admin_id = :admin_id
RETURNING id AS "sessionId", title
"""
