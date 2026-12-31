"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_EVIDENCE_01 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
               WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                 AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

SELECT_SITE_WORKFLOW_FORMS_02 = """SELECT max(version) AS version FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence"""

SELECT_SITE_WORKFLOW_FORMS_03 = """SELECT payload FROM metalift.site_workflow_forms
               WHERE site_id=:site AND form_code='BM-09' AND sequence_number=:sequence
               ORDER BY version DESC LIMIT 1"""

SELECT_SITE_WORKFLOW_EVIDENCE_04 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
               WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                 AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

UPDATE_SITE_WORKFLOWS_05 = """UPDATE metalift.site_workflows SET production_approved_at=NULL,
            production_approved_by=NULL WHERE site_id=:site"""

SELECT_SITE_WORKFLOW_FORMS_06 = """SELECT id,version,status FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND version=:version FOR UPDATE"""

INSERT_SITE_WORKFLOW_FORMS_07 = """INSERT INTO metalift.site_workflow_forms
               (site_id,form_code,sequence_number,version,status,payload,submitted_by,submitted_at)
               VALUES (:site,:code,:sequence,:version,:status,CAST(:payload AS jsonb),
                       CASE WHEN :submitted THEN :actor END,
                       CASE WHEN :submitted THEN clock_timestamp() END)
               RETURNING id AS "formId",form_code AS "formCode",sequence_number AS "sequenceNumber",
                         version,status,payload,submitted_at AS "submittedAt" """

UPDATE_SITE_WORKFLOW_FORMS_08 = """UPDATE metalift.site_workflow_forms SET status=:status,
               payload=CAST(:payload AS jsonb),submitted_by=CASE WHEN :submitted
                   THEN :actor ELSE NULL END,
               submitted_at=CASE WHEN :submitted THEN clock_timestamp() ELSE NULL END,
               decided_by=NULL,decided_at=NULL,decision_reason=NULL,updated_at=clock_timestamp()
               WHERE id=:id RETURNING id AS "formId",form_code AS "formCode",
                 sequence_number AS "sequenceNumber",version,status,payload,
                 submitted_at AS "submittedAt" """

UPDATE_SITE_WORKFLOWS_09 = """UPDATE metalift.site_workflows SET
               house_type=COALESCE(:house,house_type),
               elevator_type=COALESCE(:elevator,elevator_type),
               floor_count=COALESCE(:floors,floor_count),updated_at=clock_timestamp()
               WHERE site_id=:site"""
