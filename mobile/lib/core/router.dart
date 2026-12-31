import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/back_navigation.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/screen.dart';
import 'package:metalift_mobile/modules/admin/assignment/screen.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/screen.dart';
import 'package:metalift_mobile/modules/admin/dashboard/screen.dart';
import 'package:metalift_mobile/modules/admin/employees/detail_screen.dart';
import 'package:metalift_mobile/modules/admin/employees/screen.dart';
import 'package:metalift_mobile/modules/admin/init.dart';
import 'package:metalift_mobile/modules/admin/installation_templates/screen.dart';
import 'package:metalift_mobile/modules/admin/lead_management/screen.dart';
import 'package:metalift_mobile/modules/admin/notifications/screen.dart';
import 'package:metalift_mobile/modules/admin/projects/detail_screen.dart';
import 'package:metalift_mobile/modules/admin/projects/screen.dart';
import 'package:metalift_mobile/modules/admin/reviews/location_reviews_screen.dart';
import 'package:metalift_mobile/modules/admin/reviews/schedule_changes_screen.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/controller.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/screen.dart';
import 'package:metalift_mobile/modules/auth/init.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/modules/auth/login/screen.dart';
import 'package:metalift_mobile/modules/auth/register/screen.dart';
import 'package:metalift_mobile/modules/common/init.dart';
import 'package:metalift_mobile/modules/customer/init.dart';
import 'package:metalift_mobile/modules/engineer/init.dart';
import 'package:metalift_mobile/modules/sale/init.dart';
import 'package:metalift_mobile/modules/sale/project_handover/owner.dart';
import 'package:metalift_mobile/modules/shared/feature_catalog_screen.dart';
import 'package:metalift_mobile/modules/shared/init.dart';
import 'package:metalift_mobile/modules/shared/role_feature_screens.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_screen.dart';

/// Snapshot of mutable auth and bootstrap state used by route builders.
class MetaLiftRouterState {
  const MetaLiftRouterState({
    required this.bootstrapComplete,
    required this.authorized,
    required this.homePath,
    required this.adminSession,
    required this.workspaceSession,
    required this.loginNotice,
    required this.bootstrapError,
    required this.checkingSession,
  });

  final bool bootstrapComplete;
  final bool authorized;
  final String homePath;
  final AdminSessionModel? adminSession;
  final WorkspaceSession? workspaceSession;
  final String? loginNotice;
  final String? bootstrapError;
  final bool checkingSession;
}

/// Typed dependencies for the application router factory.
class MetaLiftRouterDependencies {
  const MetaLiftRouterDependencies({
    required this.setting,
    required this.admin,
    required this.auth,
    required this.common,
    required this.customer,
    required this.engineer,
    required this.sale,
    required this.shared,
    required this.readState,
    required this.onRetryBootstrap,
    required this.onUseAnotherAccount,
    required this.onAuthenticated,
    required this.onLogout,
  });

  final Setting setting;
  final AdminModule admin;
  final AuthModule auth;
  final CommonModule common;
  final CustomerModule customer;
  final EngineerModule engineer;
  final SaleModule sale;
  final SharedModule shared;
  final MetaLiftRouterState Function() readState;
  final Future<void> Function() onRetryBootstrap;
  final VoidCallback onUseAnotherAccount;
  final Future<void> Function(LoginResult result) onAuthenticated;
  final VoidCallback onLogout;
}

