"""Các câu SQL cho API đọc lịch sử tin nhắn phiên chat AI."""

SQL_FIND_SESSION = """
SELECT id AS "sessionId",
       title,
       is_pinned AS "isPinned",
       created_at AS "createdAt",
       updated_at AS "updatedAt"
FROM metalift.ai_chat_sessions
WHERE id = :session_id AND admin_id = :admin_id
LIMIT 1
"""

SQL_LIST_MESSAGES = """
SELECT id AS "messageId",
       session_id AS "sessionId",
       sender,
       content,
       data_sources AS "dataSources",
       alerts,
       metrics,
       action_links AS "actionLinks",
       follow_ups AS "followUps",
       meta_info AS "metaInfo",
       notified_admins AS "notifiedAdmins",
       created_at AS "createdAt"
FROM metalift.ai_chat_messages
WHERE session_id = :session_id
ORDER BY created_at ASC, id ASC
LIMIT 200
"""
