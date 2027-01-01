/// Đường dẫn các endpoint hiện đã được triển khai trong backend Meta Lift.
class MetaLiftApi {
  /// Tạo bộ endpoint bất biến dùng chung qua Setting.
  const MetaLiftApi();

  /// Endpoint kiểm tra tiến trình sống của server.
  final String authFirstPassword = '/api/v1/auth/first-password';
  final String guestRegistrations = '/api/v1/guest/registrations';
  final String adminCustomerRegistrations =
      '/api/v1/admin/customer-registrations';
  final String adminCustomerRegistrationDecision =
      '/api/v1/admin/customer-registrations/{registrationId}/decision';
  final String saleOwner = '/api/v1/sale/projects/{projectId}/owner';
  final String guestAddress = '/api/v1/guest/projects/{projectId}/address';
  final String guestAddressDecision =
      '/api/v1/guest/projects/{projectId}/address';
  final String adminTemplates = '/api/v1/admin/installation-templates';
  final String adminTemplatesSeed =
      '/api/v1/admin/installation-templates/seed-defaults';
  final String adminTemplateActivate =
      '/api/v1/admin/installation-templates/{templateId}/activate';
  final String adminProjectTemplateAssign =
      '/api/v1/admin/projects/{projectId}/installation-template';
  final String adminLocationReviews =
      '/api/v1/admin/site-visit-location-reviews';
  final String adminLocationReviewDetail =
      '/api/v1/admin/site-visit-location-reviews/{siteVisitId}';
  final String adminLocationReviewDecision =
      '/api/v1/admin/site-visit-location-reviews/{siteVisitId}/decision';
  final String adminScheduleChangeRequests =
      '/api/v1/admin/visit-schedule-change-requests';
  final String adminScheduleChangeRequestDetail =
      '/api/v1/admin/visit-schedule-change-requests/{requestId}';
  final String adminScheduleChangeDecision =
      '/api/v1/admin/visit-schedule-change-requests/{requestId}/decision';
  final String adminProjectMaintenanceHistory =
      '/api/v1/admin/projects/{projectId}/maintenance-history';
  final String adminAiChatSessions = '/api/v1/admin/ai/chat/sessions';
  final String adminAiChatSession =
      '/api/v1/admin/ai/chat/sessions/{sessionId}';
  final String adminAiChatMessages =
      '/api/v1/admin/ai/chat/sessions/{sessionId}/messages';
  final String adminAiChatSend = '/api/v1/admin/ai/chat/sessions/messages';
  final String adminAiChatStream =
      '/api/v1/admin/ai/chat/sessions/messages/stream';
  final String adminAiChatNotify =
      '/api/v1/admin/ai/chat/messages/{messageId}/notify';
  final String adminAiChatBriefing = '/api/v1/admin/ai/chat/briefing';
  final String adminMaintenanceCheckinReview =
      '/api/v1/admin/maintenance-schedules/{scheduleId}/review';
  final String chatThreads = '/api/v1/chat/threads';
  final String chatHistory = '/api/v1/chat/leads/{leadId}/messages';
  final String chatSend = '/api/v1/chat/leads/{leadId}/messages';
  final String chatInvite = '/api/v1/chat/leads/{leadId}/invite';
  final String chatGuest = '/api/v1/chat/guest';
  final String chatGuestSend = '/api/v1/chat/guest';
  final String healthLive = '/health/live';

  /// Endpoint kiểm tra server đã sẵn sàng nhận request.
  final String healthReady = '/health/ready';

  /// Endpoint xác thực tài khoản và cấp cặp token.
  final String authLogin = '/api/v1/auth/login';

  /// Endpoint xoay refresh token và cấp cặp token mới.
  final String authRefresh = '/api/v1/auth/refresh';

  /// Endpoint đăng nhập Web, refresh cookie và đăng xuất trình duyệt.
  final String authWebLogin = '/api/v1/auth/web/login';
  final String authWebRefresh = '/api/v1/auth/web/refresh';
  final String authWebLogout = '/api/v1/auth/web/logout';
  final String authPushDevices = '/api/v1/auth/push-devices';

  /// Các endpoint Admin dùng chung cho shell và màn tổng quan.
  final String adminSession = '/api/v1/admin/session';
  final String adminOverview = '/api/v1/admin/overview';

  /// Các endpoint điều hành dự án và phân công kỹ thuật.
  final String adminProjects = '/api/v1/admin/projects';
  final String adminProjectDetail = '/api/v1/admin/projects/{projectId}';
  final String adminProjectTimeline =
      '/api/v1/admin/projects/{projectId}/timeline';
  final String adminProjectRequests = '/api/v1/admin/project-requests';
  final String adminProjectRequestDetail =
      '/api/v1/admin/project-requests/{requestId}';
  final String adminTechnicians = '/api/v1/admin/technicians';
  final String maintenanceTechnicians =
      '/api/v1/workflow/maintenance-technicians';
  final String adminAssignments =
      '/api/v1/admin/project-requests/{requestId}/assignments';

