"""Các câu SQL của API bảo trì."""

SQL_01 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL"""

SQL_02 = """SELECT ss.site_id,ss.scheduled_at,ss.status,w.current_step,
                  w.legacy_review_required,w.elevator_type
           FROM metalift.service_schedules ss
           JOIN metalift.site_workflows w ON w.site_id=ss.site_id
           WHERE ss.id=:id AND ss.technician_id=:actor AND ss.service_kind='MAINTENANCE'
           FOR UPDATE OF ss,w"""

SQL_03 = """SELECT status FROM metalift.service_checkins
           WHERE schedule_id=:id AND technician_id=:actor"""

SQL_04 = """SELECT items FROM metalift.service_maintenance_templates
           WHERE id=:id AND elevator_type=:type AND status='ACTIVE'"""

SQL_05 = """SELECT media_ref AS "mediaRef",evidence_type AS "evidenceType"
           FROM metalift.site_workflow_evidence
           WHERE site_id=:site AND media_ref=ANY(CAST(:refs AS text[]))"""

SQL_06 = """UPDATE metalift.service_schedules SET status='COMPLETED',completed_at=:performed
           WHERE id=:id AND technician_id=:actor AND status='SCHEDULED'
           RETURNING site_id"""

SQL_07 = """INSERT INTO metalift.service_records
           (schedule_id,technician_id,performed_at,notes,checklist,evidence_refs,
            completion_status,template_id,homeowner_name,homeowner_signature_ref,
            technician_signature_ref,photos,next_scheduled_at)
           VALUES (:id,:actor,:performed,:notes,CAST(:checklist AS jsonb),CAST(:evidence AS jsonb),
             'COMPLETED',:template,:homeowner,:homeowner_signature,:technician_signature,
             CAST(:photos AS jsonb),:next_date)"""

SQL_08 = """UPDATE metalift.service_schedules SET next_schedule_id=:next WHERE id=:id"""

SQL_09 = """INSERT INTO metalift.service_schedule_change_history
               (schedule_id,previous_date,new_date,reason,changed_by)
               VALUES (:id,:previous,:next,:reason,:actor)"""

SQL_10 = """SELECT COALESCE(max(sequence_number),0)+1 AS sequence
           FROM metalift.site_workflow_forms WHERE site_id=:site AND form_code='BM-11'"""

SQL_11 = """INSERT INTO metalift.site_workflow_forms
           (site_id,form_code,sequence_number,version,status,payload,submitted_by,submitted_at)
           VALUES (:site,'BM-11',:sequence,1,'SUBMITTED',CAST(:payload AS jsonb),:actor,
                   clock_timestamp())
           RETURNING id"""

SQL_12 = """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=COALESCE(completed_at,:performed),completed_by=COALESCE(completed_by,:actor),
           updated_at=clock_timestamp() WHERE site_id=:site AND step_number=16"""

SQL_13 = """INSERT INTO metalift.site_workflow_events
           (site_id,actor_id,event_type,step_number,entity_id,details)
           VALUES (:site,:actor,'STEP_COMPLETED',16,:form,CAST(:details AS jsonb))"""
