// Facade export các screen được router dùng chung trong ứng dụng.
// File này chỉ gom tên màn hình; controller và implementation vẫn thuộc
// module nghiệp vụ sở hữu screen.
// Common: kích hoạt tài khoản và hồ sơ cá nhân.
export '../common/account_activation/screen.dart' show AccountActivationScreen;
export '../common/profile/screen.dart' show CommonProfileScreen;
// Customer: workspace khách hàng, dù API backend dùng namespace guest.
export '../customer/dashboard/screen.dart' show CustomerDashboardScreen;
export '../customer/engineer_contact/screen.dart'
    show CustomerEngineerContactScreen;
export '../customer/maintenance/screen.dart' show CustomerMaintenanceScreen;
export '../customer/project_progress/screen.dart'
    show CustomerProjectProgressScreen;
export '../customer/service_feedback/screen.dart'
    show CustomerServiceFeedbackScreen;
// Engineer: lịch, khảo sát, công trình, lắp đặt và bảo trì.
export '../engineer/construction_report/screen.dart'
    show EngineerOhCompletionReportScreen;
export '../engineer/dashboard/screen.dart' show EngineerDashboardScreen;
export '../engineer/installation/screen.dart' show EngineerInstallationScreen;
export '../engineer/maintenance_execution/screen.dart'
    show EngineerMaintenanceExecutionScreen;
export '../engineer/maintenance_list/screen.dart'
    show EngineerMaintenanceListScreen;
export '../engineer/projects/screen.dart'
    show
        EngineerProjectListScreen,
        EngineerInstallationPickerScreen,
        EngineerProjectDetailScreen;
export '../engineer/survey_checkin/screen.dart'
    show EngineerSurveyCheckinScreen;
export '../engineer/survey_schedule/screen.dart'
    show EngineerSurveyScheduleScreen, EngineerVisitScheduleDetailScreen;
// Sale: dashboard, CRM, khách hàng, hợp đồng và bàn giao.
export '../sale/contract_confirmation/screen.dart'
    show SaleContractConfirmationScreen;
export '../sale/contracts/screen.dart'
    show
        SaleContractScreen,
        SaleSigningRecordsScreen,
        SaleContractRequestDetailScreen,
        SaleSigningScheduleScreen;
export '../sale/crm_detail/screen.dart'
    show
        SaleCrmDetailScreen,
        SaleLeadConversationsScreen,
        SaleConversationDetailScreen,
        SaleLeadCareEvaluationsScreen,
        SaleContractRequestCreateScreen;
export '../sale/customers/screen.dart' show SaleCustomerListScreen;
export '../sale/dashboard/screen.dart' show SaleDashboardScreen;
export '../sale/lead_intake/screen.dart' show SaleCreateLeadScreen;
export '../sale/performance/screen.dart' show SalePerformanceScreen;
export '../sale/project_handover/screen.dart'
    show
        SaleProjectHandoverScreen,
        SaleCustomerLinkScreen,
        SaleProjectRequestDetailScreen;
// Shared: liên lạc, thông báo và component dùng bởi nhiều role.
export '../shared/chat/screen.dart' show SharedChatScreen;
export '../shared/conversation_analysis/screen.dart'
    show SharedAiConversationAnalysisScreen;
export '../shared/voice_call/screen.dart' show SharedVoiceCallScreen;
export 'notifications/screen.dart';
export 'workspace_data.dart' show WorkspaceData;
export 'workspace_feature_screen.dart'
    show
        RoleFeatureScreen,
        WorkspaceFormAction,
        WorkspaceFormField,
        WorkspaceSummaryCard,
        WorkspaceActionDialog,
        WorkspaceRecordCard,
        WorkspaceScreenIdBadge;
