import 'package:metalift_mobile/modules/sale/contract_confirmation/controller.dart';
import 'package:metalift_mobile/modules/sale/contracts/controller.dart';
import 'package:metalift_mobile/modules/sale/crm_detail/controller.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/sale/performance/controller.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Controllers theo workflow của module Sale.
class SaleModule {
  SaleModule({required RoleWorkflowApi api})
    : contractConfirmation = SaleContractConfirmationController(api: api),
      contracts = SaleContractsController(api: api),
      crmDetail = SaleCrmDetailController(api: api),
      customers = SaleCustomersController(api: api),
      dashboard = SaleDashboardController(api: api),
      leadIntake = SaleLeadIntakeController(api: api),
      performance = SalePerformanceController(api: api),
      projectHandover = SaleProjectHandoverController(api: api),
      siteWorkflow = SiteWorkflowController(api: api);

  final SaleContractConfirmationController contractConfirmation;
  final SaleContractsController contracts;
  final SaleCrmDetailController crmDetail;
  final SaleCustomersController customers;
  final SaleDashboardController dashboard;
  final SaleLeadIntakeController leadIntake;
  final SalePerformanceController performance;
  final SaleProjectHandoverController projectHandover;
  final SiteWorkflowController siteWorkflow;
}
