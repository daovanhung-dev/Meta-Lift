"""Các câu SQL cho API liệt kê phiên chat AI của Admin."""

SQL_LIST_SESSIONS = """
SELECT s.id AS "sessionId",
       s.title,
       s.is_pinned AS "isPinned",
       s.created_at AS "createdAt",
       s.updated_at AS "updatedAt",
       (SELECT count(*) FROM metalift.ai_chat_messages m WHERE m.session_id = s.id)
           AS "messageCount",
       (SELECT m.content FROM metalift.ai_chat_messages m
        WHERE m.session_id = s.id ORDER BY m.created_at DESC, m.id DESC LIMIT 1)
           AS "lastMessage"
FROM metalift.ai_chat_sessions s
WHERE s.admin_id = :admin_id
ORDER BY s.is_pinned DESC, s.updated_at DESC
LIMIT 50
"""
