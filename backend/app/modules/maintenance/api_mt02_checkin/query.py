"""Các câu SQL của API bảo trì."""

SQL_01 = """INSERT INTO metalift.service_checkins
        (schedule_id,technician_id,latitude,longitude,accuracy,distance,reason,photo,status)
        VALUES (:id,:tech,:lat,:lon,:accuracy,:distance,:reason,:image,:status)
        ON CONFLICT(schedule_id) DO UPDATE SET latitude=:lat,longitude=:lon,accuracy=:accuracy,
        distance=:distance,reason=:reason,photo=:image,status=:status,checked_at=now(),
        reviewed_at=NULL,reviewed_by=NULL WHERE service_checkins.status='REJECTED'
        RETURNING schedule_id"""
