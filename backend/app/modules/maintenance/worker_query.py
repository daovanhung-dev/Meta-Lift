"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_PUBLISH_1 = "SELECT pg_advisory_xact_lock(hashtext('metalift.notices'))"


SQL_PUBLISH_2 = (
    "INSERT INTO metalift.service_reminder_outbox\n"
    "        (schedule_id,recipient_user_id,scheduled_date)\n"
    "        SELECT id,technician_id,:day FROM metalift.service_schedules\n"
    "        WHERE status='SCHEDULED' AND scheduled_at<=:day AND "
    "technician_id IS NOT NULL\n"
    "        ON CONFLICT DO NOTHING"
)


SQL_PUBLISH_3 = (
    "WITH sent AS (\n"
    "        UPDATE metalift.service_reminder_outbox o SET "
    "status='SENT',sent_at=:now\n"
    "        FROM metalift.service_schedules s WHERE s.id=o.schedule_id "
    "AND s.status='SCHEDULED'\n"
    "        AND o.status='PENDING' AND o.scheduled_date=:day AND "
    "o.recipient_user_id=s.technician_id\n"
    "        RETURNING o.recipient_user_id,s.id,s.scheduled_at,s.created_by"
    ")\n"
    "        INSERT INTO metalift.engineer_notifications\n"
    "        (recipient_technician_id,kind,message,reference_type,reference"
    "_id,sent_at)\n"
    "        SELECT recipient_user_id,'SERVICE_REMINDER',\n"
    "        CASE WHEN scheduled_at<:day THEN 'Lịch bảo trì quá hạn. Hãy "
    "đến công trình.'\n"
    "             WHEN scheduled_at=:day THEN 'Hôm nay đến hạn bảo trì. "
    "Hãy check-in tại công trình.'\n"
    "             ELSE 'Sắp đến lịch bảo trì ngày "
    "'||to_char(scheduled_at,'DD/MM/YYYY') END,\n"
    "        'SERVICE_SCHEDULE',id,:now FROM sent"
)


SQL_PUBLISH_4 = (
    "INSERT INTO metalift.admin_notifications\n"
    "        (recipient_admin_id,kind,message,related_entity_type,related_e"
    "ntity_id,created_at)\n"
    "        SELECT a.id,'SERVICE_OVERDUE','Lịch bảo trì đã quá hạn. Hãy "
    "kiểm tra phân công.',\n"
    "               'SERVICE_SCHEDULE',s.id,:now\n"
    "        FROM metalift.service_schedules s CROSS JOIN "
    "metalift.user_accounts a\n"
    "        WHERE s.status='SCHEDULED' AND s.scheduled_at<:day\n"
    "        AND a.role='ADMIN' AND a.admin_scope='GLOBAL' AND a.is_active\n"
    "        AND NOT EXISTS (SELECT 1 FROM metalift.admin_notifications n "
    "WHERE n.kind='SERVICE_OVERDUE'\n"
    "         AND n.recipient_admin_id=a.id AND n.related_entity_id=s.id\n"
    "         AND timezone('Asia/Ho_Chi_Minh',n.created_at)::date=:day)"
)


SQL_PUBLISH_5 = (
    "WITH sent AS (\n"
    "        UPDATE metalift.reminder_outbox o SET "
    "status='SENT',sent_at=:now\n"
    "        FROM metalift.reminder_series r JOIN metalift.visit_schedules "
    "v ON v.id=r.schedule_id\n"
    "        WHERE r.id=o.series_id AND r.status='ACTIVE' AND "
    "v.status='SCHEDULED'\n"
    "        AND o.status='PENDING' AND o.scheduled_date=:day\n"
    "        AND NOT EXISTS (SELECT 1 FROM metalift.site_visits WHERE "
    "schedule_id=v.id)\n"
    "        RETURNING o.recipient_user_id,v.id)\n"
    "        INSERT INTO metalift.engineer_notifications\n"
    "        (recipient_technician_id,kind,message,reference_type,reference"
    "_id,sent_at)\n"
    "        SELECT recipient_user_id,'VISIT_REMINDER','Sắp đến lịch kiểm "
    "tra công trình.',\n"
    "        'VISIT_SCHEDULE',id,:now FROM sent"
)