  /// Các endpoint nhân sự, đánh giá và bằng chứng giao tiếp.
  final String adminEmployees = '/api/v1/admin/employees';
  final String adminEmployeeDetail = '/api/v1/admin/employees/{employeeId}';
  final String adminLeads = '/api/v1/admin/leads';
  final String adminBulkLeads = '/api/v1/admin/leads/bulk';
  final String adminLeadAssignments = '/api/v1/admin/leads/assignments';
  final String adminContractRequests =
      '/api/v1/admin/contract-creation-requests';
  final String adminContractRequestDetail =
      '/api/v1/admin/contract-creation-requests/{requestId}';
  final String adminContractRequestDecision =
      '/api/v1/admin/contract-creation-requests/{requestId}/decision';
  final String adminSales = '/api/v1/admin/sales';
  final String adminSaleCareEvaluations =
      '/api/v1/admin/sales/{saleId}/care-evaluations';
  final String adminVisitFeedback = '/api/v1/admin/visit-feedback';
  final String adminLeadCommunications =
      '/api/v1/admin/leads/{leadId}/communications';
  final String adminCommunicationDetail =
      '/api/v1/admin/communications/{communicationId}';
  final String mediaAccess = '/api/v1/media/{mediaRef}/access';
  final String workflowEvidenceUpload =
      '/api/v1/media/sites/{siteId}/workflow-evidence';
  final String siteWorkflow = '/api/v1/sites/{site_id}/workflow';
  final String projectSiteWorkflows =
      '/api/v1/projects/{project_id}/site-workflows';
  final String mySiteWorkflows = '/api/v1/workflow/my/sites';
  final String siteWorkflowForm =
      '/api/v1/sites/{site_id}/workflow/forms/{form_code}';
  final String siteWorkflowFormDecision =
      '/api/v1/sites/{site_id}/workflow/forms/{form_code}/decision';
  final String siteWorkflowStepComplete =
      '/api/v1/sites/{site_id}/workflow/steps/{step_number}/complete';
  final String siteWorkflowAssignment =
      '/api/v1/sites/{site_id}/workflow/assignments';
  final String siteWorkflowReconcile =
      '/api/v1/sites/{site_id}/workflow/reconcile';
  final String siteWorkflowNotice = '/api/v1/sites/{site_id}/workflow/notices';
  final String siteWorkflowDelivery =
      '/api/v1/sites/{site_id}/workflow/deliveries';
  final String siteWorkflowIssue = '/api/v1/sites/{site_id}/workflow/issues';
  final String siteWorkflowIssueReview =
      '/api/v1/sites/{site_id}/workflow/issues/review';
  final String siteWorkflowIssueDetail =
      '/api/v1/sites/{site_id}/workflow/issues/{issue_id}';
  final String siteWorkflowGapDecision =
      '/api/v1/sites/{site_id}/workflow/issues/{issue_id}/gap-decision';
  final String siteWorkflowTasks = '/api/v1/sites/{site_id}/workflow/tasks';
  final String siteWorkflowTaskSent =
      '/api/v1/sites/{site_id}/workflow/tasks/{task_id}/sent';
  final String siteWorkflowMeasurementPlan =
      '/api/v1/sites/{site_id}/workflow/measurement-plan';
  final String siteWorkflowMaintenanceAcceptance =
      '/api/v1/sites/{site_id}/workflow/maintenance-acceptance';
  final String workflowMaintenanceTemplate =
      '/api/v1/sites/{site_id}/workflow/maintenance-template';
  final String workflowMaintenanceTemplates =
      '/api/v1/workflow/maintenance-templates';
  final String workflowMaintenanceTemplatesList =
      '/api/v1/workflow/maintenance-templates';
  final String workflowMaintenanceTemplateDecision =
      '/api/v1/workflow/maintenance-templates/{template_id}/decision';
  final String workflowMaintenanceTechnicians =
      '/api/v1/workflow/maintenance-technicians';
  final String workflowTechnicalTechnicians =
      '/api/v1/workflow/technical-technicians';
  final String workflowContractAmount =
      '/api/v1/contracts/{contract_id}/amount';
  final String workflowContractPayments =
      '/api/v1/contracts/{contract_id}/payments';
  final String workflowContractPaymentConfirm =
      '/api/v1/contracts/{contract_id}/payments/{receipt_id}/confirm';
  final String workflowStaffResponsibilities =
      '/api/v1/admin/staff/{user_id}/responsibilities';
  final String workflowStaffResponsibility =
      '/api/v1/admin/staff/{user_id}/responsibilities/{responsibility}';
  final String workflowMyResponsibilities = '/api/v1/staff/responsibilities';

