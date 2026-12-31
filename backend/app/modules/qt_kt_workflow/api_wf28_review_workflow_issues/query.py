"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_ISSUES_01 = """
SELECT id,status,resolution_owner,due_date FROM metalift.site_workflow_issues
        WHERE site_id=:site ORDER BY created_at,id"""
