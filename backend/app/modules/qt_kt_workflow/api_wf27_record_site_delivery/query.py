"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_DELIVERIES_01 = """SELECT id FROM metalift.site_workflow_deliveries
           WHERE site_id=:site AND delivery_type=:type AND sequence_number=:sequence"""

INSERT_SITE_WORKFLOW_DELIVERIES_02 = """INSERT INTO metalift.site_workflow_deliveries
           (site_id,delivery_type,sequence_number,arrived_at,recorded_by,evidence_refs)
           VALUES (:site,:type,:sequence,:arrived,:actor,CAST(:evidence AS jsonb))
           RETURNING id,delivery_type AS "deliveryType",sequence_number AS "sequenceNumber",
             arrived_at AS "arrivedAt",evidence_refs AS "evidenceRefs" """

UPDATE_SITE_WORKFLOWS_03 = """
UPDATE metalift.site_workflows SET {column}=COALESCE({column},:arrived),
                updated_at=clock_timestamp() WHERE site_id=:site"""