  /// Các endpoint thông báo và trợ lý AI.
  final String adminNotifications = '/api/v1/admin/notifications';
  final String adminNotificationRead =
      '/api/v1/admin/notifications/{notificationId}/read';
  final String adminAiFindings = '/api/v1/admin/ai/findings';
  final String adminAiFindingDetail = '/api/v1/admin/ai/findings/{findingId}';
  final String adminAiInstructionRequests =
      '/api/v1/admin/ai/instruction-requests';
  final String adminAiInstructionRequestDetail =
      '/api/v1/admin/ai/instruction-requests/{requestId}';
  final String adminAiInstructions =
      '/api/v1/admin/ai/instruction-requests/{requestId}/instructions';

  /// Sale: phiên, tổng quan, Lead và bằng chứng chăm sóc.
  final String saleSession = '/api/v1/sale/session';
  final String saleOverview = '/api/v1/sale/overview';
  final String saleLeads = '/api/v1/sale/leads';
  final String saleLeadDetail = '/api/v1/sale/leads/{leadId}';
  final String saleLeadFollowUps = '/api/v1/sale/leads/{leadId}/follow-ups';
  final String saleFollowUpDetail = '/api/v1/sale/follow-ups/{followUpId}';
  final String saleProjectVisitSchedules =
      '/api/v1/sale/projects/{projectId}/visit-schedules';
  final String saleLeadConversations =
      '/api/v1/sale/leads/{leadId}/conversations';
  final String saleConversationDetail =
      '/api/v1/sale/conversations/{conversationId}';
  final String saleLeadCareEvaluations =
      '/api/v1/sale/leads/{leadId}/care-evaluations';
  final String saleLeadInsights = '/api/v1/sale/leads/{leadId}/insights';
  final String saleContractRequests = '/api/v1/sale/contract-creation-requests';
  final String saleContractRequestDetail =
      '/api/v1/sale/contract-creation-requests/{requestId}';
  final String saleContractRequestResubmission =
      '/api/v1/sale/contract-creation-requests/{requestId}/resubmissions';
  final String saleSigningRecords = '/api/v1/sale/signing-records';
  final String saleSigningRecordForRequest =
      '/api/v1/sale/contract-creation-requests/{requestId}/signing-records';
  final String saleSigningRecordDetail =
      '/api/v1/sale/signing-records/{recordId}';
  final String saleSigningPhotos =
      '/api/v1/sale/signing-records/{recordId}/photos';
  final String saleSigningConfirmation =
      '/api/v1/sale/signing-records/{recordId}/confirm';
  final String saleProjects = '/api/v1/sale/projects';
  final String saleProjectDetail = '/api/v1/sale/projects/{projectId}';
  final String saleCustomerLinks =
      '/api/v1/sale/projects/{projectId}/customer-links';
  final String saleProjectRequests = '/api/v1/sale/project-requests';
  final String saleProjectRequestDetail =
      '/api/v1/sale/project-requests/{requestId}';
  final String saleNotifications = '/api/v1/sale/notifications';
  final String saleNotificationRead =
      '/api/v1/sale/notifications/{notificationId}/read';

  /// Hồ sơ thương mại: bảng giá, phương án, báo giá và tài liệu hợp đồng.
  final String commercialActivePriceBook = '/api/v1/sale/price-books/active';
  final String commercialAdminPriceBooks = '/api/v1/admin/price-books';
  final String commercialAdminPriceBookDetail =
      '/api/v1/admin/price-books/{priceBookId}';
  final String commercialAdminPriceBookPublish =
      '/api/v1/admin/price-books/{priceBookId}/publish';
  final String commercialAdminProfile = '/api/v1/admin/commercial-profile';
  final String commercialSaleProposals =
      '/api/v1/sale/leads/{leadId}/proposals';
  final String commercialSaleProposalList = '/api/v1/sale/proposals';
  final String commercialSaleProposal = '/api/v1/sale/proposals/{proposalId}';
  final String commercialSaleProposalDrawings =
      '/api/v1/sale/proposals/{proposalId}/drawings';
  final String commercialSaleProposalQuotations =
      '/api/v1/sale/proposals/{proposalId}/quotations';
  final String commercialQuotations = '/api/v1/quotations';
  final String commercialQuotation = '/api/v1/quotations/{quotationId}';
  final String commercialQuotationDocuments =
      '/api/v1/quotations/{quotationId}/documents';
  final String commercialSaleQuotationSubmit =
      '/api/v1/sale/quotations/{quotationId}/submit';
  final String commercialSaleQuotationAccept =
      '/api/v1/sale/quotations/{quotationId}/acceptance';
  final String commercialAdminQuotationDecision =
      '/api/v1/admin/quotations/{quotationId}/decision';
  final String commercialContractPaymentRequests =
      '/api/v1/contracts/{contractId}/payment-requests';
  final String commercialContracts = '/api/v1/contracts/commercial';
  final String commercialPaymentRequestIssue =
      '/api/v1/payment-requests/{paymentRequestId}/issue';
  final String commercialDocument = '/api/v1/documents/{documentId}';
  final String commercialDocumentDelivery =
      '/api/v1/documents/{documentId}/delivery';