SQL_PUBLISH_FOLLOW_UPS_1 = "SELECT pg_advisory_xact_lock(hashtext('metalift.followups'))"


SQL_PUBLISH_FOLLOW_UPS_2 = (
    "WITH sent AS (\n"
    "        UPDATE metalift.lead_follow_ups SET notified_at=:now WHERE "
    "status='SCHEDULED'\n"
    "        AND notified_at IS NULL AND scheduled_at<=:now RETURNING "
    "sale_id,lead_id)\n"
    "        INSERT INTO metalift.sale_notifications\n"
    "        (recipient_sale_id,kind,message,reference_type,reference_id,se"
    "nt_at)\n"
    "        SELECT sale_id,'FOLLOW_UP','Đến giờ chăm sóc khách "
    "hàng.','LEAD',lead_id,:now FROM sent"
)


SQL_EVALUATE_1 = (
    "SELECT string_agg(body, E'\n"
    "' ORDER BY id) AS text FROM\n"
    "        (SELECT body,id FROM metalift.chat_messages WHERE "
    "lead_id=:lead_id\n"
    "        AND (sender_id=:sale_id OR recipient_id=:sale_id)\n"
    "        AND (sender_id IS NULL OR recipient_id IS NULL OR EXISTS "
    "(SELECT 1 FROM metalift.customers\n"
    "        WHERE source_lead_id=:lead_id AND customer_account_id "
    "IN(sender_id,recipient_id)))\n"
    "        ORDER BY id DESC LIMIT 8) messages"
)


SQL_EVALUATE_2 = (
    "WITH evaluation AS (\n"
    "        INSERT INTO metalift.care_evaluations(sale_id,lead_id,\n"
    "            communication_id,score,max_score,passed,criteria)\n"
    "        VALUES (:sale_id,:lead_id,:communication_id,:score,100,:score>"
    "=80,CAST(:criteria AS jsonb))\n"
    "        RETURNING id), insight AS (\n"
    "        INSERT INTO metalift.customer_insights(lead_id,communication_i"
    "d,potential,sentiment,\n"
    "        approach_advice,evidence_refs) VALUES "
    "(:lead_id,:communication_id,:potential,:sentiment,\n"
    "        :advice,CAST(:refs AS jsonb)) RETURNING id)\n"
    "        UPDATE metalift.sale_analysis_operations SET "
    "status='SUCCEEDED',completed_at=now(),\n"
    "        evaluation_id=evaluation.id,insight_id=insight.id FROM "
    "evaluation,insight\n"
    "        WHERE sale_analysis_operations.id=:operation_id RETURNING "
    "sale_analysis_operations.id"
)


SQL_EVALUATE_3 = (
    "UPDATE metalift.lead_communications SET analysis_status='SUCCEEDED'\n"
    "        WHERE id=:communication_id"
)


SQL_EVALUATE_4 = (
    "UPDATE metalift.sale_analysis_outbox SET "
    "status='PUBLISHED',published_at=now()\n"
    "        WHERE operation_id=:operation_id"
)


SQL_EVALUATE_5 = (
    "INSERT INTO metalift.sale_notifications\n"
    "        (recipient_sale_id,kind,message,reference_type,reference_id)\n"
    "        VALUES (:sale_id,'CARE_INSIGHT',:advice,'CONVERSATION',:commun"
    "ication_id)"
)


