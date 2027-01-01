"""Các câu SQL cập nhật phiên chat AI thuộc sở hữu của Admin."""

SQL_UPDATE_SESSION = """
UPDATE metalift.ai_chat_sessions
SET title = COALESCE(:title, title),
    is_pinned = COALESCE(:is_pinned, is_pinned),
    updated_at = CASE WHEN :title IS NOT NULL THEN clock_timestamp() ELSE updated_at END
WHERE id = :session_id AND admin_id = :admin_id
RETURNING id AS "sessionId",
          title,
          is_pinned AS "isPinned",
          created_at AS "createdAt",
          updated_at AS "updatedAt"
"""