  /// Engineer: công trình, lịch, khảo sát, lắp đặt và bảo trì.
  final String engineerSession = '/api/v1/engineer/session';
  final String engineerOverview = '/api/v1/engineer/overview';
  final String engineerProjects = '/api/v1/engineer/projects';
  final String engineerProjectDetail = '/api/v1/engineer/projects/{projectId}';
  final String engineerVisitSchedules =
      '/api/v1/engineer/projects/{projectId}/visit-schedules';
  final String engineerVisitScheduleDetail =
      '/api/v1/engineer/visit-schedules/{scheduleId}';
  final String engineerVisitScheduleChangeRequest =
      '/api/v1/engineer/visit-schedules/{scheduleId}/change-requests';
  final String engineerSiteVisits =
      '/api/v1/engineer/visit-schedules/{scheduleId}/site-visits';
  final String engineerSiteVisitDetail =
      '/api/v1/engineer/site-visits/{siteVisitId}';
  final String engineerLocationChecks =
      '/api/v1/engineer/site-visits/{siteVisitId}/location-checks';
  final String engineerSiteLocation =
      '/api/v1/engineer/projects/{projectId}/sites/{siteId}/location';
  final String engineerSiteCondition =
      '/api/v1/engineer/site-visits/{siteVisitId}/condition';
  final String engineerConstructionReport =
      '/api/v1/engineer/site-visits/{siteVisitId}/construction-report';
  final String engineerInstallationPlan =
      '/api/v1/engineer/projects/{projectId}/installation-plan';
  final String engineerInstallationAgreement =
      '/api/v1/engineer/projects/{projectId}/installation-plan/agreement';
  final String engineerInstallationProgress =
      '/api/v1/engineer/installation-plans/{installationPlanId}/progress-updates';
  final String engineerChecklistCompletion =
      '/api/v1/engineer/installation-milestones/{milestoneId}/checklist-items/{itemId}/completion';
  final String engineerMilestoneCompletion =
      '/api/v1/engineer/installation-milestones/{milestoneId}/completion';
  final String engineerPlanCompletion =
      '/api/v1/engineer/installation-plans/{installationPlanId}/completion';
  final String engineerServiceSchedules = '/api/v1/engineer/service-schedules';
  final String engineerServiceScheduleDetail =
      '/api/v1/engineer/service-schedules/{serviceScheduleId}';
  final String engineerServiceCheckin =
      '/api/v1/engineer/service-schedules/{serviceScheduleId}/checkin';
  final String engineerServiceComplete =
      '/api/v1/engineer/service-schedules/{serviceScheduleId}/complete';
  final String engineerServiceReschedule =
      '/api/v1/engineer/service-schedules/{serviceScheduleId}/reschedule';
  final String adminSiteMaintenance =
      '/api/v1/admin/sites/{siteId}/maintenance';
  final String guestProjectMaintenance =
      '/api/v1/guest/projects/{projectId}/maintenance';
  final String guestProjectMaintenanceDetail =
      '/api/v1/guest/projects/{projectId}/maintenance/{serviceScheduleId}';
  final String guestProjectMaintenanceFeedback =
      '/api/v1/guest/projects/{projectId}/maintenance/{serviceScheduleId}/feedback';
  final String engineerNotifications = '/api/v1/engineer/notifications';
  final String engineerNotificationRead =
      '/api/v1/engineer/notifications/{notificationId}/read';

  /// Guest: đăng ký tài khoản, theo dõi dự án và gửi đánh giá.
  final String guestSession = '/api/v1/guest/session';
  final String guestProjects = '/api/v1/guest/projects';
  final String guestProjectDetail = '/api/v1/guest/projects/{projectId}';
  final String guestProjectProgress =
      '/api/v1/guest/projects/{projectId}/progress';
  final String guestVisitSchedules =
      '/api/v1/guest/projects/{projectId}/visit-schedules';
  final String guestProjectTechnician =
      '/api/v1/guest/projects/{projectId}/technician';
  final String guestSiteVisits =
      '/api/v1/guest/projects/{projectId}/site-visits';
  final String guestSiteVisitDetail =
      '/api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}';
  final String guestSiteVisitFeedback =
      '/api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}/feedback';
  final String guestNotifications = '/api/v1/guest/notifications';
  final String guestNotificationRead =
      '/api/v1/guest/notifications/{notificationId}/read';
}
