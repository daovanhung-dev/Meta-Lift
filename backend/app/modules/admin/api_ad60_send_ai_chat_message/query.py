"""Các câu SQL cho API gửi tin nhắn chat AI của Admin."""

SQL_FIND_SESSION = """
SELECT id, title
FROM metalift.ai_chat_sessions
WHERE id = :session_id AND admin_id = :admin_id
LIMIT 1
"""

SQL_CREATE_SESSION = """
INSERT INTO metalift.ai_chat_sessions (admin_id, title)
VALUES (:admin_id, :title)
RETURNING id, title, created_at AS "createdAt", updated_at AS "updatedAt"
"""

SQL_TOUCH_SESSION = """
UPDATE metalift.ai_chat_sessions
SET updated_at = clock_timestamp()
WHERE id = :session_id
"""

SQL_RECENT_HISTORY = """
SELECT sender, content
FROM metalift.ai_chat_messages
WHERE session_id = :session_id
ORDER BY created_at DESC, id DESC
LIMIT 6
"""

SQL_INSERT_MESSAGE = """
INSERT INTO metalift.ai_chat_messages
    (session_id, sender, content, data_sources, alerts, notified_admins)
VALUES (
    :session_id,
    :sender,
    :content,
    CAST(:data_sources AS jsonb),
    CAST(:alerts AS jsonb),
    :notified_admins
)
RETURNING id AS "messageId",
          session_id AS "sessionId",
          sender,
          content,
          data_sources AS "dataSources",
          alerts,
          notified_admins AS "notifiedAdmins",
          created_at AS "createdAt"
"""
