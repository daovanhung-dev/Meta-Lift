"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_GET_MEDIA_ACCESS_1 = (
    'SELECT a.media_ref AS "mediaRef", a.content_type AS "contentType",\n'
    '          a.size_bytes AS "sizeBytes", a.owner_user_id AS '
    '"ownerUserId",\n'
    '          a.parent_type AS "parentType", a.parent_id AS "parentId"\n'
    "          FROM metalift.media_assets a WHERE a.media_ref = :media_ref\n"
    "          AND (\n"
    "            (CAST(:role AS TEXT) = 'SALE' AND (\n"
    "              a.owner_user_id = :user_id\n"
    "              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.site_workflows w\n"
    "                JOIN metalift.projects p ON p.id = w.project_id\n"
    "                WHERE w.site_id = a.parent_id AND p.sale_id = "
    ":user_id))))\n"
    "            OR (CAST(:role AS TEXT) = 'ADMIN' AND (\n"
    "              CAST(:admin_scope AS TEXT) = 'GLOBAL'\n"
    "              OR a.owner_user_id = ANY(CAST(:managed_sale_ids AS "
    "UUID[]))\n"
    "              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.site_workflows w\n"
    "                JOIN metalift.projects p ON p.id = w.project_id\n"
    "                WHERE w.site_id = a.parent_id\n"
    "                  AND p.sale_id = ANY(CAST(:managed_sale_ids AS "
    "UUID[]))))))\n"
    "            OR (CAST(:role AS TEXT) = 'TECHNICIAN' AND (\n"
    "              (a.parent_type = 'TECHNICAL_CONTACT' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.technical_contacts tc\n"
    "                WHERE tc.id = a.parent_id AND tc.technician_id = "
    ":user_id))\n"
    "              OR EXISTS (\n"
    "                SELECT 1 FROM metalift.projects p\n"
    "                JOIN metalift.technical_assignments ta ON "
    "ta.project_id = p.id\n"
    "                  AND ta.technician_id = :user_id AND ta.status = "
    "'ACTIVE'\n"
    "                WHERE (a.parent_type = 'PROJECT' AND p.id = "
    "a.parent_id)\n"
    "                   OR (a.parent_type = 'CONTRACT_SIGNING_RECORD' AND "
    "p.id = (\n"
    "                     SELECT c.project_id FROM "
    "metalift.contract_signing_records sr\n"
    "                     JOIN metalift.contracts c ON c.id = "
    "sr.contract_id\n"
    "                     WHERE sr.id = a.parent_id))\n"
    "                   OR (a.parent_type = 'LEAD' AND EXISTS (\n"
    "                     SELECT 1 FROM metalift.contracts c\n"
    "                     WHERE c.lead_id = a.parent_id AND c.project_id = "
    "p.id))\n"
    "                   OR (a.parent_type = 'LEAD_COMMUNICATION' AND "
    "EXISTS (\n"
    "                     SELECT 1 FROM metalift.lead_communications lc\n"
    "                     JOIN metalift.contracts c ON c.lead_id = "
    "lc.lead_id\n"
    "                     WHERE lc.id = a.parent_id AND c.project_id = "
    "p.id))\n"
    "              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.site_workflows w\n"
    "                WHERE w.site_id = a.parent_id AND w.technician_id = "
    ":user_id))))\n"
    "            OR (CAST(:role AS TEXT) = 'CUSTOMER' AND (\n"
    "              (a.parent_type = 'TECHNICAL_CONTACT' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.technical_contacts tc\n"
    "                WHERE tc.id = a.parent_id AND tc.customer_account_id "
    "= :user_id))\n"
    "              OR EXISTS (\n"
    "                SELECT 1 FROM metalift.projects p\n"
    "                JOIN metalift.project_customer_links pcl ON "
    "pcl.project_id = p.id\n"
    "                  AND pcl.customer_account_id = :user_id\n"
    "                WHERE (a.parent_type = 'PROJECT' AND p.id = "
    "a.parent_id)\n"
    "                   OR (a.parent_type = 'CONTRACT_SIGNING_RECORD' AND "
    "p.id = (\n"
    "                     SELECT c.project_id FROM "
    "metalift.contract_signing_records sr\n"
    "                     JOIN metalift.contracts c ON c.id = "
    "sr.contract_id\n"
    "                     WHERE sr.id = a.parent_id))\n"
    "                   OR (a.parent_type = 'LEAD' AND EXISTS (\n"
    "                     SELECT 1 FROM metalift.contracts c\n"
    "                     WHERE c.lead_id = a.parent_id AND c.project_id = "
    "p.id))\n"
    "                   OR (a.parent_type = 'LEAD_COMMUNICATION' AND "
    "EXISTS (\n"
    "                     SELECT 1 FROM metalift.lead_communications lc\n"
    "                     JOIN metalift.contracts c ON c.lead_id = "
    "lc.lead_id\n"
    "                     WHERE lc.id = a.parent_id AND c.project_id = "
    "p.id))\n"
    "              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (\n"
    "                SELECT 1 FROM metalift.site_workflows w\n"
    "                JOIN metalift.project_customer_links pcl ON "
    "pcl.project_id = w.project_id\n"
    "                WHERE w.site_id = a.parent_id AND "
    "pcl.customer_account_id = :user_id))))\n"
    "            OR EXISTS (\n"
    "              SELECT 1 FROM metalift.staff_responsibilities sr\n"
    "              WHERE sr.user_id = :user_id AND sr.revoked_at IS NULL\n"
    "                AND sr.responsibility IN (\n"
    "                  'TECHNICAL_MANAGER','ACCOUNTING','MATERIALS','MAINTE"
    "NANCE'))\n"
    "          )"
)


