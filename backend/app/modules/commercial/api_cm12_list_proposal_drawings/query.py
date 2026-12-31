"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = (
    """SELECT id FROM metalift.lift_proposals WHERE id=:id AND sale_id=:sale"""
)

SELECT_COMMERCIAL_DOCUMENTS_02 = """SELECT id,version,status,error_code AS "errorCode",
                  created_at AS "createdAt",completed_at AS "completedAt"
           FROM metalift.commercial_documents
           WHERE parent_type='PROPOSAL' AND parent_id=:id AND document_type='DRAWING'
           ORDER BY version DESC"""
