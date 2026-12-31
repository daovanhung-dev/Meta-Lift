"""Các câu SQL dùng chung của quy trình kỹ thuật."""

HAS_RESPONSIBILITY_1 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility=:responsibility AND revoked_at IS NULL"""

LOAD_WORKFLOW_1 = """SELECT w.site_id AS "siteId", w.project_id AS "projectId",
                   w.current_step AS "currentStep", w.house_type AS "houseType",
                   w.elevator_type AS "elevatorType", w.floor_count AS "floorCount",
                   w.technician_id AS "technicianId",
                   w.legacy_review_required AS "legacyReviewRequired",
                   w.review_completed_at AS "reviewCompletedAt",
                   w.pit_concrete_completed_at AS "pitConcreteCompletedAt",
                   w.construction_started_at AS "constructionStartedAt",
                   w.frame_arrived_at AS "frameArrivedAt",
                   w.elevator_arrived_at AS "elevatorArrivedAt",
                   w.production_approved_at AS "productionApprovedAt",
                   w.inspection_passed_at AS "inspectionPassedAt",
                   w.handed_over_at AS "handedOverAt",
                   w.service_accepted_at AS "serviceAcceptedAt",
                   w.address_confirmed_at AS "addressConfirmedAt",
                   w.verified_address AS "verifiedAddress",
                   w.planned_measurement_floors AS "plannedMeasurementFloors",
                   w.measurement_plan_approved_by AS "measurementPlanApprovedBy",
                   w.measurement_plan_approved_at AS "measurementPlanApprovedAt",
                   w.maintenance_accepted_at AS "maintenanceAcceptedAt",
                   s.address AS "siteAddress", p.sale_id AS "saleId", p.customer_id AS "customerId",
                   c.id AS "contractId", c.total_amount AS "totalAmount",
                   EXISTS (SELECT 1 FROM metalift.project_customer_links pcl
                           WHERE pcl.project_id=p.id
                             AND pcl.customer_account_id=:principal_id) AS "customerAccess"
            FROM metalift.site_workflows w
            JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
            JOIN metalift.projects p ON p.id=w.project_id
            LEFT JOIN LATERAL (
                SELECT c.id,c.total_amount FROM metalift.contracts c
                LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
                WHERE c.project_id=p.id AND c.status='SIGNED'
                ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1
            ) c ON TRUE
            WHERE w.site_id=:site_id{suffix}"""

RECORD_EVENT_1 = """INSERT INTO metalift.site_workflow_events
           (site_id,actor_id,event_type,step_number,entity_id,details)
           VALUES (:site,:actor,:event,:step,:entity,CAST(:details AS jsonb))"""

FORM_1 = """SELECT id,payload,status,version FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND status=ANY(CAST(:statuses AS text[]))
           ORDER BY version DESC LIMIT 1"""

HAS_CUSTOMER_NOTICE_1 = """SELECT id FROM metalift.site_workflow_notices
               WHERE site_id=:site AND step_number=:step AND sequence_number=:sequence
                 AND recipient_group='CUSTOMER' AND jsonb_array_length(evidence_refs)>0
               LIMIT 1"""

REQUIRE_SITE_EVIDENCE_1 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
        WHERE site_id=:site AND evidence_type=:kind AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

HAS_DELIVERY_1 = """SELECT id FROM metalift.site_workflow_deliveries
               WHERE site_id=:site AND delivery_type=:type LIMIT 1"""

HAS_SENT_TASK_1 = """SELECT id FROM metalift.site_workflow_tasks
               WHERE site_id=:site AND task_type=:type AND step_number=:step
                 AND CAST(installment AS TEXT) IS NOT DISTINCT FROM CAST(:installment AS TEXT)
                 AND status='SENT' AND jsonb_array_length(evidence_refs)>0
               LIMIT 1"""

SKIP_STEP_1 = """
UPDATE metalift.site_workflow_steps SET status='SKIPPED',completed_at=clock_timestamp(),
           completed_by=:actor,reason=:reason,updated_at=clock_timestamp()
           WHERE site_id=:site AND step_number=:step AND status NOT IN ('COMPLETED','SKIPPED')"""

CONFIRMED_PAYMENT_TOTAL_1 = """
SELECT COALESCE(sum(r.amount),0) AS total FROM metalift.contract_payment_receipts r
           WHERE r.contract_id=:contract AND r.installment=ANY(CAST(:installments AS text[]))
             AND r.confirmed_at IS NOT NULL"""

INSTALLMENT_DUE_1 = """SELECT COALESCE(sum(amount),0) AS amount,
                  COALESCE(sum(amount) FILTER (WHERE installment='DEPOSIT'),0) AS deposit
           FROM metalift.contract_payment_receipts WHERE contract_id=:contract"""

RECORD_PAYMENT_EVENT_1 = """SELECT id FROM metalift.sites WHERE project_id=:project"""
