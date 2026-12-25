import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/ai/screen.dart';
import 'package:metalift_mobile/modules/admin/assignment/controller.dart';
import 'package:metalift_mobile/modules/admin/assignment/screen.dart';
import 'package:metalift_mobile/modules/admin/dashboard/controller.dart';
import 'package:metalift_mobile/modules/admin/dashboard/screen.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/employees/detail_screen.dart';
import 'package:metalift_mobile/modules/admin/employees/screen.dart';
import 'package:metalift_mobile/modules/admin/lead_management/screen.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/admin/notifications/screen.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/projects/detail_screen.dart';
import 'package:metalift_mobile/modules/admin/projects/screen.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/controller.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/screen.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/modules/auth/login/screen.dart';
import 'package:metalift_mobile/modules/shared/role_feature_screens.dart';
import 'package:metalift_mobile/modules/shared/role_module_controllers.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_shell.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_communication_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employee_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employees_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_lead_communications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_overview_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_timeline_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sale_care_evaluations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sales_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_visit_feedback_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_media_access_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_assignment_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_notification_read_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  final setting = Setting();
  final database = await AppDatabase.open(setting: setting);
  final authServiceApi = ServiceApi(setting: setting);
  final loginController = LoginController(
    loginApi: PostAuthLoginApi(serviceApi: authServiceApi, setting: setting),
    refreshApi: PostAuthRefreshApi(
      serviceApi: authServiceApi,
      setting: setting,
    ),
    authTokensQuery: AuthTokensQuery(database),
  );
  final serviceApi = ServiceApi(setting: setting, authSession: loginController);
  final adminDashboardController = AdminDashboardController(
    sessionApi: GetAdminSessionApi(serviceApi: serviceApi, setting: setting),
    overviewApi: GetAdminOverviewApi(serviceApi: serviceApi, setting: setting),
  );
  final adminProjectsController = AdminProjectsController(
    projectsApi: GetAdminProjectsApi(serviceApi: serviceApi, setting: setting),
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
  );
  final adminAssignmentController = AdminAssignmentController(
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
  );
  final adminEmployeesController = AdminEmployeesController(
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
    mediaAccessApi: GetMediaAccessApi(serviceApi: serviceApi, setting: setting),
  );
  final adminNotificationsController = AdminNotificationsController(
    notificationsApi: GetAdminNotificationsApi(
      serviceApi: serviceApi,
      setting: setting,
    ),
    notificationReadApi: PostAdminNotificationReadApi(
      serviceApi: serviceApi,
      setting: setting,
    ),
  );
  final adminAiController = AdminAiController(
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
  );
  final roleApi = RoleWorkflowApi(serviceApi: serviceApi, setting: setting);
  final roleController = RoleWorkspaceController(api: roleApi);
  final roleModules = RoleModuleControllers(api: roleApi);

  runApp(
    MetaLiftApp(
      setting: setting,
      database: database,
      authServiceApi: authServiceApi,
      serviceApi: serviceApi,
      loginController: loginController,
      adminDashboardController: adminDashboardController,
      adminProjectsController: adminProjectsController,
      adminAssignmentController: adminAssignmentController,
      adminEmployeesController: adminEmployeesController,
      adminNotificationsController: adminNotificationsController,
      adminAiController: adminAiController,
      roleController: roleController,
      roleModules: roleModules,
    ),
  );
}

/// Ứng dụng gốc và composition root cho luồng Admin mobile.
class MetaLiftApp extends StatefulWidget {
  /// Tạo ứng dụng từ dependency đã khởi tạo trong [main].
  const MetaLiftApp({
    required this.setting,
    required this.database,
    required this.authServiceApi,
    required this.serviceApi,
    required this.loginController,
    required this.adminDashboardController,
    required this.adminProjectsController,
    required this.adminAssignmentController,
    required this.adminEmployeesController,
    required this.adminNotificationsController,
    required this.adminAiController,
    required this.roleController,
    required this.roleModules,
    super.key,
  });

  /// Cấu hình môi trường dùng chung.
  final Setting setting;