GoRouter createMetaLiftRouter(
  MetaLiftRouterDependencies dependencies,
) => GoRouter(
  initialLocation: '/bootstrap',
  redirect: (context, state) {
    final path = state.uri.path;
    if (!dependencies.readState().bootstrapComplete) {
      return path == '/bootstrap' ? null : '/bootstrap';
    }
    if (!dependencies.readState().authorized) {
      return path == '/login' ||
              path == '/register' ||
              path == '/bootstrap' ||
              path == '/guest-chat'
          ? null
          : '/login';
    }
    if (path == '/login' || path == '/register' || path == '/bootstrap') {
      return dependencies.readState().homePath;
    }
    if (path.startsWith('/admin') &&
        dependencies.readState().homePath != '/admin') {
      return dependencies.readState().homePath;
    }
    if (path.startsWith('/sale') &&
        dependencies.readState().homePath != '/sale') {
      return dependencies.readState().homePath;
    }
    if (path.startsWith('/engineer') &&
        dependencies.readState().homePath != '/engineer') {
      return dependencies.readState().homePath;
    }
    if (path.startsWith('/customer') &&
        dependencies.readState().homePath != '/customer') {
      return dependencies.readState().homePath;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/bootstrap',
      builder: (context, state) => guardRootRouteBack(
        context,
        SessionBootstrapScreen(
          error: dependencies.readState().bootstrapError,
          isChecking: dependencies.readState().checkingSession,
          onRetry: dependencies.onRetryBootstrap,
          onUseAnotherAccount: dependencies.onUseAnotherAccount,
        ),
      ),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => guardRootRouteBack(
        context,
        LoginScreen(
          setting: dependencies.setting,
          controller: dependencies.auth.login,
          notice: dependencies.readState().loginNotice,
          onAuthenticated: dependencies.onAuthenticated,
        ),
      ),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => guardRootRouteBack(
        context,
        CustomerRegisterScreen(controller: dependencies.auth.registration),
      ),
    ),
    GoRoute(
      path: '/shared/call',
      builder: (context, state) => guardRootRouteBack(
        context,
        SharedVoiceCallScreen(
          controller: dependencies.shared.voiceCall,
          phoneNumber: state.uri.queryParameters['phone'],
          contactName: state.uri.queryParameters['name'],
          leadId: state.uri.queryParameters['leadId'],
          projectId: state.uri.queryParameters['projectId'],
        ),
      ),
    ),
    GoRoute(
      path: '/guest-chat',
      builder: (context, state) => guardRootRouteBack(
        context,
        SharedChatScreen(controller: dependencies.shared.chat, guest: true),
      ),
    ),
    GoRoute(
      path: '/shared/chat',
      builder: (context, state) => guardRootRouteBack(
        context,
        SharedChatScreen(
          controller: dependencies.shared.chat,
          leadId: state.uri.queryParameters['leadId'],
          projectId: state.uri.queryParameters['projectId'],
          customerMode: state.uri.queryParameters['mode'] == 'customer',
          customerName: state.uri.queryParameters['name'],
        ),
      ),
    ),
    GoRoute(
      path: '/shared/notifications',
      builder: (context, state) {
        final routerState = dependencies.readState();
        final homePath = routerState.homePath;
        void handleBack() {
          if (Navigator.of(context).canPop()) {
            context.pop();
          } else if (routerState.authorized && homePath.isNotEmpty) {
            context.go(homePath);
          } else {
            context.go('/login');
          }
        }

        return BackNavigationScope(
          canPop: Navigator.of(context).canPop(),
          onBlockedBack: (backContext) {
            if (routerState.authorized && homePath.isNotEmpty) {
              backContext.go(homePath);
            } else {
              confirmApplicationExit(backContext);
            }
          },
          child: RoleNotificationsScreen(
            controller: dependencies.shared.notifications,
            role:
                state.uri.queryParameters['role'] ??
                routerState.workspaceSession?.role ??
                'SALE',
            onBack: handleBack,
          ),
        );
      },
    ),
    GoRoute(
      path: '/shared/analysis/:leadId',
      builder: (context, state) => guardRootRouteBack(
        context,
        SharedAiConversationAnalysisScreen(
          controller: dependencies.shared.conversationAnalysis,
          leadId: state.pathParameters['leadId']!,
        ),
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MlWorkspaceShell(
        navigationShell: navigationShell,
        currentLocation: state.uri.path,
        branchRootPaths: const [
          '/admin',
          '/admin/projects',
          '/admin/employees',
          '/admin/ai',
          '/admin/features',
        ],
        roleLabel: 'Admin',
        displayName: dependencies.readState().adminSession?.displayName,
        onNotifications: () => context.push('/admin/notifications'),
        onProfile: () => context.go('/admin/profile'),
        onLogout: dependencies.onLogout,
        destinations: const [
          MlNavDestination(
            label: 'Tổng quan',
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard_rounded,
          ),
          MlNavDestination(
            label: 'Dự án',
            icon: Icons.apartment_outlined,
            selectedIcon: Icons.apartment_rounded,
          ),
          MlNavDestination(
            label: 'Nhân sự',
            icon: Icons.groups_outlined,
            selectedIcon: Icons.groups_rounded,
          ),
          MlNavDestination(
            label: 'Trợ lý AI',
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome_rounded,
          ),
          MlNavDestination(
            label: 'Tính năng',
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
        ],
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/admin',
              builder: (context, state) => AdminOverviewScreen(
                controller: dependencies.admin.dashboard,
                session: dependencies.readState().adminSession!,
                onLogout: dependencies.onLogout,
              ),
              routes: [
                GoRoute(
                  path: 'notifications',
                  builder: (context, state) => AdminNotificationsScreen(
                    controller: dependencies.admin.notifications,
                    session: dependencies.readState().adminSession!,
                  ),
                ),
                GoRoute(
                  path: 'contract-requests',
                  builder: (context, state) => AdminContractRequestsScreen(
                    controller: dependencies.admin.contractRequests,
                  ),
                ),
                GoRoute(
                  path: 'commercial',
                  builder: (context, state) => CommercialWorkspaceScreen(
                    controller: dependencies.shared.commercial,
                    role: 'ADMIN',
                  ),
                ),
                GoRoute(
                  path: 'leads',
                  builder: (context, state) => AdminLeadManagementScreen(
                    controller: dependencies.admin.leadManagement,
                  ),
                ),
                GoRoute(
                  path: 'location-reviews',
                  builder: (context, state) => AdminLocationReviewsScreen(
                    controller: dependencies.admin.reviews,
                  ),
                ),
                GoRoute(
                  path: 'schedule-changes',
                  builder: (context, state) =>
                      AdminScheduleChangeRequestsScreen(
                        controller: dependencies.admin.reviews,
                      ),
                ),
                GoRoute(
                  path: 'installation-templates',
                  builder: (context, state) => AdminInstallationTemplatesScreen(
                    controller: dependencies.admin.installationTemplates,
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
                    controller: dependencies.common.profile,
                    endpointKey: 'admin.session',
                    onLogout: dependencies.onLogout,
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
                controller: dependencies.admin.projects,
                session: dependencies.readState().adminSession!,
                onLogout: dependencies.onLogout,
              ),
              routes: [
                GoRoute(
                  path: 'assignment/:requestId',
                  builder: (context, state) => AdminAssignmentScreen(
                    controller: dependencies.admin.assignment,
                    requestId: state.pathParameters['requestId']!,
                  ),
                ),
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) => AdminProjectDetailScreen(
                    controller: dependencies.admin.projects,
                    projectId: state.pathParameters['projectId']!,
                    onOpenWorkflow: (siteId) => context.push(
                      '/admin/projects/${state.pathParameters['projectId']}/workflow/$siteId',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'workflow/:siteId',
                      builder: (context, state) => SiteWorkflowScreen(
                        controller: dependencies.admin.siteWorkflow,
                        siteId: state.pathParameters['siteId']!,
                        viewerRole: 'ADMIN',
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
              path: '/admin/employees',
              builder: (context, state) => AdminEmployeesScreen(
                controller: dependencies.admin.employees,
                session: dependencies.readState().adminSession!,
                onLogout: dependencies.onLogout,
              ),
              routes: [
                GoRoute(
                  path: ':employeeId',
                  builder: (context, state) => AdminEmployeeDetailScreen(
                    controller: dependencies.admin.employees,
                    siteWorkflow: dependencies.admin.siteWorkflow,
                    employeeId: state.pathParameters['employeeId']!,
                    canManageResponsibilities:
                        dependencies.readState().adminSession?.adminScope ==
                        'GLOBAL',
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
                controller: dependencies.admin.ai,
                session: dependencies.readState().adminSession!,
                onLogout: dependencies.onLogout,
                focusRequestId: state.uri.queryParameters['requestId'],
                focusSessionId: state.uri.queryParameters['sessionId'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/admin/features',
              builder: (context, state) =>
                  const RoleFeatureCatalogScreen(role: 'Admin'),
            ),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MlWorkspaceShell(
        navigationShell: navigationShell,
        currentLocation: state.uri.path,
        branchRootPaths: const [
          '/sale',
          '/sale/customers',
          '/sale/contracts',
          '/sale/performance',
          '/sale/features',
        ],
        roleLabel: 'Sale',
        displayName: dependencies.readState().workspaceSession?.displayName,
        onProfile: () => context.go('/sale/profile'),
        onLogout: dependencies.onLogout,
        onNotifications: () => context.push(
          '/shared/notifications?role=${dependencies.readState().workspaceSession?.role ?? 'SALE'}',
        ),
        destinations: const [
          MlNavDestination(
            label: 'Tổng quan',
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard_rounded,
          ),
          MlNavDestination(
            label: 'Khách hàng',
            icon: Icons.person_search_outlined,
            selectedIcon: Icons.person_search_rounded,
          ),
          MlNavDestination(
            label: 'Hợp đồng',
            icon: Icons.description_outlined,
            selectedIcon: Icons.description_rounded,
          ),
          MlNavDestination(
            label: 'Hiệu suất',
            icon: Icons.insights_outlined,
            selectedIcon: Icons.insights_rounded,
          ),
          MlNavDestination(
            label: 'Tính năng',
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
        ],
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/sale',
              builder: (context, state) => SaleDashboardScreen(
                controller: dependencies.sale.dashboard,
                onOpenHandover: () => context.push('/sale/handover'),
              ),
              routes: [
                GoRoute(
                  path: 'handover',
                  builder: (context, state) => SaleProjectHandoverScreen(
                    controller: dependencies.sale.projectHandover,
                    siteWorkflow: dependencies.sale.siteWorkflow,
                    onOpenRequest: (requestId) =>
                        context.push('/sale/handover/request/$requestId'),
                    onLinkCustomer: () => context.push('/sale/handover/link'),
                    onOpenWorkflow: (site) => context.push(
                      '/sale/handover/workflow/${WorkspaceData.idFrom(site, 'siteId')}',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'workflow/:siteId',
                      builder: (context, state) => SiteWorkflowScreen(
                        controller: dependencies.sale.siteWorkflow,
                        siteId: state.pathParameters['siteId']!,
                        viewerRole: 'SALE',
                      ),
                    ),
                    GoRoute(
                      path: 'link',
                      builder: (context, state) => SaleOwnerScreen(
                        controller: dependencies.sale.projectHandover,
                      ),
                    ),
                    GoRoute(
                      path: 'request/:requestId',
                      builder: (context, state) => SaleProjectRequestDetailScreen(
                        controller: dependencies.sale.projectHandover,
                        siteWorkflow: dependencies.sale.siteWorkflow,
                        requestId: state.pathParameters['requestId']!,
                        onOpenWorkflow: (site) => context.push(
                          '/sale/handover/request/${state.pathParameters['requestId']}/workflow/${WorkspaceData.idFrom(site, 'siteId')}',
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: 'workflow/:siteId',
                          builder: (context, state) => SiteWorkflowScreen(
                            controller: dependencies.sale.siteWorkflow,
                            siteId: state.pathParameters['siteId']!,
                            viewerRole: 'SALE',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                GoRoute(
                  path: 'profile',
                  builder: (context, state) => CommonProfileScreen(
                    controller: dependencies.common.profile,
                    endpointKey: 'sale.session',
                    onLogout: dependencies.onLogout,
                  ),
                ),
                GoRoute(
                  path: 'conversation/:conversationId',
                  builder: (context, state) => SaleConversationDetailScreen(
                    controller: dependencies.sale.crmDetail,
                    conversationId: state.pathParameters['conversationId']!,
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
                controller: dependencies.sale.customers,
                onCreateLead: () => context.push('/sale/customers/new'),
                onOpenLead: (leadId) => context.push('/sale/customers/$leadId'),
              ),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => SaleCreateLeadScreen(
                    controller: dependencies.sale.leadIntake,
                    onCreated: () => context.pop(true),
                  ),
                ),
                GoRoute(
                  path: ':leadId',
                  builder: (context, state) => SaleCrmDetailScreen(
                    controller: dependencies.sale.crmDetail,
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
                        controller: dependencies.sale.crmDetail,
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
                                controller: dependencies.sale.crmDetail,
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
                            controller: dependencies.sale.crmDetail,
                            leadId: state.pathParameters['leadId']!,
                          ),
                    ),
                    GoRoute(
                      path: 'contract-request',
                      builder: (context, state) =>
                          SaleContractRequestCreateScreen(
                            controller: dependencies.sale.crmDetail,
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
                controller: dependencies.sale.contracts,
                onOpenRecord: (recordId) =>
                    context.push('/sale/contracts/signing/$recordId'),
                onOpenRequest: (requestId) =>
                    context.push('/sale/contracts/request/$requestId'),
                onOpenSigningRecords: () =>
                    context.push('/sale/contracts/records'),
              ),
              routes: [
                GoRoute(
                  path: 'commercial',
                  builder: (context, state) => CommercialWorkspaceScreen(
                    controller: dependencies.shared.commercial,
                    role: 'SALE',
                    contractId: state.uri.queryParameters['contractId'],
                    onOpenContracts: () => context.go('/sale/contracts'),
                  ),
                ),
                GoRoute(
                  path: 'records',
                  builder: (context, state) => SaleSigningRecordsScreen(
                    controller: dependencies.sale.contracts,
                    onOpenRecord: (recordId) =>
                        context.push('/sale/contracts/signing/$recordId'),
                  ),
                ),
                GoRoute(
                  path: 'request/:requestId',
                  builder: (context, state) => SaleContractRequestDetailScreen(
                    controller: dependencies.sale.contracts,
                    requestId: state.pathParameters['requestId']!,
                    onScheduleSigning: () => context.push(
                      '/sale/contracts/request/${state.pathParameters['requestId']}/schedule',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'schedule',
                      builder: (context, state) => SaleSigningScheduleScreen(
                        controller: dependencies.sale.contracts,
                        requestId: state.pathParameters['requestId']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'workflow/:siteId',
                  builder: (context, state) => SiteWorkflowScreen(
                    controller: dependencies.sale.siteWorkflow,
                    siteId: state.pathParameters['siteId']!,
                    viewerRole: 'SALE',
                  ),
                ),
                GoRoute(
                  path: 'signing/:recordId',
                  builder: (context, state) => SaleContractConfirmationScreen(
                    controller: dependencies.sale.contractConfirmation,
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
                controller: dependencies.sale.performance,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/sale/features',
              builder: (context, state) =>
                  const RoleFeatureCatalogScreen(role: 'Sale'),
            ),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MlWorkspaceShell(
        navigationShell: navigationShell,
        currentLocation: state.uri.path,
        branchRootPaths: const [
          '/engineer',
          '/engineer/projects',
          '/engineer/installation',
          '/engineer/maintenance',
          '/engineer/features',
        ],
        roleLabel: 'Kỹ thuật',
        displayName: dependencies.readState().workspaceSession?.displayName,
        onProfile: () => context.go('/engineer/profile'),
        onLogout: dependencies.onLogout,
        onNotifications: () => context.push(
          '/shared/notifications?role=${dependencies.readState().workspaceSession?.role ?? 'TECHNICIAN'}',
        ),
        destinations: const [
          MlNavDestination(
            label: 'Lịch trình',
            icon: Icons.calendar_today_outlined,
            selectedIcon: Icons.calendar_today_rounded,
          ),
          MlNavDestination(
            label: 'Công trình',
            icon: Icons.apartment_outlined,
            selectedIcon: Icons.apartment_rounded,
          ),
          MlNavDestination(
            label: 'Lắp đặt',
            icon: Icons.precision_manufacturing_outlined,
            selectedIcon: Icons.precision_manufacturing,
          ),
          MlNavDestination(
            label: 'Bảo trì',
            icon: Icons.build_outlined,
            selectedIcon: Icons.build_rounded,
          ),
          MlNavDestination(
            label: 'Tính năng',
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
        ],
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/engineer',
              builder: (context, state) => EngineerDashboardScreen(
                controller: dependencies.engineer.dashboard,
                onOpenVisit: (scheduleId) =>
                    context.push('/engineer/schedule-detail/$scheduleId'),
                onCheckIn: (scheduleId) =>
                    context.push('/engineer/survey/$scheduleId'),
              ),
              routes: [
                GoRoute(
                  path: 'schedule/:projectId',
                  builder: (context, state) => EngineerSurveyScheduleScreen(
                    controller: dependencies.engineer.surveySchedule,
                    projectId: state.pathParameters['projectId']!,
                    onOpenSchedule: (scheduleId) =>
                        context.push('/engineer/schedule-detail/$scheduleId'),
                  ),
                ),
                GoRoute(
                  path: 'schedule-detail/:scheduleId',
                  builder: (context, state) => EngineerVisitScheduleDetailScreen(
                    controller: dependencies.engineer.surveySchedule,
                    scheduleId: state.pathParameters['scheduleId']!,
                    onCheckIn: () => context.push(
                      '/engineer/survey/${state.pathParameters['scheduleId']}',
                    ),
                  ),
                ),
                GoRoute(
                  path: 'survey/:scheduleId',
                  builder: (context, state) => EngineerSurveyCheckinScreen(
                    controller: dependencies.engineer.surveyCheckin,
                    scheduleId: state.pathParameters['scheduleId']!,
                    onOpenReport: (siteVisitId) =>
                        context.push('/engineer/oh/$siteVisitId'),
                  ),
                ),
                GoRoute(
                  path: 'oh/:siteVisitId',
                  builder: (context, state) => EngineerOhCompletionReportScreen(
                    controller: dependencies.engineer.constructionReport,
                    siteVisitId: state.pathParameters['siteVisitId']!,
                  ),
                ),
                GoRoute(
                  path: 'profile',
                  builder: (context, state) => CommonProfileScreen(
                    controller: dependencies.common.profile,
                    endpointKey: 'engineer.session',
                    onLogout: dependencies.onLogout,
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
                controller: dependencies.engineer.projects,
                siteWorkflow: dependencies.engineer.siteWorkflow,
                onOpenProject: (projectId) =>
                    context.push('/engineer/projects/$projectId'),
                onOpenWorkflow: (site) => context.push(
                  '/engineer/projects/workflow/${WorkspaceData.idFrom(site, 'siteId')}',
                ),
              ),
              routes: [
                GoRoute(
                  path: 'workflow/:siteId',
                  builder: (context, state) => SiteWorkflowScreen(
                    controller: dependencies.engineer.siteWorkflow,
                    siteId: state.pathParameters['siteId']!,
                    viewerRole: 'TECHNICIAN',
                  ),
                ),
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) => EngineerProjectDetailScreen(
                    controller: dependencies.engineer.projects,
                    projectId: state.pathParameters['projectId']!,
                    onSchedule: () => context.push(
                      '/engineer/schedule/${state.pathParameters['projectId']}',
                    ),
                    onInstallation: () => context.push(
                      '/engineer/installation/${state.pathParameters['projectId']}',
                    ),
                    siteWorkflow: dependencies.engineer.siteWorkflow,
                    onOpenWorkflow: (site) => context.push(
                      '/engineer/projects/${state.pathParameters['projectId']}/workflow/${WorkspaceData.idFrom(site, 'siteId')}',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'workflow/:siteId',
                      builder: (context, state) => SiteWorkflowScreen(
                        controller: dependencies.engineer.siteWorkflow,
                        siteId: state.pathParameters['siteId']!,
                        viewerRole: 'TECHNICIAN',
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
              path: '/engineer/installation',
              builder: (context, state) => EngineerInstallationPickerScreen(
                controller: dependencies.engineer.projects,
                onOpenProject: (projectId) =>
                    context.push('/engineer/installation/$projectId'),
              ),
              routes: [
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) => EngineerInstallationScreen(
                    controller: dependencies.engineer.installation,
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
                controller: dependencies.engineer.maintenanceList,
                onOpenTask: (scheduleId) =>
                    context.push('/engineer/maintenance/$scheduleId'),
              ),
              routes: [
                GoRoute(
                  path: ':scheduleId',
                  builder: (context, state) =>
                      EngineerMaintenanceExecutionScreen(
                        controller: dependencies.engineer.maintenanceExecution,
                        scheduleId: state.pathParameters['scheduleId']!,
                      ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/engineer/features',
              builder: (context, state) =>
                  const RoleFeatureCatalogScreen(role: 'Kỹ thuật'),
            ),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MlWorkspaceShell(
        navigationShell: navigationShell,
        currentLocation: state.uri.path,
        branchRootPaths: const [
          '/customer',
          '/customer/progress',
          '/customer/engineer',
          '/customer/maintenance',
          '/customer/features',
        ],
        roleLabel: 'Khách hàng',
        displayName: dependencies.readState().workspaceSession?.displayName,
        onProfile: () => context.go('/customer/profile'),
        onLogout: dependencies.onLogout,
        onChat: () => context.push('/shared/chat?mode=customer'),
        onNotifications: () => context.push(
          '/shared/notifications?role=${dependencies.readState().workspaceSession?.role ?? 'CUSTOMER'}',
        ),
        destinations: const [
          MlNavDestination(
            label: 'Dự án',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          MlNavDestination(
            label: 'Tiến độ',
            icon: Icons.timeline_outlined,
            selectedIcon: Icons.timeline_rounded,
          ),
          MlNavDestination(
            label: 'Kỹ thuật',
            icon: Icons.engineering_outlined,
            selectedIcon: Icons.engineering_rounded,
          ),
          MlNavDestination(
            label: 'Bảo trì',
            icon: Icons.build_outlined,
            selectedIcon: Icons.build_rounded,
          ),
          MlNavDestination(
            label: 'Tính năng',
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
        ],
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/customer',
              builder: (context, state) => CustomerDashboardScreen(
                controller: dependencies.customer.dashboard,
                onOpenProject: (projectId) =>
                    context.push('/customer/progress/$projectId'),
                onOpenTechnician: (projectId) =>
                    context.push('/customer/engineer/$projectId'),
              ),
              routes: [
                GoRoute(
                  path: 'feedback/:projectId/:siteVisitId',
                  builder: (context, state) => CustomerServiceFeedbackScreen(
                    controller: dependencies.customer.serviceFeedback,
                    projectId: state.pathParameters['projectId']!,
                    siteVisitId: state.pathParameters['siteVisitId']!,
                  ),
                ),
                GoRoute(
                  path: 'profile',
                  builder: (context, state) => CommonProfileScreen(
                    controller: dependencies.common.profile,
                    endpointKey: 'guest.session',
                    onLogout: dependencies.onLogout,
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
                controller: dependencies.customer.projectProgress,
                onOpenProject: (projectId) =>
                    context.push('/customer/progress/$projectId'),
                onOpenFeedback: (siteVisitId) {
                  final projectId = state.pathParameters['projectId'];
                  if (projectId == null || projectId.isEmpty) return;
                  context.push('/customer/feedback/$projectId/$siteVisitId');
                },
                siteWorkflow: dependencies.customer.siteWorkflow,
                onOpenWorkflow: (site) {
                  final projectId = WorkspaceData.idFrom(site, 'projectId');
                  final siteId = WorkspaceData.idFrom(site, 'siteId');
                  if (projectId.isEmpty || siteId.isEmpty) return;
                  context.push(
                    '/customer/progress/$projectId/workflow/$siteId',
                  );
                },
              ),
              routes: [
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) => CustomerProjectProgressScreen(
                    controller: dependencies.customer.projectProgress,
                    projectId: state.pathParameters['projectId'],
                    onOpenProject: (_) {},
                    onOpenFeedback: (siteVisitId) => context.push(
                      '/customer/feedback/${state.pathParameters['projectId']}/$siteVisitId',
                    ),
                    siteWorkflow: dependencies.customer.siteWorkflow,
                    onOpenWorkflow: (site) => context.push(
                      '/customer/progress/${state.pathParameters['projectId']}/workflow/${WorkspaceData.idFrom(site, 'siteId')}',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'workflow/:siteId',
                      builder: (context, state) => SiteWorkflowScreen(
                        controller: dependencies.customer.siteWorkflow,
                        siteId: state.pathParameters['siteId']!,
                        viewerRole: 'CUSTOMER',
                        readOnly: true,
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
              path: '/customer/engineer',
              builder: (context, state) => CustomerEngineerContactScreen(
                controller: dependencies.customer.engineerContact,
                onOpenProject: (projectId) =>
                    context.push('/customer/engineer/$projectId'),
                onCall: () => context.push('/shared/call'),
                onChat: () => context.push('/shared/chat?mode=customer'),
              ),
              routes: [
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) => CustomerEngineerContactScreen(
                    controller: dependencies.customer.engineerContact,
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
                controller: dependencies.customer.maintenance,
                onOpenProject: (projectId) =>
                    context.push('/customer/maintenance/$projectId'),
              ),
              routes: [
                GoRoute(
                  path: ':projectId',
                  builder: (context, state) {
                    final projectId = state.pathParameters['projectId']!;
                    return CustomerMaintenanceScreen(
                      controller: dependencies.customer.maintenance,
                      projectId: projectId,
                      onOpenProject: (_) {},
                      onOpenSchedule: (scheduleId) => context.push(
                        '/customer/maintenance/$projectId/$scheduleId',
                      ),
                    );
                  },
                  routes: [
                    GoRoute(
                      path: ':scheduleId',
                      builder: (context, state) =>
                          CustomerMaintenanceDetailScreen(
                            controller: dependencies.customer.maintenance,
                            projectId: state.pathParameters['projectId']!,
                            serviceScheduleId:
                                state.pathParameters['scheduleId']!,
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
              path: '/customer/features',
              builder: (context, state) =>
                  const RoleFeatureCatalogScreen(role: 'Khách hàng'),
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Trạng thái khi app xác thực lại phiên đăng nhập đã lưu trên thiết bị.
class SessionBootstrapScreen extends StatelessWidget {
  const SessionBootstrapScreen({
    required this.error,
    required this.isChecking,
    required this.onRetry,
    required this.onUseAnotherAccount,
    super.key,
  });

  final String? error;
  final bool isChecking;
  final Future<void> Function() onRetry;
  final VoidCallback onUseAnotherAccount;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Scaffold(
      backgroundColor: colors.ground,
      body: MlAmbientGround(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Padding(
                padding: const EdgeInsets.all(MlSpacing.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MlBrandMark(size: 56),
                    const SizedBox(height: MlSpacing.lg),
                    Text(
                      error == null
                          ? 'Đang khôi phục phiên làm việc…'
                          : 'Chưa kết nối được máy chủ',
                      textAlign: TextAlign.center,
                      style: theme.typography.title3Emphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      error ??
                          'Ứng dụng đang xác minh phiên đã lưu với máy chủ.',
                      textAlign: TextAlign.center,
                      style: theme.typography.footnote.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                    if (isChecking) ...[
                      const SizedBox(height: MlSpacing.xl),
                      SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: colors.accent,
                        ),
                      ),
                    ] else if (error != null) ...[
                      const SizedBox(height: MlSpacing.xl),
                      MlButton(
                        label: 'Thử kết nối lại',
                        icon: Icons.refresh_rounded,
                        expand: true,
                        onPressed: onRetry,
                      ),
                      const SizedBox(height: MlSpacing.sm),
                      MlButton(
                        label: 'Quay lại đăng nhập',
                        variant: MlButtonVariant.ghost,
                        onPressed: onUseAnotherAccount,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