SQL_EVALUATE_6 = (
    "WITH finding AS (\n"
    "            INSERT INTO "
    "metalift.ai_review_findings(summary,subject_type,\n"
    "            subject_id,requires_instruction)\n"
    "            VALUES (:advice,'SALE',:sale_id,true) RETURNING id), "
    "question AS (\n"
    "            INSERT INTO "
    "metalift.ai_instruction_requests(finding_id,question)\n"
    "            SELECT id,'Dạ thưa Sếp, em phát hiện phiên chăm sóc cần cải "
    "thiện ạ. Sếp muốn em nhắn hướng dẫn Sale chăm sóc khách hàng này như "
    "thế nào ạ?' FROM finding RETURNING id)\n"
    "            INSERT INTO metalift.admin_notifications\n"
    "            (recipient_admin_id,kind,message,related_entity_type,relat"
    "ed_entity_id)\n"
    "            SELECT a.id,'AI_INSTRUCTION_REQUEST','Dạ thưa Sếp, có nội "
    "dung chăm sóc khách hàng cần Sếp xem qua và cho chỉ thị ạ.',\n"
    "            'AI_INSTRUCTION_REQUEST',q.id FROM question q CROSS JOIN "
    "metalift.user_accounts a\n"
    "            WHERE a.role='ADMIN' AND a.admin_scope='GLOBAL' AND "
    "a.is_active"
)


SQL_PROCESS_1 = (
    "SELECT o.operation_id,o.attempt_count,c.id AS communication_id,\n"
    "        c.content_text,c.sale_id,c.lead_id FROM "
    "metalift.sale_analysis_outbox o\n"
    "        JOIN metalift.sale_analysis_operations a ON "
    "a.id=o.operation_id\n"
    "        JOIN metalift.lead_communications c ON "
    "c.id=a.communication_id\n"
    "        WHERE o.status='PENDING' AND o.next_attempt_at<=now()\n"
    "        ORDER BY o.created_at LIMIT 1 FOR UPDATE OF o SKIP LOCKED"
)


SQL_PROCESS_2 = (
    "UPDATE metalift.sale_analysis_outbox SET "
    "attempt_count=attempt_count+1,\n"
    "            next_attempt_at=now()+interval '1 minute',\n"
    "            status=CASE WHEN attempt_count>=2 THEN 'FAILED' ELSE "
    "'PENDING' END\n"
    "            WHERE operation_id=:operation_id AND status='PENDING'"
)


SQL_PROCESS_3 = (
    "UPDATE metalift.sale_analysis_operations SET status='FAILED',\n"
    "            failure_code='ANALYSIS_FAILED',completed_at=now() WHERE "
    "id=:operation_id\n"
    "            AND EXISTS (SELECT 1 FROM metalift.sale_analysis_outbox "
    "WHERE operation_id=:operation_id\n"
    "            AND status='FAILED')"
)


SQL_PROCESS_4 = (
    "UPDATE metalift.lead_communications SET analysis_status='FAILED'\n"
    "            WHERE id=:communication_id AND EXISTS (SELECT 1 FROM "
    "metalift.sale_analysis_operations\n"
    "            WHERE id=:operation_id AND status='FAILED')"
)


SQL_INSTRUCTIONS_1 = (
    "WITH done AS (\n"
    "        UPDATE metalift.ai_instruction_outbox o SET "
    "status='ACKNOWLEDGED',acknowledged_at=now()\n"
    "        FROM metalift.admin_instructions i \n"
    "            JOIN metalift.ai_instruction_requests r ON "
    "r.id=i.request_id\n"
    "        JOIN metalift.ai_review_findings f ON f.id=r.finding_id\n"
    "        WHERE o.instruction_id=i.id AND o.status='PENDING' AND "
    "f.subject_type='SALE'\n"
    "        AND EXISTS(SELECT 1 FROM metalift.user_accounts \n"
    "            WHERE id=f.subject_id AND role='SALE' AND is_active)\n"
    "        RETURNING i.id,i.content,f.subject_id), notice AS (\n"
    "        INSERT INTO metalift.sale_notifications(recipient_sale_id,kind"
    ",message)\n"
    "        SELECT subject_id,'CARE_INSIGHT',content FROM done)\n"
    "        UPDATE metalift.ai_instruction_executions e SET "
    "status='SUCCEEDED',started_at=now(),\n"
    "        finished_at=now(),attempt_count=attempt_count+1,result_summary"
    "='Đã gửi hướng dẫn cho Sale.'\n"
    "        FROM done WHERE e.instruction_id=done.id"
)