  /// Database SQLite của thiết bị.
  final AppDatabase database;

  /// Client chỉ dùng cho login và refresh token.
  final ServiceApi authServiceApi;

  /// Client có token cho các API nghiệp vụ.
  final ServiceApi serviceApi;

  /// Controller đăng nhập và session.
  final LoginController loginController;

  /// Controller nghiệp vụ Admin.
  final AdminDashboardController adminDashboardController;
  final AdminProjectsController adminProjectsController;
  final AdminAssignmentController adminAssignmentController;
  final AdminEmployeesController adminEmployeesController;
  final AdminNotificationsController adminNotificationsController;
  final AdminAiController adminAiController;

  /// Điều phối session và API workflow cho Sale, Kỹ thuật và Khách hàng.
  final RoleWorkspaceController roleController;

  /// Controller injecté selon le feature et son contrat endpoint.
  final RoleModuleControllers roleModules;

  @override
  State<MetaLiftApp> createState() => _MetaLiftAppState();
}

class _MetaLiftAppState extends State<MetaLiftApp> {
  late final GoRouter _router = _createRouter();
  AdminSessionModel? _session;
  WorkspaceSession? _workspaceSession;
  String? _loginNotice;
  String? _bootstrapError;
  bool _bootstrapComplete = false;
  bool _authorized = false;
  bool _checkingSession = false;

  String get _homePath =>
      _session != null ? '/admin' : _workspaceSession?.homePath ?? '/login';

  @override
  void initState() {
    super.initState();
    unawaited(_restoreRememberedSession());
  }

  @override
  void dispose() {
    _router.dispose();
    widget.authServiceApi.close();
    widget.serviceApi.close();
    unawaited(widget.database.close());
    super.dispose();
  }

