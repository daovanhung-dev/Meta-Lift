"""View helpers cho các API Sale chỉ đọc dữ liệu nguồn đã lưu."""

from datetime import UTC, datetime, timedelta
from typing import Annotated, Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.sale.shared import _audit_sale_read, _list_response, _owner_details


# Tải session Sale đang hoạt động để dựng quyền phía client.
def get_sale_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        'SELECT id AS "userId", display_name AS "displayName" '
        "FROM metalift.user_accounts WHERE id = :user_id AND role = 'SALE' AND is_active",
        {"user_id": principal.user_id},
    )
    if row is None:
        return success_response(data=None, settings=settings)
    return success_response(
        data={**row, "role": "SALE", "permissions": ["leads:read", "leads:write"]},
        settings=settings,
    )


# Tổng hợp lead, hợp đồng, lịch ký, hỗ trợ bàn giao và notification của Sale hiện tại.
def get_sale_overview(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings = request.app.state.settings
    as_of = datetime.now(UTC)
    counts = (
        query_one(
            db,
            """WITH lead_potential AS (
             SELECT l.id, coalesce(ci.potential, 'UNKNOWN') AS potential
             FROM metalift.leads l
             LEFT JOIN LATERAL (
                 SELECT potential FROM metalift.customer_insights
                 WHERE lead_id = l.id ORDER BY analyzed_at DESC, id DESC LIMIT 1
             ) ci ON TRUE WHERE l.sale_id = :sale_id
           )
           SELECT count(*) AS total,
             count(*) FILTER (WHERE potential = 'HOT') AS \"HOT\",
             count(*) FILTER (WHERE potential = 'WARM') AS \"WARM\",
             count(*) FILTER (WHERE potential = 'COOL') AS \"COOL\",
             count(*) FILTER (WHERE potential = 'COLD') AS \"COLD\",
             count(*) FILTER (WHERE potential = 'UNKNOWN') AS \"UNKNOWN\",
             count(*) FILTER (WHERE potential = 'NOT_INTERESTED') AS \"NOT_INTERESTED\"
           FROM lead_potential""",
            {"sale_id": principal.user_id},
        )
        or {}
    )
    business_zone = ZoneInfo(settings.constants.business_timezone)
    local_as_of = as_of.astimezone(business_zone)
    next_week = local_as_of.date() + timedelta(days=7)
    week_end = datetime.combine(next_week + timedelta(days=1), datetime.min.time(), business_zone)
    related = (
        query_one(
            db,
            """SELECT
             (SELECT count(*) FROM metalift.contract_creation_requests
               WHERE sale_id = :sale_id AND status = 'PENDING') AS \"pendingContractRequests\",
             (SELECT count(*) FROM metalift.contract_creation_requests
               WHERE sale_id = :sale_id AND status = 'NEEDS_INFO') AS \"needsInfoContractRequests\",
             (SELECT count(*) FROM metalift.contract_signing_records sr
               JOIN metalift.contracts c ON c.id = sr.contract_id
               WHERE c.sale_id = :sale_id AND sr.status = 'SCHEDULED'
                 AND sr.planned_date >= :today AND sr.planned_date < :week_end)
               AS \"upcomingSigningRecords\",
             (SELECT count(*) FROM metalift.handover_supports hs
               JOIN metalift.projects p ON p.id = hs.project_id
               WHERE p.sale_id = :sale_id AND hs.status = 'OPEN') AS \"openHandoverSupports\",
             (SELECT count(*) FROM metalift.sale_notifications
               WHERE recipient_sale_id = :sale_id AND read_at IS NULL)
               AS \"unreadNotifications\"""",
            {
                "sale_id": principal.user_id,
                "today": local_as_of.date(),
                "week_end": week_end.date(),
            },
        )
        or {}
    )
    return success_response(
        data={"leadCounts": counts, **related, "asOf": as_of}, settings=settings
    )


# Liệt kê lead thuộc Sale theo tiềm năng, hoạt động và chuỗi tìm kiếm.
def list_sale_leads(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    potential: Literal["HOT", "WARM", "COOL", "COLD", "UNKNOWN", "NOT_INTERESTED"] | None = None,
    last_activity_from: Annotated[datetime | None, Query(alias="lastActivityFrom")] = None,
    last_activity_to: Annotated[datetime | None, Query(alias="lastActivityTo")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(last_activity_from, last_activity_to):
        return _range_error(settings)
    params: dict[str, object] = {
        "sale_id": principal.user_id,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "potential": potential,
        "from_at": last_activity_from,
        "to_at": last_activity_to,
    }
    source = """FROM metalift.leads l
      LEFT JOIN LATERAL (SELECT ci.potential, ci.analyzed_at FROM metalift.customer_insights ci
        WHERE ci.lead_id = l.id ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT 1) insight ON TRUE
      LEFT JOIN LATERAL (SELECT max(c.occurred_at) AS last_at
        FROM metalift.lead_communications c WHERE c.lead_id = l.id) activity ON TRUE
      WHERE l.sale_id = :sale_id
        AND (CAST(:q AS TEXT) IS NULL OR l.full_name ILIKE :q OR l.phone ILIKE :q
             OR l.address ILIKE :q)
        AND (CAST(:potential AS TEXT) IS NULL
             OR coalesce(insight.potential, 'UNKNOWN') = :potential)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL
             OR coalesce(activity.last_at, l.created_at) >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL
             OR coalesce(activity.last_at, l.created_at) <= :to_at)"""
    rows_sql = (
        """SELECT l.id AS \"leadId\", l.phone, l.full_name AS \"fullName\", l.age,
      l.address, l.objective, l.initial_potential AS \"initialPotential\",
      l.care_status AS \"careStatus\",
      insight.potential AS \"latestPotential\", coalesce(activity.last_at, l.created_at)
        AS \"lastActivityAt\" """
        + source
        + " ORDER BY coalesce(activity.last_at, l.created_at) DESC, "
    )
    rows_sql += "l.id DESC LIMIT :limit OFFSET :offset"
    rows, meta = _list_response(
        db,
        rows_sql=rows_sql,
        count_sql="SELECT count(*) AS total " + source,
        params=params,
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Xem chi tiết Lead cùng latest insight trong phạm vi Sale hiện tại.
def get_sale_lead(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT l.id AS \"leadId\", l.sale_id AS \"saleId\", l.phone, l.full_name AS \"fullName\",
          l.age, l.address, l.objective, l.initial_potential AS \"initialPotential\",
          l.care_status AS \"careStatus\",
          ci.potential AS \"latestPotential\", l.created_at AS \"createdAt\",
          l.updated_at AS \"updatedAt\", activity.last_at AS \"lastConversationAt\",
          activity.last_at AS \"lastActivityAt\",
          CASE WHEN ci.id IS NULL THEN NULL ELSE jsonb_build_object(
            'insightId', ci.id, 'conversationId', ci.communication_id, 'potential', ci.potential,
            'sentiment', ci.sentiment, 'analyzedAt', ci.analyzed_at) END AS \"latestInsight\"
          FROM metalift.leads l
          LEFT JOIN LATERAL (SELECT id, communication_id, potential, sentiment, analyzed_at
            FROM metalift.customer_insights WHERE lead_id = l.id
            ORDER BY analyzed_at DESC, id DESC LIMIT 1) ci ON TRUE
          LEFT JOIN LATERAL (SELECT max(occurred_at) AS last_at
            FROM metalift.lead_communications WHERE lead_id = l.id) activity ON TRUE
          WHERE l.id = :lead_id AND l.sale_id = :sale_id""",
        {"lead_id": lead_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    _audit_sale_read(db, principal.user_id, "SALE_LEAD_DETAIL_READ", "LEAD", lead_id)
    db.commit()
    return success_response(data=row, settings=settings)


# Liệt kê các cuộc gọi và tin nhắn của một Lead thuộc Sale hiện tại.
def list_sale_conversations(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal["CALL", "MESSAGE"] | None = None,
    channel: Literal["PHONE", "SMS", "ZALO", "IN_APP_CALL"] | None = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    if (
        query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        is None
    ):
        return _not_found(settings)
    source = """FROM metalift.lead_communications c WHERE c.lead_id = :lead_id
      AND c.sale_id = :sale_id AND (CAST(:kind AS TEXT) IS NULL OR c.kind = :kind)
      AND (CAST(:channel AS TEXT) IS NULL OR c.channel = :channel)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at <= :to_at)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT c.id AS \"conversationId\", c.lead_id AS \"leadId\",
          c.sale_id AS \"saleId\",
          c.kind, c.channel, c.occurred_at AS \"occurredAt\",
          left(coalesce(c.content_text, c.transcript_text), 240) AS \"contentPreview\",
          c.content_ref AS \"contentRef\", c.recording_ref AS \"audioRef\",
          c.analysis_status AS \"analysisStatus\", c.created_at AS \"createdAt\" """
        + source
        + " ORDER BY c.occurred_at DESC, c.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "lead_id": lead_id,
            "sale_id": principal.user_id,
            "kind": kind,
            "channel": channel,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Đọc hội thoại đầy đủ sau khi xác nhận Lead cha thuộc Sale.
def get_sale_conversation(
    conversation_id: Annotated[UUID, Path(alias="conversationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT c.id AS \"conversationId\", c.lead_id AS \"leadId\", c.sale_id AS \"saleId\",
          c.kind, c.channel, c.occurred_at AS \"occurredAt\", c.content_text AS \"contentText\",
          left(coalesce(c.content_text, c.transcript_text), 240) AS \"contentPreview\",
          c.content_ref AS \"contentRef\", c.recording_ref AS \"audioRef\",
          c.analysis_status AS \"analysisStatus\", c.consent_captured AS \"consentCaptured\",
          c.consented_at AS \"consentedAt\", c.created_at AS \"createdAt\"
          FROM metalift.lead_communications c JOIN metalift.leads l ON l.id = c.lead_id
          WHERE c.id = :conversation_id AND l.sale_id = :sale_id""",
        {"conversation_id": conversation_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)


# Đọc trạng thái operation được tạo từ hội thoại của Sale hiện tại.
def get_sale_operation(
    operation_id: Annotated[UUID, Path(alias="operationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT o.id AS \"operationId\", o.communication_id AS \"conversationId\",
          o.status, o.created_at AS \"createdAt\", o.completed_at AS \"completedAt\",
          o.evaluation_id AS \"evaluationId\", o.insight_id AS \"insightId\",
          o.failure_code AS \"failureCode\"
          FROM metalift.sale_analysis_operations o
          JOIN metalift.lead_communications c ON c.id = o.communication_id
          WHERE o.id = :operation_id AND c.sale_id = :sale_id""",
        {"operation_id": operation_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)


# Liệt kê đánh giá chăm sóc thuộc Lead của Sale theo hội thoại và khoảng thời gian.
def list_sale_care_evaluations(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    conversation_id: Annotated[UUID | None, Query(alias="conversationId")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    if (
        query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        is None
    ):
        return _not_found(settings)
    source = """FROM metalift.care_evaluations ce WHERE ce.lead_id = :lead_id
      AND ce.sale_id = :sale_id AND (CAST(:conversation_id AS UUID) IS NULL
        OR ce.communication_id = :conversation_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at <= :to_at)
      AND EXISTS (SELECT 1 FROM metalift.leads l
                  WHERE l.id = ce.lead_id AND l.sale_id = :sale_id)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT ce.id AS \"evaluationId\", ce.lead_id AS \"leadId\",
          ce.communication_id AS \"conversationId\", ce.sale_id AS \"saleId\",
          ce.score, ce.max_score AS \"maxScore\", ce.passed,
          ce.evaluated_at AS \"evaluatedAt\", ce.criteria """
        + source
        + " ORDER BY ce.evaluated_at DESC, ce.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "lead_id": lead_id,
            "sale_id": principal.user_id,
            "conversation_id": conversation_id,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Tải một đánh giá và evidenceRefs đã được lưu trong criteria.
def get_sale_care_evaluation(
    evaluation_id: Annotated[UUID, Path(alias="evaluationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT ce.id AS \"evaluationId\", ce.lead_id AS \"leadId\",
          ce.communication_id AS \"conversationId\", ce.sale_id AS \"saleId\",
          ce.score, ce.max_score AS \"maxScore\", ce.passed,
          ce.evaluated_at AS \"evaluatedAt\", ce.criteria
          FROM metalift.care_evaluations ce JOIN metalift.leads l ON l.id = ce.lead_id
          WHERE ce.id = :evaluation_id AND l.sale_id = :sale_id""",
        {"evaluation_id": evaluation_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)


# Liệt kê lịch sử insight của một Lead, giữ riêng từng lần phân tích.
def list_sale_insights(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    conversation_id: Annotated[UUID | None, Query(alias="conversationId")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    if (
        query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        is None
    ):
        return _not_found(settings)
    source = """FROM metalift.customer_insights ci WHERE ci.lead_id = :lead_id
      AND (CAST(:conversation_id AS UUID) IS NULL OR ci.communication_id = :conversation_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ci.analyzed_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ci.analyzed_at <= :to_at)
      AND EXISTS (SELECT 1 FROM metalift.leads l
                  WHERE l.id = ci.lead_id AND l.sale_id = :sale_id)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT ci.id AS \"insightId\", ci.lead_id AS \"leadId\",
          ci.communication_id AS \"conversationId\", ci.potential, ci.sentiment,
          ci.approach_advice AS \"approachAdvice\", ci.analyzed_at AS \"analyzedAt\",
          ci.evidence_refs AS \"evidenceRefs\" """
        + source
        + " ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "lead_id": lead_id,
            "sale_id": principal.user_id,
            "conversation_id": conversation_id,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Đọc một insight chỉ khi insight thuộc Lead của Sale hiện tại.
def get_sale_insight(
    insight_id: Annotated[UUID, Path(alias="insightId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT ci.id AS \"insightId\", ci.lead_id AS \"leadId\",
          ci.communication_id AS \"conversationId\", ci.potential, ci.sentiment,
          ci.approach_advice AS \"approachAdvice\", ci.analyzed_at AS \"analyzedAt\",
          ci.evidence_refs AS \"evidenceRefs\"
          FROM metalift.customer_insights ci JOIN metalift.leads l ON l.id = ci.lead_id
          WHERE ci.id = :insight_id AND l.sale_id = :sale_id""",
        {"insight_id": insight_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)


# Liệt kê yêu cầu hợp đồng với mặc định PENDING và CCCD được che.
def list_sale_contract_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "NEEDS_INFO"] = "PENDING",
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = """FROM metalift.contract_creation_requests cr WHERE cr.sale_id = :sale_id
      AND cr.status = :status AND (CAST(:lead_id AS UUID) IS NULL OR cr.lead_id = :lead_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR cr.submitted_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR cr.submitted_at <= :to_at)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT cr.id AS \"requestId\", cr.lead_id AS \"leadId\",
          cr.customer_name AS \"customerName\", '********' || right(cr.national_id, 4)
          AS \"nationalIdMasked\", cr.service_name AS \"serviceName\", cr.status,
          cr.submitted_at AS \"submittedAt\", cr.updated_at AS \"updatedAt\" """
        + source
        + " ORDER BY cr.submitted_at DESC, cr.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "sale_id": principal.user_id,
            "status": status,
            "lead_id": lead_id,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Đọc chi tiết yêu cầu hợp đồng của Sale và trả CCCD đầy đủ cho chủ hồ sơ.
def get_sale_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT cr.id AS \"requestId\", cr.lead_id AS \"leadId\",
          cr.customer_name AS \"customerName\",
          '********' || right(cr.national_id, 4) AS \"nationalIdMasked\",
          cr.service_name AS \"serviceName\", cr.status,
          cr.submitted_at AS \"submittedAt\", cr.updated_at AS \"updatedAt\",
          jsonb_build_object('fullName', cr.customer_name, 'age', cr.customer_age,
            'nationalId', cr.national_id, 'address', cr.customer_address,
            'serviceName', cr.service_name) AS customer,
          jsonb_build_object('decision', cr.decision, 'reason', cr.reason,
            'decidedBy', cr.decided_by, 'decidedAt', cr.decided_at) AS decision
          FROM metalift.contract_creation_requests cr
          WHERE cr.id = :request_id AND cr.sale_id = :sale_id""",
        {"request_id": request_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)


# Liệt kê lịch ký và trạng thái hợp đồng được tạo từ yêu cầu Sale.
def list_sale_signing_records(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    status: Literal["SCHEDULED", "CONFIRMED"] | None = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = """FROM metalift.contract_signing_records sr
      JOIN metalift.contracts c ON c.id = sr.contract_id
      JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
      JOIN metalift.leads l ON l.id = c.lead_id
      WHERE c.sale_id = :sale_id AND (CAST(:lead_id AS UUID) IS NULL OR c.lead_id = :lead_id)
        AND (CAST(:status AS TEXT) IS NULL OR sr.status = :status)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR sr.created_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR sr.created_at <= :to_at)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT sr.id AS \"recordId\", cr.id AS \"requestId\", c.lead_id AS \"leadId\",
          l.full_name AS \"leadName\",
          sr.planned_date AS \"plannedDate\", sr.signed_at AS \"signedAt\",
          sr.confirmed_at AS \"confirmedAt\", sr.status """
        + source
        + " ORDER BY sr.planned_date DESC, sr.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "sale_id": principal.user_id,
            "lead_id": lead_id,
            "status": status,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Tải chi tiết SigningRecord và metadata ảnh minh chứng gắn với record.
def get_sale_signing_record(
    record_id: Annotated[UUID, Path(alias="recordId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT sr.id AS \"recordId\", cr.id AS \"requestId\", c.lead_id AS \"leadId\",
          l.full_name AS \"leadName\", c.sale_id AS \"saleId\",
          sr.planned_date AS \"plannedDate\", sr.signed_at AS \"signedAt\",
          sr.confirmed_at AS \"confirmedAt\", sr.status
          FROM metalift.contract_signing_records sr
          JOIN metalift.contracts c ON c.id = sr.contract_id
          JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
          JOIN metalift.leads l ON l.id = c.lead_id
          WHERE sr.id = :record_id AND c.sale_id = :sale_id""",
        {"record_id": record_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    row["photos"] = query_many(
        db,
        """SELECT id AS \"photoId\", signing_record_id AS \"recordId\",
          media_ref AS \"mediaRef\", content_type AS \"contentType\",
          size_bytes AS \"sizeBytes\", captured_at AS \"capturedAt\", uploaded_at AS \"uploadedAt\"
          FROM metalift.contract_signing_evidence WHERE signing_record_id = :record_id
          ORDER BY uploaded_at, id""",
        {"record_id": record_id},
    )
    return success_response(data=row, settings=settings)


# Liệt kê Project của Sale với assignment, lịch tới và trạng thái hỗ trợ bàn giao.
def list_sale_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    stage: (
        Literal["HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"]
        | None
    ) = None,
    q: str | None = None,
    handover_status: Annotated[
        Literal["OPEN", "COMPLETED"] | None, Query(alias="handoverStatus")
    ] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings = request.app.state.settings
    source = """FROM metalift.projects p
      LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
      LEFT JOIN LATERAL (SELECT owner_details FROM metalift.project_requests
        WHERE project_id = p.id ORDER BY submitted_at DESC LIMIT 1) pr ON TRUE
      WHERE p.sale_id = :sale_id AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:handover_status AS TEXT) IS NULL OR hs.status = :handover_status)
        AND (CAST(:q AS TEXT) IS NULL OR p.id::text ILIKE :q
             OR coalesce(pr.owner_details->>'fullName', p.owner_full_name) ILIKE :q
             OR coalesce(pr.owner_details->>'address', p.owner_address) ILIKE :q)"""
    rows_source = """FROM metalift.projects p
      LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
      LEFT JOIN LATERAL (SELECT id, technician_id FROM metalift.technical_assignments
        WHERE project_id = p.id AND status = 'ACTIVE' ORDER BY assigned_at DESC LIMIT 1)
        active ON TRUE
      LEFT JOIN metalift.user_accounts technician ON technician.id = active.technician_id
      LEFT JOIN LATERAL (SELECT owner_details FROM metalift.project_requests
        WHERE project_id = p.id ORDER BY submitted_at DESC LIMIT 1) pr ON TRUE
      LEFT JOIN LATERAL (SELECT id, scheduled_at, purpose, status FROM metalift.visit_schedules
        WHERE project_id = p.id AND status = 'SCHEDULED' AND scheduled_at >= clock_timestamp()
        ORDER BY scheduled_at, id LIMIT 1) schedule ON TRUE
      WHERE p.sale_id = :sale_id AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:handover_status AS TEXT) IS NULL OR hs.status = :handover_status)
        AND (CAST(:q AS TEXT) IS NULL OR p.id::text ILIKE :q
             OR coalesce(pr.owner_details->>'fullName', p.owner_full_name) ILIKE :q
             OR coalesce(pr.owner_details->>'address', p.owner_address) ILIKE :q)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT p.id AS \"projectId\", p.stage,
          p.address_status AS "addressStatus",
          p.address_note AS "addressNote",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS \"ownerName\",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          CASE WHEN active.id IS NULL THEN NULL ELSE jsonb_build_object(
            'technicianId', active.technician_id, 'displayName', technician.display_name) END
            AS \"activeTechnician\",
          hs.status AS \"handoverStatus\",
          CASE WHEN schedule.id IS NULL THEN NULL ELSE jsonb_build_object(
            'scheduleId', schedule.id, 'scheduledAt', schedule.scheduled_at,
            'purpose', schedule.purpose, 'status', schedule.status) END AS \"nextVisitSchedule\",
          p.updated_at AS \"updatedAt\" """
        + rows_source
        + " ORDER BY p.updated_at DESC, p.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "sale_id": principal.user_id,
            "stage": stage,
            "handover_status": handover_status,
            "q": f"%{q.strip()}%" if q and q.strip() else None,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Xem chi tiết Project, liên kết Customer, Site, lịch và thông tin hỗ trợ bàn giao.
def get_sale_project(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    project = query_one(
        db,
        """SELECT p.id AS \"projectId\", p.sale_id AS \"saleId\", p.stage,
          p.address_status AS "addressStatus",
          p.address_note AS "addressNote",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS \"ownerName\",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          CASE WHEN active.id IS NULL THEN NULL ELSE jsonb_build_object(
            'technicianId', active.technician_id, 'displayName', technician.display_name) END
            AS \"activeTechnician\",
          hs.status AS \"handoverStatus\",
          CASE WHEN schedule.id IS NULL THEN NULL ELSE jsonb_build_object(
            'scheduleId', schedule.id, 'scheduledAt', schedule.scheduled_at,
            'purpose', schedule.purpose, 'status', schedule.status) END AS \"nextVisitSchedule\",
          p.updated_at AS \"updatedAt\",
          jsonb_build_object('fullName', coalesce(pr.owner_details->>'fullName', p.owner_full_name),
            'phone', coalesce(pr.owner_details->>'phone', p.owner_phone),
            'address', coalesce(pr.owner_details->>'address', p.owner_address),
            'age', coalesce(pr.owner_details->>'age', p.owner_age::text)::integer,
            'nationalIdMasked', CASE WHEN
              coalesce(pr.owner_details->>'nationalId', p.owner_national_id)
              IS NULL THEN NULL ELSE '********' || right(
                coalesce(pr.owner_details->>'nationalId', p.owner_national_id), 4) END,
            'serviceName', coalesce(pr.owner_details->>'serviceName', p.owner_service_name),
            'notes', coalesce(pr.owner_details->>'notes', p.owner_notes)) AS \"ownerDetails\"
          FROM metalift.projects p
          LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
          LEFT JOIN LATERAL (SELECT id, technician_id FROM metalift.technical_assignments
            WHERE project_id = p.id AND status = 'ACTIVE'
            ORDER BY assigned_at DESC LIMIT 1) active ON TRUE
          LEFT JOIN metalift.user_accounts technician ON technician.id = active.technician_id
          LEFT JOIN LATERAL (SELECT id, scheduled_at, purpose, status
            FROM metalift.visit_schedules WHERE project_id = p.id AND status = 'SCHEDULED'
              AND scheduled_at >= clock_timestamp()
            ORDER BY scheduled_at, id LIMIT 1) schedule ON TRUE
          LEFT JOIN LATERAL (SELECT owner_details
            FROM metalift.project_requests WHERE project_id = p.id
            ORDER BY submitted_at DESC LIMIT 1)
            pr ON TRUE WHERE p.id = :project_id AND p.sale_id = :sale_id""",
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        return _not_found(settings)
    project["customerLinks"] = query_many(
        db,
        """SELECT pcl.id AS \"linkId\", pcl.project_id AS \"projectId\",
          pcl.customer_account_id AS \"customerAccountId\",
          a.display_name AS \"customerDisplayName\", pcl.linked_at AS \"linkedAt\"
          FROM metalift.project_customer_links pcl JOIN metalift.user_accounts a
          ON a.id = pcl.customer_account_id WHERE pcl.project_id = :project_id""",
        {"project_id": project_id},
    )
    project["sites"] = query_many(
        db,
        'SELECT id AS "siteId", address, latitude, longitude FROM metalift.sites '
        "WHERE project_id = :project_id ORDER BY created_at, id",
        {"project_id": project_id},
    )
    project["handoverSupport"] = query_one(
        db,
        """SELECT id AS \"supportId\", status, started_at AS \"startedAt\",
          ended_at AS \"endedAt\" FROM metalift.handover_supports WHERE project_id = :project_id""",
        {"project_id": project_id},
    )
    project["latestTechnicalContact"] = query_one(
        db,
        """SELECT id AS \"contactId\", technician_id AS \"technicianId\",
          occurred_at AS \"occurredAt\", connected FROM metalift.technical_contacts
          WHERE project_id = :project_id ORDER BY occurred_at DESC, id DESC LIMIT 1""",
        {"project_id": project_id},
    )
    project["projectRequests"] = query_many(
        db,
        """SELECT pr.id AS \"requestId\", pr.project_id AS \"projectId\",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS \"ownerName\",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          pr.status, pr.submitted_at AS \"submittedAt\",
          (SELECT jsonb_build_object('technicianId', ta.technician_id,
              'displayName', ua.display_name) FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts ua ON ua.id = ta.technician_id
             WHERE ta.request_id = pr.id AND ta.status = 'ACTIVE' LIMIT 1) AS \"activeTechnician\"
          FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
          WHERE pr.project_id = :project_id ORDER BY pr.submitted_at DESC""",
        {"project_id": project_id},
    )
    return success_response(data=project, settings=settings)


# Liệt kê yêu cầu bàn giao Sale đã gửi và technician đang được phân công.
def list_sale_project_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SUBMITTED", "ASSIGNED"] = "SUBMITTED",
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = """FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
      WHERE pr.sale_id = :sale_id AND pr.status = :status
        AND (CAST(:project_id AS UUID) IS NULL OR pr.project_id = :project_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at <= :to_at)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT pr.id AS \"requestId\", pr.project_id AS \"projectId\",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS \"ownerName\",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address, pr.status,
          pr.submitted_at AS \"submittedAt\",
          (SELECT jsonb_build_object('technicianId', ta.technician_id,
              'displayName', a.display_name) FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts a ON a.id = ta.technician_id
             WHERE ta.request_id = pr.id AND ta.status = 'ACTIVE' LIMIT 1) AS \"activeTechnician\"
          """
        + source
        + " ORDER BY pr.submitted_at DESC, pr.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "sale_id": principal.user_id,
            "status": status,
            "project_id": project_id,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Xem chi tiết ProjectRequest được tạo trong phạm vi Sale hiện tại.
def get_sale_project_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT pr.id AS \"requestId\", pr.project_id AS \"projectId\", pr.sale_id AS \"saleId\",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS \"ownerName\",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          pr.status, pr.submitted_at AS \"submittedAt\",
          pr.owner_details AS \"ownerDetailsRaw\"
          FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
          WHERE pr.id = :request_id AND pr.sale_id = :sale_id""",
        {"request_id": request_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    details = row.pop("ownerDetailsRaw")
    row["ownerDetails"] = _owner_details(details if isinstance(details, dict) else None)
    row["customerProjectLink"] = query_one(
        db,
        """SELECT pcl.id AS \"linkId\", pcl.project_id AS \"projectId\",
          pcl.customer_account_id AS \"customerAccountId\",
          a.display_name AS \"customerDisplayName\", pcl.linked_at AS \"linkedAt\"
          FROM metalift.project_customer_links pcl
          JOIN metalift.user_accounts a ON a.id = pcl.customer_account_id
          WHERE pcl.project_id = :project_id""",
        {"project_id": row["projectId"]},
    )
    row["activeTechnician"] = query_one(
        db,
        """SELECT ta.technician_id AS \"technicianId\", a.display_name AS \"displayName\"
          FROM metalift.technical_assignments ta JOIN metalift.user_accounts a
          ON a.id = ta.technician_id WHERE ta.request_id = :request_id AND ta.status = 'ACTIVE'
          ORDER BY ta.assigned_at DESC LIMIT 1""",
        {"request_id": request_id},
    )
    return success_response(data=row, settings=settings)


# Liệt kê notification in-app thuộc Sale theo loại, trạng thái đọc và thời gian.
def list_sale_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    kind: (
        Literal[
            "CARE_INSIGHT",
            "CONTRACT_REQUEST_DECISION",
            "INITIAL_SURVEY_SCHEDULED",
            "LEAD_ASSIGNED",
            "FOLLOW_UP",
            "ADDRESS_CHANGE",
        ]
        | None
    ) = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = """FROM metalift.sale_notifications n WHERE n.recipient_sale_id = :sale_id
      AND (CAST(:kind AS TEXT) IS NULL OR n.kind = :kind)
      AND (CAST(:is_read AS BOOLEAN) IS NULL OR (n.read_at IS NOT NULL) = :is_read)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR n.created_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR n.created_at <= :to_at)"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT n.id AS \"notificationId\", n.kind, n.message,
          n.created_at AS \"createdAt\", n.sent_at AS \"sentAt\", n.read_at AS \"readAt\",
          n.reference_type AS \"referenceType\", n.reference_id AS \"referenceId\" """
        + source
        + " ORDER BY n.created_at DESC, n.id DESC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={
            "sale_id": principal.user_id,
            "kind": kind,
            "is_read": is_read,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Đánh dấu notification của Sale đã đọc và cho phép retry an toàn.
def mark_sale_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """UPDATE metalift.sale_notifications SET read_at = coalesce(read_at, clock_timestamp())
          WHERE id = :notification_id AND recipient_sale_id = :sale_id
          RETURNING id AS \"notificationId\", kind, message,
            created_at AS \"createdAt\", sent_at AS \"sentAt\", read_at AS \"readAt\",
            reference_type AS \"referenceType\", reference_id AS \"referenceId\"""",
        {"notification_id": notification_id, "sale_id": principal.user_id},
    )
    if row is None:
        db.rollback()
        return _not_found(settings)
    _audit_sale_read(
        db, principal.user_id, "SALE_NOTIFICATION_READ", "SALE_NOTIFICATION", notification_id
    )
    db.commit()
    return success_response(
        business_code=settings.constants.notification_read, data=row, settings=settings
    )


# Liệt kê toàn bộ lịch khảo sát công trình thuộc dự án trong phạm vi Sale.
def list_sale_project_visit_schedules(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 50,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    project = query_one(
        db,
        "SELECT id FROM metalift.projects WHERE id = :project_id AND sale_id = :sale_id",
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        return _not_found(settings)
    source = """FROM metalift.visit_schedules vs
      JOIN metalift.sites s ON s.id = vs.site_id
      LEFT JOIN metalift.user_accounts tech ON tech.id = vs.technician_id
      WHERE vs.project_id = :project_id"""
    rows, meta = _list_response(
        db,
        rows_sql="""SELECT vs.id AS "scheduleId", vs.site_id AS "siteId",
          s.address AS "siteAddress", vs.technician_id AS "technicianId",
          tech.display_name AS "technicianName", vs.scheduled_at AS "scheduledAt",
          vs.purpose, vs.status, vs.created_at AS "createdAt" """
        + source
        + " ORDER BY vs.scheduled_at ASC, vs.id ASC LIMIT :limit OFFSET :offset",
        count_sql="SELECT count(*) AS total " + source,
        params={"project_id": project_id},
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Kiểm tra khoảng thời gian có offset và kết thúc không đứng trước thời điểm bắt đầu.
def _valid_range(from_at: datetime | None, to_at: datetime | None) -> bool:
    for value in (from_at, to_at):
        if value is not None and (value.tzinfo is None or value.utcoffset() is None):
            return False
    return from_at is None or to_at is None or from_at <= to_at


# Trả lỗi validation an toàn cho khoảng thời gian không hợp lệ.
def _range_error(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=422,
        business_code=settings.constants.invalid_field,
        message="Khoảng thời gian cần có UTC offset và thỏa mãn from <= to.",
        settings=settings,
    )


# Trả lỗi resource không tồn tại theo response envelope dùng chung.
def _not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )
