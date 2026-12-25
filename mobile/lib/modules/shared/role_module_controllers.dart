import 'package:metalift_mobile/modules/admin/lead_management/controller.dart';
import 'package:metalift_mobile/modules/common/account_activation/controller.dart';
import 'package:metalift_mobile/modules/common/profile/controller.dart';
import 'package:metalift_mobile/modules/customer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/customer/engineer_contact/controller.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/customer/project_progress/controller.dart';
import 'package:metalift_mobile/modules/customer/service_feedback/controller.dart';
import 'package:metalift_mobile/modules/engineer/construction_report/controller.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/engineer/installation/controller.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_list/controller.dart';
import 'package:metalift_mobile/modules/engineer/projects/controller.dart';
import 'package:metalift_mobile/modules/engineer/survey_checkin/controller.dart';
import 'package:metalift_mobile/modules/engineer/survey_schedule/controller.dart';
import 'package:metalift_mobile/modules/sale/contract_confirmation/controller.dart';
import 'package:metalift_mobile/modules/sale/contracts/controller.dart';
import 'package:metalift_mobile/modules/sale/crm_detail/controller.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/sale/performance/controller.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/shared/chat/controller.dart';
import 'package:metalift_mobile/modules/shared/conversation_analysis/controller.dart';
import 'package:metalift_mobile/modules/shared/notifications/controller.dart';
import 'package:metalift_mobile/modules/shared/voice_call/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Bộ controller theo feature được tạo từ một workflow API đã xác thực.
class RoleModuleControllers {
  /// Tạo controller có ranh giới endpoint riêng cho từng feature.
  RoleModuleControllers({required RoleWorkflowApi api})
    : commonAccountActivation = CommonAccountActivationController(api: api),
      commonProfile = CommonProfileController(api: api),
      customerDashboard = CustomerDashboardController(api: api),
      customerEngineerContact = CustomerEngineerContactController(api: api),
      customerMaintenance = CustomerMaintenanceController(api: api),
      customerProjectProgress = CustomerProjectProgressController(api: api),
      customerServiceFeedback = CustomerServiceFeedbackController(api: api),
      engineerConstructionReport = EngineerConstructionReportController(
        api: api,
      ),
      engineerDashboard = EngineerDashboardController(api: api),
      engineerInstallation = EngineerInstallationController(api: api),
      engineerMaintenanceExecution = EngineerMaintenanceExecutionController(
        api: api,
      ),
      engineerMaintenanceList = EngineerMaintenanceListController(api: api),
      engineerProjects = EngineerProjectsController(api: api),
      engineerSurveyCheckin = EngineerSurveyCheckinController(api: api),
      engineerSurveySchedule = EngineerSurveyScheduleController(api: api),
      saleContractConfirmation = SaleContractConfirmationController(api: api),
      saleContracts = SaleContractsController(api: api),
      saleCrmDetail = SaleCrmDetailController(api: api),
      saleCustomers = SaleCustomersController(api: api),
      saleDashboard = SaleDashboardController(api: api),
      saleLeadIntake = SaleLeadIntakeController(api: api),
      salePerformance = SalePerformanceController(api: api),
      saleProjectHandover = SaleProjectHandoverController(api: api),
      sharedChat = SharedChatController(api: api),
      sharedConversationAnalysis = SharedConversationAnalysisController(
        api: api,
      ),
      sharedVoiceCall = SharedVoiceCallController(api: api),
      sharedNotifications = SharedNotificationsController(api: api),
      adminLeadManagement = AdminLeadManagementController(api: api);

  final CommonAccountActivationController commonAccountActivation;
  final CommonProfileController commonProfile;
  final CustomerDashboardController customerDashboard;
  final CustomerEngineerContactController customerEngineerContact;
  final CustomerMaintenanceController customerMaintenance;
  final CustomerProjectProgressController customerProjectProgress;
  final CustomerServiceFeedbackController customerServiceFeedback;
  final EngineerConstructionReportController engineerConstructionReport;
  final EngineerDashboardController engineerDashboard;
  final EngineerInstallationController engineerInstallation;
  final EngineerMaintenanceExecutionController engineerMaintenanceExecution;
  final EngineerMaintenanceListController engineerMaintenanceList;
  final EngineerProjectsController engineerProjects;
  final EngineerSurveyCheckinController engineerSurveyCheckin;
  final EngineerSurveyScheduleController engineerSurveySchedule;
  final SaleContractConfirmationController saleContractConfirmation;
  final SaleContractsController saleContracts;
  final SaleCrmDetailController saleCrmDetail;
  final SaleCustomersController saleCustomers;
  final SaleDashboardController saleDashboard;
  final SaleLeadIntakeController saleLeadIntake;
  final SalePerformanceController salePerformance;
  final SaleProjectHandoverController saleProjectHandover;
  final SharedChatController sharedChat;
  final SharedConversationAnalysisController sharedConversationAnalysis;
  final SharedVoiceCallController sharedVoiceCall;
  final SharedNotificationsController sharedNotifications;
  final AdminLeadManagementController adminLeadManagement;
}
