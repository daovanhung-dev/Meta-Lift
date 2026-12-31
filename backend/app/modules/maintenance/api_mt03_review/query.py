"""Các câu SQL của API bảo trì."""

SQL_01 = """UPDATE metalift.service_checkins SET status=:status,reviewed_by=:actor,
        reviewed_at=now() WHERE schedule_id=:id AND status='PENDING' AND photo IS NOT NULL
        RETURNING schedule_id"""
