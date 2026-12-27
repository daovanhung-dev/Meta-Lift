import 'package:metalift_mobile/modules/customer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/customer/engineer_contact/controller.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/customer/project_progress/controller.dart';
import 'package:metalift_mobile/modules/customer/service_feedback/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Controllers theo workflow của module Khách hàng.
class CustomerModule {
  CustomerModule({required RoleWorkflowApi api})
    : dashboard = CustomerDashboardController(api: api),
      engineerContact = CustomerEngineerContactController(api: api),
      maintenance = CustomerMaintenanceController(api: api),
      projectProgress = CustomerProjectProgressController(api: api),
      serviceFeedback = CustomerServiceFeedbackController(api: api),
      siteWorkflow = SiteWorkflowController(api: api);

  final CustomerDashboardController dashboard;
  final CustomerEngineerContactController engineerContact;
  final CustomerMaintenanceController maintenance;
  final CustomerProjectProgressController projectProgress;
  final CustomerServiceFeedbackController serviceFeedback;
  final SiteWorkflowController siteWorkflow;
}
