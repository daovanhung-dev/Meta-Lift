"""Các câu SQL phục vụ API."""

VIEW_CREATE_LEAD_1 = "SELECT pg_advisory_xact_lock(hashtext(:phone))"


VIEW_CREATE_LEAD_2 = (
    "SELECT id FROM metalift.leads\n"
    "               WHERE phone = :phone\n"
    "               LIMIT 1 FOR UPDATE"
)


VIEW_CREATE_LEAD_3 = (
    "INSERT INTO metalift.leads\n"
    "               (sale_id, phone, full_name, age, address, objective, "
    "initial_potential)\n"
    "               VALUES (:sale_id, :phone, :full_name, :age, :address, "
    ":objective, :potential)\n"
    '               RETURNING id AS "leadId", sale_id AS "saleId", phone, '
    'full_name AS "fullName",\n'
    "                         age, address, objective, initial_potential "
    'AS "initialPotential",\n'
    '                         created_at AS "createdAt", updated_at AS '
    '"updatedAt"'
)
