"""Các câu truy vấn chi tiết lịch khảo sát."""

from app.modules.admin.api_ad41_list_visit_schedules.query import SQL_DETAIL as SQL_DETAIL
from app.modules.admin.api_ad41_list_visit_schedules.query import SQL_RELATED as SQL_RELATED
from app.modules.admin.api_ad41_list_visit_schedules.query import SQL_REMINDERS as SQL_REMINDERS
from app.modules.admin.api_ad41_list_visit_schedules.query import SQL_VISIT as SQL_VISIT

__all__ = ["SQL_DETAIL", "SQL_RELATED", "SQL_REMINDERS", "SQL_VISIT"]
