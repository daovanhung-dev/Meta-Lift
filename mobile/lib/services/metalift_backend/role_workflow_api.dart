import 'package:dio/dio.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_contract_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_customer_registrations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_leads_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sales_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_chat_guest_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_chat_history_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_chat_threads_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_active_price_book_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_admin_price_book_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_admin_price_books_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_admin_profile_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_contract_payment_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_contracts_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_document_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_proposal_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_proposal_drawings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_proposals_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_quotation_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_quotation_documents_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_commercial_quotations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_installation_plan_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_overview_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_service_schedule_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_service_schedules_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_site_location_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_site_visit_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_visit_schedule_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_engineer_visit_schedules_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_address_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_maintenance_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_maintenance_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_project_progress_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_project_technician_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_site_visit_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_site_visits_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_guest_visit_schedules_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_media_access_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_contract_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_contract_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_conversation_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_lead_care_evaluations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_lead_conversations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_lead_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_lead_follow_ups_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_lead_insights_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_leads_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_overview_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_project_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_project_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_project_visit_schedules_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_signing_record_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_sale_signing_records_api.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_engineer_site_location_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_sale_follow_up_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_sale_lead_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_bulk_leads_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_contract_request_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_customer_registration_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_lead_assignments_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_site_maintenance_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_chat_guest_send_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_chat_invite_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_chat_send_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_admin_price_book_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_admin_price_book_publish_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_document_delivery_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_payment_request_issue_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_proposal_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_quotation_acceptance_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_quotation_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_quotation_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_commercial_quotation_submit_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_checklist_completion_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_construction_report_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_installation_progress_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_location_check_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_maintenance_checkin_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_maintenance_complete_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_milestone_completion_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_notification_read_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_plan_completion_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_service_reschedule_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_site_visit_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_visit_schedule_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_engineer_visit_schedule_change_request_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_address_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_maintenance_feedback_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_notification_read_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_visit_feedback_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_contract_request_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_contract_request_resubmission_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_conversation_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_customer_link_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_lead_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_lead_follow_up_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_notification_read_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_owner_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_project_request_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_signing_confirmation_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_signing_photo_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_sale_signing_record_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_workflow_evidence_api.dart';
import 'package:metalift_mobile/services/metalift_backend/put_commercial_admin_profile_api.dart';
import 'package:metalift_mobile/services/metalift_backend/put_commercial_proposal_api.dart';
import 'package:metalift_mobile/services/metalift_backend/put_engineer_installation_agreement_api.dart';
import 'package:metalift_mobile/services/metalift_backend/put_engineer_site_condition_api.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đăng ký endpoint nghiệp vụ Sale, Engineer và Customer đã có backend route.
class RoleWorkflowApi {
  /// Tạo các endpoint client từ đúng Setting và transport app-scoped.
  RoleWorkflowApi({required ServiceApi serviceApi, required Setting setting})
    : _serviceApi = serviceApi,
      _endpoints = {
        'sale.session': GetSaleSessionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.overview': GetSaleOverviewApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.leads': GetSaleLeadsApi(serviceApi: serviceApi, setting: setting),
        'sale.lead.create': PostSaleLeadApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.detail': GetSaleLeadDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.update': PatchSaleLeadApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.follow_ups': GetSaleLeadFollowUpsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.follow_up.create': PostSaleLeadFollowUpApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.follow_up.update': PatchSaleFollowUpApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.project.visit_schedules': GetSaleProjectVisitSchedulesApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.conversations': GetSaleLeadConversationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.conversation.create': PostSaleConversationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.care': GetSaleLeadCareEvaluationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.lead.insights': GetSaleLeadInsightsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.contract.requests': GetSaleContractRequestsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.contract.request.detail': GetSaleContractRequestDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.contract.request.create': PostSaleContractRequestApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.contract.request.resubmit':
            PostSaleContractRequestResubmissionApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'sale.signing.records': GetSaleSigningRecordsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.signing.record.detail': GetSaleSigningRecordDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.signing.record.create': PostSaleSigningRecordApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.signing.photo': PostSaleSigningPhotoApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.signing.confirm': PostSaleSigningConfirmationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.projects': GetSaleProjectsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.project.detail': GetSaleProjectDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.customer.link': PostSaleCustomerLinkApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.project.requests': GetSaleProjectRequestsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.project.request.detail': GetSaleProjectRequestDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.project.request.create': PostSaleProjectRequestApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.notifications': GetSaleNotificationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.notification.read': PostSaleNotificationReadApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.conversation.detail': GetSaleConversationDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.session': GetEngineerSessionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.overview': GetEngineerOverviewApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.projects': GetEngineerProjectsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.project.detail': GetEngineerProjectDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.visit.schedules': GetEngineerVisitSchedulesApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.visit.schedule.detail': GetEngineerVisitScheduleDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.visit.schedule.create': PostEngineerVisitScheduleApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.visit.schedule.change.request':
            PostEngineerVisitScheduleChangeRequestApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.site.visit.create': PostEngineerSiteVisitApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.site.visit.detail': GetEngineerSiteVisitDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.site.location.read': GetEngineerSiteLocationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.site.location.update': PatchEngineerSiteLocationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.location.check.create': PostEngineerLocationCheckApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.site.condition.update': PutEngineerSiteConditionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.construction.report.create':
            PostEngineerConstructionReportApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.installation.plan': GetEngineerInstallationPlanApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.installation.agreement.update':
            PutEngineerInstallationAgreementApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.installation.progress.create':
            PostEngineerInstallationProgressApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.installation.checklist.complete':
            PostEngineerChecklistCompletionApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.installation.milestone.complete':
            PostEngineerMilestoneCompletionApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'engineer.installation.plan.complete': PostEngineerPlanCompletionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.service.schedules': GetEngineerServiceSchedulesApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.service.schedule.detail': GetEngineerServiceScheduleDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.maintenance.assign': PostAdminSiteMaintenanceApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.service.checkin': PostEngineerMaintenanceCheckinApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.service.complete': PostEngineerMaintenanceCompleteApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.service.reschedule': PostEngineerServiceRescheduleApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'workflow.evidence.upload': PostWorkflowEvidenceApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'workflow.site': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflow,
          method: 'GET',
        ),
        'workflow.project.sites': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.projectSiteWorkflows,
          method: 'GET',
        ),
        'workflow.my.sites': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.mySiteWorkflows,
          method: 'GET',
        ),
        'workflow.form.save': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowForm,
          method: 'PUT',
        ),
        'workflow.form.decision': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowFormDecision,
          method: 'POST',
        ),
        'workflow.step.complete': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowStepComplete,
          method: 'POST',
        ),
        'workflow.assignment': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowAssignment,
          method: 'POST',
        ),
        'workflow.reconcile': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowReconcile,
          method: 'POST',
        ),
        'workflow.notice': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowNotice,
          method: 'POST',
        ),
        'workflow.delivery': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowDelivery,
          method: 'POST',
        ),
        'workflow.issue.create': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowIssue,
          method: 'POST',
        ),
        'workflow.issue.update': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowIssueDetail,
          method: 'PATCH',
        ),
        'workflow.issue.review': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowIssueReview,
          method: 'POST',
        ),
        'workflow.issue.gap-decision': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowGapDecision,
          method: 'POST',
        ),
        'workflow.task.create': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowTasks,
          method: 'POST',
        ),
        'workflow.task.sent': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowTaskSent,
          method: 'POST',
        ),
        'workflow.measurement-plan': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowMeasurementPlan,
          method: 'PUT',
        ),
        'workflow.maintenance.acceptance': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.siteWorkflowMaintenanceAcceptance,
          method: 'POST',
        ),
        'workflow.maintenance.template': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMaintenanceTemplate,
          method: 'GET',
        ),
        'workflow.maintenance.templates.list': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMaintenanceTemplatesList,
          method: 'GET',
        ),
        'workflow.maintenance.template.create': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMaintenanceTemplates,
          method: 'POST',
        ),
        'workflow.maintenance.template.decision': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMaintenanceTemplateDecision,
          method: 'POST',
        ),
        'workflow.maintenance.technicians': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMaintenanceTechnicians,
          method: 'GET',
        ),
        'workflow.technical.technicians': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowTechnicalTechnicians,
          method: 'GET',
        ),
        'workflow.contract.amount': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowContractAmount,
          method: 'PUT',
        ),
        'workflow.contract.payments': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowContractPayments,
          method: 'GET',
        ),
        'workflow.contract.payment.record': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowContractPayments,
          method: 'POST',
        ),
        'workflow.contract.payment.confirm': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowContractPaymentConfirm,
          method: 'POST',
        ),
        'workflow.staff.responsibilities': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowStaffResponsibilities,
          method: 'PUT',
        ),
        'workflow.staff.responsibilities.revoke': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowStaffResponsibility,
          method: 'DELETE',
        ),
        'workflow.my.responsibilities': WorkflowOperationApi(
          serviceApi: serviceApi,
          path: setting.metaLiftApi.workflowMyResponsibilities,
          method: 'GET',
        ),
        'guest.maintenance': GetGuestMaintenanceApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.maintenance.detail': GetGuestMaintenanceDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.maintenance.feedback': PostGuestMaintenanceFeedbackApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.notifications': GetEngineerNotificationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'engineer.notification.read': PostEngineerNotificationReadApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'sale.owner': PostSaleOwnerApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.address': GetGuestAddressApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.address.decision': PostGuestAddressDecisionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'chat.threads': GetChatThreadsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'chat.history': GetChatHistoryApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'chat.send': PostChatSendApi(serviceApi: serviceApi, setting: setting),
        'chat.invite': PostChatInviteApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'chat.guest': GetChatGuestApi(serviceApi: serviceApi, setting: setting),
        'chat.guest.send': PostChatGuestSendApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.session': GetGuestSessionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.projects': GetGuestProjectsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.project.detail': GetGuestProjectDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.project.progress': GetGuestProjectProgressApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.visit.schedules': GetGuestVisitSchedulesApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.project.technician': GetGuestProjectTechnicianApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.site.visits': GetGuestSiteVisitsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.site.visit.detail': GetGuestSiteVisitDetailApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.site.visit.feedback': PostGuestVisitFeedbackApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.notifications': GetGuestNotificationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'guest.notification.read': PostGuestNotificationReadApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'media.access': GetMediaAccessApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.session': GetAdminSessionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.leads': GetAdminLeadsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.sales': GetAdminSalesApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.contract.requests': GetAdminContractRequestsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.contract.request.decision': PostAdminContractRequestDecisionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.leads.bulk': PostAdminBulkLeadsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.leads.assign': PostAdminLeadAssignmentsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.customer.registrations': GetAdminCustomerRegistrationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'admin.customer.registration.decision':
            PostAdminCustomerRegistrationDecisionApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'commercial.active_price_book': GetCommercialActivePriceBookApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.admin.price_books': GetCommercialAdminPriceBooksApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.admin.price_book.detail':
            GetCommercialAdminPriceBookDetailApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'commercial.admin.price_book.create': PostCommercialAdminPriceBookApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.admin.price_book.publish':
            PostCommercialAdminPriceBookPublishApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'commercial.admin.profile': GetCommercialAdminProfileApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.admin.profile.update': PutCommercialAdminProfileApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.proposal.create': PostCommercialProposalApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.proposal.update': PutCommercialProposalApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.proposals': GetCommercialProposalsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.proposal.detail': GetCommercialProposalApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.proposal.drawings': GetCommercialProposalDrawingsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation.create': PostCommercialQuotationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotations': GetCommercialQuotationsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation': GetCommercialQuotationApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation.documents': GetCommercialQuotationDocumentsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation.submit': PostCommercialQuotationSubmitApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation.accept': PostCommercialQuotationAcceptanceApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.quotation.decision': PostCommercialQuotationDecisionApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.contract.payment_requests':
            GetCommercialContractPaymentRequestsApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'commercial.contracts': GetCommercialContractsApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.payment_request.issue':
            PostCommercialPaymentRequestIssueApi(
              serviceApi: serviceApi,
              setting: setting,
            ),
        'commercial.document': GetCommercialDocumentApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
        'commercial.document.delivery': PostCommercialDocumentDeliveryApi(
          serviceApi: serviceApi,
          setting: setting,
        ),
      };

  final ServiceApi _serviceApi;
  final Map<String, MetaliftBackendEndpoint> _endpoints;

  /// Tải bytes của tài liệu bằng transport có gắn access token hiện hành.
  Future<List<int>> downloadCommercialDocument(
    String documentId,
    String format,
  ) async {
    if (format != 'pdf' && format != 'docx') {
      throw ArgumentError.value(
        format,
        'format',
        'Định dạng không được hỗ trợ.',
      );
    }
    final data = await _serviceApi.request(
      server: 'metalift',
      path:
          '/api/v1/documents/${Uri.encodeComponent(documentId)}/files/$format',
      method: 'GET',
      responseType: ResponseType.bytes,
    );
    if (data is List<int>) return data;
    throw const FormatException('Máy chủ không trả về tệp tài liệu hợp lệ.');
  }

  /// Gửi request qua endpoint cụ thể; response được trả nguyên dạng cho controller.
  Future<Object?> call(
    String key, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    Map<String, Object?>? headers,
  }) {
    final endpoint = _endpoints[key];
    if (endpoint == null) {
      throw ArgumentError.value(
        key,
        'key',
        'Endpoint mobile chưa được đăng ký.',
      );
    }
    return endpoint.call(
      pathParameters: pathParameters,
      queryParameters: queryParameters,
      data: data,
      headers: headers,
    );
  }
}
