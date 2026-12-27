import 'package:metalift_mobile/modules/engineer/construction_report/controller.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/engineer/installation/controller.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_list/controller.dart';
import 'package:metalift_mobile/modules/engineer/projects/controller.dart';
import 'package:metalift_mobile/modules/engineer/survey_checkin/controller.dart';
import 'package:metalift_mobile/modules/engineer/survey_schedule/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Controllers theo workflow của module Kỹ thuật.
class EngineerModule {
  EngineerModule({required RoleWorkflowApi api})
    : constructionReport = EngineerConstructionReportController(api: api),
      dashboard = EngineerDashboardController(api: api),
      installation = EngineerInstallationController(api: api),
      maintenanceExecution = EngineerMaintenanceExecutionController(api: api),
      maintenanceList = EngineerMaintenanceListController(api: api),
      projects = EngineerProjectsController(api: api),
      surveyCheckin = EngineerSurveyCheckinController(api: api),
      surveySchedule = EngineerSurveyScheduleController(api: api),
      siteWorkflow = SiteWorkflowController(api: api);

  final EngineerConstructionReportController constructionReport;
  final EngineerDashboardController dashboard;
  final EngineerInstallationController installation;
  final EngineerMaintenanceExecutionController maintenanceExecution;
  final EngineerMaintenanceListController maintenanceList;
  final EngineerProjectsController projects;
  final EngineerSurveyCheckinController surveyCheckin;
  final EngineerSurveyScheduleController surveySchedule;
  final SiteWorkflowController siteWorkflow;
}
