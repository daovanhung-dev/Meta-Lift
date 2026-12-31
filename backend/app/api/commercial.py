"""Đăng ký các API hồ sơ thương mại."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.commercial.api_cm01_create_price_book.view import create_price_book
from app.modules.commercial.api_cm02_list_price_books.view import list_price_books
from app.modules.commercial.api_cm03_get_active_price_book.view import get_active_price_book
from app.modules.commercial.api_cm04_get_commercial_profile.view import get_commercial_profile
from app.modules.commercial.api_cm05_update_commercial_profile.view import update_commercial_profile
from app.modules.commercial.api_cm06_get_price_book.view import get_price_book
from app.modules.commercial.api_cm07_publish_price_book.view import publish_price_book
from app.modules.commercial.api_cm08_create_proposal.view import create_proposal
from app.modules.commercial.api_cm09_update_proposal.view import update_proposal
from app.modules.commercial.api_cm10_list_proposals.view import list_proposals
from app.modules.commercial.api_cm11_get_proposal.view import get_proposal
from app.modules.commercial.api_cm12_list_proposal_drawings.view import list_proposal_drawings
from app.modules.commercial.api_cm13_create_quotation.view import create_quotation
from app.modules.commercial.api_cm14_submit_quotation.view import submit_quotation
from app.modules.commercial.api_cm15_list_quotations.view import list_quotations
from app.modules.commercial.api_cm16_get_quotation.view import get_quotation
from app.modules.commercial.api_cm17_decide_quotation.view import decide_quotation
from app.modules.commercial.api_cm18_accept_quotation.view import accept_quotation
from app.modules.commercial.api_cm19_list_quotation_documents.view import list_quotation_documents
from app.modules.commercial.api_cm20_download_commercial_document.view import (
    download_commercial_document,
)
from app.modules.commercial.api_cm21_get_commercial_document.view import get_commercial_document
from app.modules.commercial.api_cm22_retry_commercial_document.view import retry_commercial_document
from app.modules.commercial.api_cm23_list_commercial_contracts.view import list_commercial_contracts
from app.modules.commercial.api_cm24_list_payment_requests.view import list_payment_requests
from app.modules.commercial.api_cm25_issue_payment_request.view import (
    issue_payment_request_endpoint,
)
from app.modules.commercial.api_cm26_record_document_delivery.view import record_document_delivery

router = APIRouter(tags=["commercial"])

router.add_api_route(
    "/admin/price-books",
    create_price_book,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/admin/price-books", list_price_books, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/sale/price-books/active", get_active_price_book, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/admin/commercial-profile", get_commercial_profile, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/admin/commercial-profile",
    update_commercial_profile,
    methods=["PUT"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/admin/price-books/{price_book_id}",
    get_price_book,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/admin/price-books/{price_book_id}/publish",
    publish_price_book,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sale/leads/{lead_id}/proposals",
    create_proposal,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sale/proposals/{proposal_id}", update_proposal, methods=["PUT"], response_model=ApiResponse
)
router.add_api_route("/sale/proposals", list_proposals, methods=["GET"], response_model=ApiResponse)
router.add_api_route(
    "/sale/proposals/{proposal_id}", get_proposal, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/sale/proposals/{proposal_id}/drawings",
    list_proposal_drawings,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sale/proposals/{proposal_id}/quotations",
    create_quotation,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sale/quotations/{quotation_id}/submit",
    submit_quotation,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route("/quotations", list_quotations, methods=["GET"], response_model=ApiResponse)
router.add_api_route(
    "/quotations/{quotation_id}", get_quotation, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/admin/quotations/{quotation_id}/decision",
    decide_quotation,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sale/quotations/{quotation_id}/acceptance",
    accept_quotation,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/quotations/{quotation_id}/documents",
    list_quotation_documents,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/documents/{document_id}/files/{file_format}", download_commercial_document, methods=["GET"]
)
router.add_api_route(
    "/documents/{document_id}", get_commercial_document, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/documents/{document_id}/retry",
    retry_commercial_document,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/contracts/commercial", list_commercial_contracts, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/contracts/{contract_id}/payment-requests",
    list_payment_requests,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/payment-requests/{payment_request_id}/issue",
    issue_payment_request_endpoint,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/documents/{document_id}/delivery",
    record_document_delivery,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