SQL_DOWNLOAD_MEDIA_1 = (
    "SELECT content_type, storage_key, inline_content FROM "
    "metalift.media_assets WHERE media_ref = :media_ref"
)


SQL_UPLOAD_SIGNING_PHOTO_1 = (
    "SELECT sr.id, sr.status FROM metalift.contract_signing_records sr\n"
    "               JOIN metalift.contracts c ON c.id = sr.contract_id\n"
    "               WHERE sr.id = :record_id AND c.sale_id = :sale_id FOR "
    "UPDATE OF sr"
)


SQL_UPLOAD_SIGNING_PHOTO_2 = (
    "INSERT INTO metalift.media_assets\n"
    "                   (media_ref, parent_type, parent_id, owner_user_id, "
    "content_type,\n"
    "                    size_bytes, sha256, storage_key, created_by)\n"
    "                   VALUES (:media_ref, 'CONTRACT_SIGNING_RECORD', "
    ":record_id, :sale_id,\n"
    "                           :content_type, :size_bytes, :sha256, "
    ":storage_key, :sale_id)"
)


SQL_UPLOAD_SIGNING_PHOTO_3 = (
    "INSERT INTO metalift.contract_signing_evidence\n"
    "                   (id, signing_record_id, media_ref, content_type, "
    "size_bytes,\n"
    "                    captured_at, created_by)\n"
    "                   VALUES (:photo_id, :record_id, :media_ref, "
    ":content_type, :size_bytes,\n"
    "                           :captured_at, :sale_id)\n"
    '                   RETURNING id AS "photoId", signing_record_id AS '
    '"recordId",\n'
    '                     media_ref AS "mediaRef", content_type AS '
    '"contentType",\n'
    '                     size_bytes AS "sizeBytes", captured_at AS '
    '"capturedAt",\n'
    '                     uploaded_at AS "uploadedAt"'
)


SQL_UPLOAD_WORKFLOW_EVIDENCE_1 = (
    "SELECT w.project_id,p.sale_id,p.customer_id,w.technician_id\n"
    "           FROM metalift.site_workflows w JOIN metalift.projects p ON "
    "p.id=w.project_id\n"
    "           WHERE w.site_id=:site AND (\n"
    "             (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS "
    "TEXT)='GLOBAL')\n"
    "             OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)\n"
    "             OR (CAST(:role AS TEXT)='TECHNICIAN' AND "
    "w.technician_id=:actor)\n"
    "             OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (\n"
    "               SELECT 1 FROM metalift.project_customer_links pcl\n"
    "               WHERE pcl.project_id=p.id AND "
    "pcl.customer_account_id=:actor))\n"
    "             OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities "
    "sr\n"
    "               WHERE sr.user_id=:actor AND sr.revoked_at IS NULL))"
)


SQL_UPLOAD_WORKFLOW_EVIDENCE_2 = (
    "INSERT INTO metalift.media_assets\n"
    "               (media_ref,parent_type,parent_id,owner_user_id,content_"
    "type,size_bytes,sha256,\n"
    "                storage_key,created_by)\n"
    "               VALUES "
    "(:ref,'SITE_WORKFLOW',:site,:actor,:type,:size,:sha,:storage,:actor)"
)


SQL_UPLOAD_WORKFLOW_EVIDENCE_3 = (
    "INSERT INTO metalift.site_workflow_evidence\n"
    "               (media_ref,site_id,evidence_type,uploaded_by)\n"
    "               VALUES (:ref,:site,:type,:actor)\n"
    '               RETURNING media_ref AS "mediaRef",site_id AS "siteId",\n'
    '                 evidence_type AS "evidenceType",\n'
    '                 uploaded_at AS "uploadedAt" '
)
