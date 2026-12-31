"""Các câu SQL cho API gửi thông báo từ tin nhắn AI."""

SQL_FIND_MESSAGE = """
SELECT m.id, m.session_id, m.sender, m.content, m.notified_admins, s.admin_id
FROM metalift.ai_chat_messages m
JOIN metalift.ai_chat_sessions s ON s.id = m.session_id
WHERE m.id = :message_id AND s.admin_id = :admin_id AND m.sender = 'ASSISTANT'
LIMIT 1
FOR UPDATE OF m
"""

SQL_MARK_NOTIFIED = """
UPDATE metalift.ai_chat_messages
SET notified_admins = TRUE
WHERE id = :message_id
"""
