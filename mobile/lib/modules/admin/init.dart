import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/assignment/controller.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/controller.dart';
import 'package:metalift_mobile/modules/admin/dashboard/controller.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/installation_templates/controller.dart';
import 'package:metalift_mobile/modules/admin/lead_management/controller.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/reviews/controller.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/delete_admin_ai_chat_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_briefing_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_messages_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_sessions_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_communication_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employee_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employees_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_lead_communications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_location_review_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_location_reviews_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_overview_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_maintenance_history_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_timeline_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sale_care_evaluations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sales_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_schedule_change_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_schedule_change_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_templates_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_visit_feedback_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_maintenance_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_media_access_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_admin_ai_chat_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_admin_employee_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_message_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_notify_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_stream_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_assignment_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_create_employee_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_template_activate_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_template_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_installation_templates_seed_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_location_review_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_maintenance_checkin_review_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_notification_read_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_project_installation_template_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_schedule_change_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_site_maintenance_api.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Controllers thuộc module Admin, khởi tạo từ các client dùng chung.
class AdminModule {
  AdminModule({
    required ServiceApi serviceApi,
    required Setting setting,
    required RoleWorkflowApi roleApi,
  }) : dashboard = AdminDashboardController(
         sessionApi: GetAdminSessionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         overviewApi: GetAdminOverviewApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       projects = AdminProjectsController(
         projectsApi: GetAdminProjectsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         projectDetailApi: GetAdminProjectDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         projectTimelineApi: GetAdminProjectTimelineApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         projectRequestsApi: GetAdminProjectRequestsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         maintenanceTechniciansApi: GetMaintenanceTechniciansApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         maintenanceApi: PostAdminSiteMaintenanceApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         maintenanceHistoryApi: GetAdminProjectMaintenanceHistoryApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         mediaAccessApi: GetMediaAccessApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       reviews = AdminReviewsController(
         locationReviewsApi: GetAdminLocationReviewsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         locationReviewDetailApi: GetAdminLocationReviewDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         locationReviewDecisionApi: PostAdminLocationReviewDecisionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         scheduleChangeRequestsApi: GetAdminScheduleChangeRequestsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         scheduleChangeRequestDetailApi: GetAdminScheduleChangeRequestDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         scheduleChangeDecisionApi: PostAdminScheduleChangeDecisionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         maintenanceCheckinReviewApi: PostAdminMaintenanceCheckinReviewApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       installationTemplates = AdminInstallationTemplatesController(
         listApi: GetAdminTemplatesApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         createApi: PostAdminInstallationTemplateApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         seedDefaultsApi: PostAdminInstallationTemplatesSeedApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         activateApi: PostAdminInstallationTemplateActivateApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         assignProjectTemplateApi: PostAdminProjectInstallationTemplateApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       assignment = AdminAssignmentController(
         templatesApi: GetAdminTemplatesApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         projectRequestDetailApi: GetAdminProjectRequestDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         techniciansApi: GetAdminTechniciansApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         assignmentApi: PostAdminAssignmentApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       contractRequests = AdminContractRequestsController(api: roleApi),
       employees = AdminEmployeesController(
         employeesApi: GetAdminEmployeesApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         employeeDetailApi: GetAdminEmployeeDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         salesApi: GetAdminSalesApi(serviceApi: serviceApi, setting: setting),
         techniciansApi: GetAdminTechniciansApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         saleCareEvaluationsApi: GetAdminSaleCareEvaluationsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         visitFeedbackApi: GetAdminVisitFeedbackApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         leadCommunicationsApi: GetAdminLeadCommunicationsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         communicationDetailApi: GetAdminCommunicationDetailApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         mediaAccessApi: GetMediaAccessApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         createEmployeeApi: PostAdminCreateEmployeeApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         updateEmployeeApi: PatchAdminEmployeeApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       notifications = AdminNotificationsController(
         notificationsApi: GetAdminNotificationsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         notificationReadApi: PostAdminNotificationReadApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       ai = AdminAiController(
         aiFindingsApi: GetAdminAiFindingsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiInstructionRequestsApi: GetAdminAiInstructionRequestsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiInstructionApi: PostAdminAiInstructionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatSessionsApi: GetAdminAiChatSessionsApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatMessagesApi: GetAdminAiChatMessagesApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatSendApi: PostAdminAiChatMessageApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatStreamApi: PostAdminAiChatStreamApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatNotifyApi: PostAdminAiChatNotifyApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatBriefingApi: GetAdminAiChatBriefingApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatUpdateSessionApi: PatchAdminAiChatSessionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
         aiChatDeleteSessionApi: DeleteAdminAiChatSessionApi(
           serviceApi: serviceApi,
           setting: setting,
         ),
       ),
       leadManagement = AdminLeadManagementController(api: roleApi),
       systemConfiguration = const AdminSystemConfigurationController(),
       siteWorkflow = SiteWorkflowController(api: roleApi);

  final AdminDashboardController dashboard;
  final AdminProjectsController projects;
  final AdminAssignmentController assignment;
  final AdminContractRequestsController contractRequests;
  final AdminEmployeesController employees;
  final AdminNotificationsController notifications;
  final AdminAiController ai;
  final AdminLeadManagementController leadManagement;
  final AdminSystemConfigurationController systemConfiguration;
  final SiteWorkflowController siteWorkflow;
  final AdminReviewsController reviews;
  final AdminInstallationTemplatesController installationTemplates;
}