  GoRouter _createRouter() => GoRouter(
    initialLocation: '/bootstrap',
    redirect: (context, state) {
      final path = state.uri.path;
      if (!_bootstrapComplete) {
        return path == '/bootstrap' ? null : '/bootstrap';
      }
      if (!_authorized) {
        return path == '/login' ||
                path == '/bootstrap' ||
                path == '/common/activate'
            ? null
            : '/login';
      }
      if (path == '/login' ||
          path == '/bootstrap' ||
          path == '/common/activate') {
        return _homePath;
      }
      if (path.startsWith('/admin') && _homePath != '/admin') return _homePath;
      if (path.startsWith('/sale') && _homePath != '/sale') return _homePath;
      if (path.startsWith('/engineer') && _homePath != '/engineer') {
        return _homePath;
      }
      if (path.startsWith('/customer') && _homePath != '/customer') {
        return _homePath;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/bootstrap',
        builder: (context, state) => _SessionBootstrapScreen(
          error: _bootstrapError,
          isChecking: _checkingSession,
          onRetry: _restoreRememberedSession,
          onUseAnotherAccount: _showLogin,
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          setting: widget.setting,
          controller: widget.loginController,
          notice: _loginNotice,
          onAuthenticated: _acceptLogin,
        ),
      ),
      GoRoute(
        path: '/common/activate',
        builder: (context, state) => AccountActivationScreen(
          controller: widget.roleModules.commonAccountActivation,
          onActivated: () => _router.go('/login'),
        ),
      ),
      GoRoute(
        path: '/shared/call',
        builder: (context, state) => SharedVoiceCallScreen(
          controller: widget.roleModules.sharedVoiceCall,
          phoneNumber: state.uri.queryParameters['phone'],
          contactName: state.uri.queryParameters['name'],
          leadId: state.uri.queryParameters['leadId'],
          projectId: state.uri.queryParameters['projectId'],
        ),
      ),
      GoRoute(
        path: '/shared/chat',
        builder: (context, state) => SharedChatScreen(
          controller: widget.roleModules.sharedChat,
          leadId: state.uri.queryParameters['leadId'],
          projectId: state.uri.queryParameters['projectId'],
          customerMode: state.uri.queryParameters['mode'] == 'customer',
          customerName: state.uri.queryParameters['name'],
        ),
      ),
      GoRoute(
        path: '/shared/notifications',
        builder: (context, state) => RoleNotificationsScreen(
          controller: widget.roleModules.sharedNotifications,
          role:
              state.uri.queryParameters['role'] ??
              _workspaceSession?.role ??
              'SALE',
        ),
      ),
      GoRoute(
        path: '/shared/analysis/:leadId',
        builder: (context, state) => SharedAiConversationAnalysisScreen(
          controller: widget.roleModules.sharedConversationAnalysis,
          leadId: state.pathParameters['leadId']!,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AdminWorkspaceShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (context, state) => AdminOverviewScreen(
                  controller: widget.adminDashboardController,
                  session: _session!,
                  onLogout: _logout,
                ),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    builder: (context, state) => AdminNotificationsScreen(
                      controller: widget.adminNotificationsController,
                      session: _session!,
                    ),
                  ),
                  GoRoute(
                    path: 'leads',
                    builder: (context, state) => AdminLeadManagementScreen(
                      controller: widget.roleModules.adminLeadManagement,
                    ),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) =>
                        const AdminSystemConfigurationScreen(
                          controller: AdminSystemConfigurationController(),
                        ),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => CommonProfileScreen(
                      controller: widget.roleModules.commonProfile,
                      endpointKey: 'admin.session',
                      onLogout: _logout,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/projects',
                builder: (context, state) => AdminProjectsScreen(
                  controller: widget.adminProjectsController,
                  session: _session!,
                  onLogout: _logout,
                ),
                routes: [
                  GoRoute(
                    path: 'assignment/:requestId',
                    builder: (context, state) => AdminAssignmentScreen(
                      controller: widget.adminAssignmentController,
                      requestId: state.pathParameters['requestId']!,
                    ),
                  ),
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => AdminProjectDetailScreen(
                      controller: widget.adminProjectsController,
                      projectId: state.pathParameters['projectId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/employees',
                builder: (context, state) => AdminEmployeesScreen(
                  controller: widget.adminEmployeesController,
                  session: _session!,
                  onLogout: _logout,
                ),
                routes: [
                  GoRoute(
                    path: ':employeeId',
                    builder: (context, state) => AdminEmployeeDetailScreen(
                      controller: widget.adminEmployeesController,
                      employeeId: state.pathParameters['employeeId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/ai',
                builder: (context, state) => AdminAiScreen(
                  controller: widget.adminAiController,
                  session: _session!,
                  onLogout: _logout,
                ),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RoleWorkspaceShell(
          navigationShell: navigationShell,
          roleLabel: 'Sale',
          onProfile: () => context.go('/sale/profile'),
          onLogout: _logout,
          onNotifications: () => context.push(
            '/shared/notifications?role=${_workspaceSession?.role ?? 'SALE'}',
          ),
          destinations: const [
            RoleWorkspaceDestination(
              label: 'Tổng quan',
              icon: Icons.dashboard_outlined,
              selectedIcon: Icons.dashboard_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Khách hàng',
              icon: Icons.person_search_outlined,
              selectedIcon: Icons.person_search_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Hợp đồng',
              icon: Icons.description_outlined,
              selectedIcon: Icons.description_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Hiệu suất',
              icon: Icons.insights_outlined,
              selectedIcon: Icons.insights_rounded,
            ),
          ],
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sale',
                builder: (context, state) => SaleDashboardScreen(
                  controller: widget.roleModules.saleDashboard,
                  onOpenHandover: () => context.push('/sale/handover'),
                ),
                routes: [
                  GoRoute(
                    path: 'handover',
                    builder: (context, state) => SaleProjectHandoverScreen(
                      controller: widget.roleModules.saleProjectHandover,
                      onOpenRequest: (requestId) =>
                          context.push('/sale/handover/request/$requestId'),
                      onLinkCustomer: () => context.push('/sale/handover/link'),
                    ),
                    routes: [
                      GoRoute(
                        path: 'link',
                        builder: (context, state) => SaleCustomerLinkScreen(
                          controller: widget.roleModules.saleProjectHandover,
                        ),
                      ),
                      GoRoute(
                        path: 'request/:requestId',
                        builder: (context, state) =>
                            SaleProjectRequestDetailScreen(
                              controller:
                                  widget.roleModules.saleProjectHandover,
                              requestId: state.pathParameters['requestId']!,
                            ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => CommonProfileScreen(
                      controller: widget.roleModules.commonProfile,
                      endpointKey: 'sale.session',
                      onLogout: _logout,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sale/customers',
                builder: (context, state) => SaleCustomerListScreen(
                  controller: widget.roleModules.saleCustomers,
                  onCreateLead: () => context.push('/sale/customers/new'),
                  onOpenLead: (leadId) =>
                      context.push('/sale/customers/$leadId'),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => SaleCreateLeadScreen(
                      controller: widget.roleModules.saleLeadIntake,
                    ),
                  ),
                  GoRoute(
                    path: ':leadId',
                    builder: (context, state) => SaleCrmDetailScreen(
                      controller: widget.roleModules.saleCrmDetail,
                      leadId: state.pathParameters['leadId']!,
                      onCall: () => context.push(
                        '/shared/call?leadId=${state.pathParameters['leadId']}',
                      ),
                      onChat: () => context.push(
                        '/shared/chat?leadId=${state.pathParameters['leadId']}',
                      ),
                      onAnalysis: () => context.push(
                        '/shared/analysis/${state.pathParameters['leadId']}',
                      ),
                      onConversations: () => context.push(
                        '/sale/customers/${state.pathParameters['leadId']}/conversations',
                      ),
                      onCareEvaluations: () => context.push(
                        '/sale/customers/${state.pathParameters['leadId']}/care',
                      ),
                      onCreateContractRequest: () => context.push(
                        '/sale/customers/${state.pathParameters['leadId']}/contract-request',
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'conversations',
                        builder: (context, state) => SaleLeadConversationsScreen(
                          controller: widget.roleModules.saleCrmDetail,
                          leadId: state.pathParameters['leadId']!,
                          onOpenConversation: (conversationId) => context.push(
                            '/sale/customers/${state.pathParameters['leadId']}/conversations/$conversationId',
                          ),
                        ),
                        routes: [
                          GoRoute(
                            path: ':conversationId',
                            builder: (context, state) =>
                                SaleConversationDetailScreen(
                                  controller: widget.roleModules.saleCrmDetail,
                                  conversationId:
                                      state.pathParameters['conversationId']!,
                                ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'care',
                        builder: (context, state) =>
                            SaleLeadCareEvaluationsScreen(
                              controller: widget.roleModules.saleCrmDetail,
                              leadId: state.pathParameters['leadId']!,
                            ),
                      ),
                      GoRoute(
                        path: 'contract-request',
                        builder: (context, state) =>
                            SaleContractRequestCreateScreen(
                              controller: widget.roleModules.saleCrmDetail,
                              leadId: state.pathParameters['leadId']!,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sale/contracts',
                builder: (context, state) => SaleContractScreen(
                  controller: widget.roleModules.saleContracts,
                  onOpenRecord: (recordId) =>
                      context.push('/sale/contracts/signing/$recordId'),
                  onOpenRequest: (requestId) =>
                      context.push('/sale/contracts/request/$requestId'),
                  onOpenSigningRecords: () =>
                      context.push('/sale/contracts/records'),
                ),
                routes: [
                  GoRoute(
                    path: 'records',
                    builder: (context, state) => SaleSigningRecordsScreen(
                      controller: widget.roleModules.saleContracts,
                      onOpenRecord: (recordId) =>
                          context.push('/sale/contracts/signing/$recordId'),
                    ),
                  ),
                  GoRoute(
                    path: 'request/:requestId',
                    builder: (context, state) => SaleContractRequestDetailScreen(
                      controller: widget.roleModules.saleContracts,
                      requestId: state.pathParameters['requestId']!,
                      onScheduleSigning: () => context.push(
                        '/sale/contracts/request/${state.pathParameters['requestId']}/schedule',
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'schedule',
                        builder: (context, state) => SaleSigningScheduleScreen(
                          controller: widget.roleModules.saleContracts,
                          requestId: state.pathParameters['requestId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'signing/:recordId',
                    builder: (context, state) => SaleContractConfirmationScreen(
                      controller: widget.roleModules.saleContractConfirmation,
                      recordId: state.pathParameters['recordId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sale/performance',
                builder: (context, state) => SalePerformanceScreen(
                  controller: widget.roleModules.salePerformance,
                ),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RoleWorkspaceShell(
          navigationShell: navigationShell,
          roleLabel: 'Kỹ thuật',
          identityName: _workspaceSession?.displayName,
          onProfile: () => context.go('/engineer/profile'),
          onLogout: _logout,
          onNotifications: () => context.push(
            '/shared/notifications?role=${_workspaceSession?.role ?? 'TECHNICIAN'}',
          ),
          destinations: const [
            RoleWorkspaceDestination(
              label: 'Lịch trình',
              icon: Icons.dashboard_outlined,
              selectedIcon: Icons.dashboard_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Công trình',
              icon: Icons.apartment_outlined,
              selectedIcon: Icons.apartment_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Lắp đặt',
              icon: Icons.precision_manufacturing_outlined,
              selectedIcon: Icons.precision_manufacturing,
            ),
            RoleWorkspaceDestination(
              label: 'Bảo trì',
              icon: Icons.build_outlined,
              selectedIcon: Icons.build_rounded,
            ),
          ],
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/engineer',
                builder: (context, state) => EngineerDashboardScreen(
                  controller: widget.roleModules.engineerDashboard,
                  maintenanceController:
                      widget.roleModules.engineerMaintenanceList,
                  onOpenProjects: () => context.go('/engineer/projects'),
                  onOpenVisit: (scheduleId) =>
                      context.push('/engineer/schedule-detail/$scheduleId'),
                  onCheckIn: (scheduleId) =>
                      context.push('/engineer/survey/$scheduleId'),
                ),
                routes: [
                  GoRoute(
                    path: 'schedule/:projectId',
                    builder: (context, state) => EngineerSurveyScheduleScreen(
                      controller: widget.roleModules.engineerSurveySchedule,
                      projectId: state.pathParameters['projectId']!,
                      onOpenSchedule: (scheduleId) =>
                          context.push('/engineer/schedule-detail/$scheduleId'),
                    ),
                  ),
                  GoRoute(
                    path: 'schedule-detail/:scheduleId',
                    builder: (context, state) => EngineerVisitScheduleDetailScreen(
                      controller: widget.roleModules.engineerSurveySchedule,
                      scheduleId: state.pathParameters['scheduleId']!,
                      onCheckIn: () => context.push(
                        '/engineer/survey/${state.pathParameters['scheduleId']}',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'survey/:scheduleId',
                    builder: (context, state) => EngineerSurveyCheckinScreen(
                      controller: widget.roleModules.engineerSurveyCheckin,
                      scheduleId: state.pathParameters['scheduleId']!,
                      onOpenReport: (siteVisitId) =>
                          context.push('/engineer/oh/$siteVisitId'),
                    ),
                  ),
                  GoRoute(
                    path: 'oh/:siteVisitId',
                    builder: (context, state) =>
                        EngineerOhCompletionReportScreen(
                          controller:
                              widget.roleModules.engineerConstructionReport,
                          siteVisitId: state.pathParameters['siteVisitId']!,
                        ),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => CommonProfileScreen(
                      controller: widget.roleModules.commonProfile,
                      endpointKey: 'engineer.session',
                      onLogout: _logout,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/engineer/projects',
                builder: (context, state) => EngineerProjectListScreen(
                  controller: widget.roleModules.engineerProjects,
                  onOpenProject: (projectId) =>
                      context.push('/engineer/projects/$projectId'),
                ),
                routes: [
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => EngineerProjectDetailScreen(
                      controller: widget.roleModules.engineerProjects,
                      projectId: state.pathParameters['projectId']!,
                      onSchedule: () => context.push(
                        '/engineer/schedule/${state.pathParameters['projectId']}',
                      ),
                      onInstallation: () => context.push(
                        '/engineer/installation/${state.pathParameters['projectId']}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/engineer/installation',
                builder: (context, state) => EngineerInstallationPickerScreen(
                  controller: widget.roleModules.engineerProjects,
                  onOpenProject: (projectId) =>
                      context.push('/engineer/installation/$projectId'),
                ),
                routes: [
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => EngineerInstallationScreen(
                      controller: widget.roleModules.engineerInstallation,
                      projectId: state.pathParameters['projectId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/engineer/maintenance',
                builder: (context, state) => EngineerMaintenanceListScreen(
                  controller: widget.roleModules.engineerMaintenanceList,
                  onOpenTask: (scheduleId) =>
                      context.push('/engineer/maintenance/$scheduleId'),
                ),
                routes: [
                  GoRoute(
                    path: ':scheduleId',
                    builder: (context, state) =>
                        EngineerMaintenanceExecutionScreen(
                          controller:
                              widget.roleModules.engineerMaintenanceExecution,
                          scheduleId: state.pathParameters['scheduleId']!,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RoleWorkspaceShell(
          navigationShell: navigationShell,
          roleLabel: 'Khách hàng',
          onProfile: () => context.go('/customer/profile'),
          onLogout: _logout,
          onNotifications: () => context.push(
            '/shared/notifications?role=${_workspaceSession?.role ?? 'CUSTOMER'}',
          ),
          destinations: const [
            RoleWorkspaceDestination(
              label: 'Dự án',
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Tiến độ',
              icon: Icons.timeline_outlined,
              selectedIcon: Icons.timeline_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Kỹ thuật',
              icon: Icons.engineering_outlined,
              selectedIcon: Icons.engineering_rounded,
            ),
            RoleWorkspaceDestination(
              label: 'Bảo trì',
              icon: Icons.build_outlined,
              selectedIcon: Icons.build_rounded,
            ),
          ],
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customer',
                builder: (context, state) => CustomerDashboardScreen(
                  controller: widget.roleModules.customerDashboard,
                  onOpenProject: (projectId) =>
                      context.push('/customer/progress/$projectId'),
                  onOpenTechnician: (projectId) =>
                      context.push('/customer/engineer/$projectId'),
                ),
                routes: [
                  GoRoute(
                    path: 'feedback/:projectId/:siteVisitId',
                    builder: (context, state) => CustomerServiceFeedbackScreen(
                      controller: widget.roleModules.customerServiceFeedback,
                      projectId: state.pathParameters['projectId']!,
                      siteVisitId: state.pathParameters['siteVisitId']!,
                    ),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => CommonProfileScreen(
                      controller: widget.roleModules.commonProfile,
                      endpointKey: 'guest.session',
                      onLogout: _logout,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customer/progress',
                builder: (context, state) => CustomerProjectProgressScreen(
                  controller: widget.roleModules.customerProjectProgress,
                  onOpenProject: (projectId) =>
                      context.push('/customer/progress/$projectId'),
                  onOpenFeedback: (siteVisitId) => context.push(
                    '/customer/feedback/${state.pathParameters['projectId'] ?? ''}/$siteVisitId',
                  ),
                ),
                routes: [
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => CustomerProjectProgressScreen(
                      controller: widget.roleModules.customerProjectProgress,
                      projectId: state.pathParameters['projectId'],
                      onOpenProject: (_) {},
                      onOpenFeedback: (siteVisitId) => context.push(
                        '/customer/feedback/${state.pathParameters['projectId']}/$siteVisitId',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customer/engineer',
                builder: (context, state) => CustomerEngineerContactScreen(
                  controller: widget.roleModules.customerEngineerContact,
                  onOpenProject: (projectId) =>
                      context.push('/customer/engineer/$projectId'),
                  onCall: () => context.push('/shared/call'),
                  onChat: () => context.push('/shared/chat?mode=customer'),
                ),
                routes: [
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => CustomerEngineerContactScreen(
                      controller: widget.roleModules.customerEngineerContact,
                      projectId: state.pathParameters['projectId'],
                      onOpenProject: (_) {},
                      onCall: () => context.push(
                        '/shared/call?projectId=${state.pathParameters['projectId']}',
                      ),
                      onChat: () => context.push(
                        '/shared/chat?mode=customer&projectId=${state.pathParameters['projectId']}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customer/maintenance',
                builder: (context, state) => CustomerMaintenanceScreen(
                  controller: widget.roleModules.customerMaintenance,
                  onOpenProject: (projectId) =>
                      context.push('/customer/maintenance/$projectId'),
                ),
                routes: [
                  GoRoute(
                    path: ':projectId',
                    builder: (context, state) => CustomerMaintenanceScreen(
                      controller: widget.roleModules.customerMaintenance,
                      projectId: state.pathParameters['projectId'],
                      onOpenProject: (_) {},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  Future<void> _restoreRememberedSession() async {
    if (_checkingSession) {
      return;
    }
    setState(() {
      _checkingSession = true;
      _bootstrapError = null;
    });
    try {
      final token = await widget.loginController.currentAccessToken();
      if (token == null) {
        _completeBootstrap(authorized: false);
        return;
      }
      try {
        final session = await widget.adminDashboardController.loadSession();
        if (!_isSupportedAdmin(session)) {
          await _clearSessionSafely();
          _loginNotice = _unsupportedRoleMessage(
            session.role,
            session.adminScope,
          );
          _completeBootstrap(authorized: false);
          return;
        }
        _session = session;
        _workspaceSession = null;
        _completeBootstrap(authorized: true);
        return;
      } on AdminApiException catch (error) {
        if (error.statusCode == 401) {
          await _clearSessionSafely();
          _loginNotice = 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.';
          _completeBootstrap(authorized: false);
          return;
        }
        if (error.statusCode != 403) rethrow;
      }

      for (final role in const ['SALE', 'TECHNICIAN', 'CUSTOMER']) {
        try {
          _workspaceSession = await widget.roleController.loadSession(role);
          _session = null;
          _completeBootstrap(authorized: true);
          return;
        } on WorkspaceApiException catch (error) {
          if (error.statusCode == 401) {
            await _clearSessionSafely();
            _loginNotice = 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.';
            _completeBootstrap(authorized: false);
            return;
          }
          if (error.statusCode != 403 && error.statusCode != 404) rethrow;
        }
      }
      await _clearSessionSafely();
      _loginNotice =
          'Vai trò tài khoản chưa được hỗ trợ trong ứng dụng mobile.';
      _completeBootstrap(authorized: false);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _bootstrapError = error.toString();
        _bootstrapComplete = true;
      });
      _router.go('/bootstrap');
    } finally {
      if (mounted) {
        setState(() => _checkingSession = false);
      }
    }
  }

  Future<void> _acceptLogin(LoginResult result) async {
    final role = result.user.role.toUpperCase();
    final isAdmin = role == 'ADMIN';
    if (!isAdmin &&
        role != 'SALE' &&
        role != 'TECHNICIAN' &&
        role != 'ENGINEER' &&
        role != 'CUSTOMER') {
      await _clearSessionSafely();
      if (mounted) {
        setState(() {
          _loginNotice = _unsupportedRoleMessage(role, null);
          _authorized = false;
        });
      }
      _router.go('/login');
      return;
    }
    try {
      String destination;
      if (isAdmin) {
        final session = await widget.adminDashboardController.loadSession();
        if (!_isSupportedAdmin(session)) {
          await _clearSessionSafely();
          _loginNotice = _unsupportedRoleMessage(
            session.role,
            session.adminScope,
          );
          _authorized = false;
          _router.go('/login');
          return;
        }
        _session = session;
        _workspaceSession = null;
        destination = '/admin';
      } else {
        _workspaceSession = await widget.roleController.loadSession(role);
        _session = null;
        destination = _workspaceSession!.homePath;
      }
      if (mounted) {
        setState(() {
          _loginNotice = null;
          _authorized = true;
        });
      }
      _router.go(destination);
    } catch (error) {
      String notice;
      if (error is AdminApiException &&
          (error.statusCode == 401 || error.statusCode == 403)) {
        await _clearSessionSafely();
        notice = error.statusCode == 403
            ? 'Tài khoản này chưa được hỗ trợ trong ứng dụng Admin.'
            : 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      } else if (error is WorkspaceApiException &&
          (error.statusCode == 401 || error.statusCode == 403)) {
        await _clearSessionSafely();
        notice = error.statusCode == 403
            ? 'Vai trò tài khoản chưa được cấp quyền vào ứng dụng mobile.'
            : 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      } else {
        notice = 'Chưa thể xác minh quyền truy cập. ${error.toString()}';
      }
      if (mounted) {
        setState(() {
          _loginNotice = notice;
          _authorized = false;
        });
      }
      _router.go('/login');
    }
  }

  bool _isSupportedAdmin(AdminSessionModel session) =>
      session.role.toUpperCase() == 'ADMIN' &&
      session.adminScope.toUpperCase() == 'GLOBAL';

  String _unsupportedRoleMessage(String role, String? scope) {
    final roleLabel = role.isEmpty ? 'Tài khoản' : role;
    final scopeLabel = scope == null || scope.isEmpty ? '' : ' ($scope)';
    return '$roleLabel$scopeLabel chưa được hỗ trợ trong ứng dụng này. '
        'Phiên đăng nhập đã được xóa.';
  }

  Future<void> _clearSessionSafely() async {
    try {
      await widget.loginController.clearSession();
    } catch (_) {
      // Phiên trong bộ nhớ đã bị xóa; SQLite được thử lại ở lần khởi động sau.
    }
  }

  Future<void> _logout() async {
    await _clearSessionSafely();
    if (!mounted) {
      return;
    }
    setState(() {
      _session = null;
      _workspaceSession = null;
      _authorized = false;
      _loginNotice = null;
    });
    _router.go('/login');
  }

  void _completeBootstrap({required bool authorized}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _authorized = authorized;
      _bootstrapComplete = true;
      _bootstrapError = null;
    });
    _router.go(authorized ? _homePath : '/login');
  }

  void _showLogin() {
    setState(() {
      _authorized = false;
      _session = null;
      _workspaceSession = null;
      _bootstrapComplete = true;
      _bootstrapError = null;
    });
    _router.go('/login');
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    title: widget.setting.strings.appName,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: ColorScheme.fromSeed(
        seedColor: MetaLiftDesignTokens.gold,
        brightness: Brightness.light,
        primary: MetaLiftDesignTokens.obsidian,
        secondary: MetaLiftDesignTokens.gold,
        surface: MetaLiftDesignTokens.surface,
      ),
      scaffoldBackgroundColor: MetaLiftDesignTokens.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: MetaLiftDesignTokens.background,
        foregroundColor: MetaLiftDesignTokens.text,
        surfaceTintColor: Colors.transparent,
      ),
    ),
    routerConfig: _router,
  );
}

/// Trạng thái khi app xác thực lại phiên Admin đã lưu trên thiết bị.
class _SessionBootstrapScreen extends StatelessWidget {
  const _SessionBootstrapScreen({
    required this.error,
    required this.isChecking,
    required this.onRetry,
    required this.onUseAnotherAccount,
  });

  final String? error;
  final bool isChecking;
  final Future<void> Function() onRetry;
  final VoidCallback onUseAnotherAccount;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AdminDesignColors.background,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.elevator_outlined,
                size: 42,
                color: AdminDesignColors.gold,
              ),
              const SizedBox(height: 16),
              Text(
                error == null
                    ? 'Đang khôi phục phiên Admin…'
                    : 'Chưa kết nối được máy chủ',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AdminDesignColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error ?? 'Ứng dụng đang xác minh phiên đã lưu với máy chủ.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AdminDesignColors.secondaryText),
              ),
              if (isChecking) ...[
                const SizedBox(height: 18),
                const CircularProgressIndicator(strokeWidth: 2),
              ] else if (error != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử kết nối lại'),
                ),
                TextButton(
                  onPressed: onUseAnotherAccount,
                  child: const Text('Quay lại đăng nhập'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
