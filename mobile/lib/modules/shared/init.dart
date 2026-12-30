import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/shared/chat/controller.dart';
import 'package:metalift_mobile/modules/shared/commercial/controller.dart';
import 'package:metalift_mobile/modules/shared/conversation_analysis/controller.dart';
import 'package:metalift_mobile/modules/shared/notifications/controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/voice_call/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// API và controllers dùng chung giữa các module nghiệp vụ.
class SharedModule {
  factory SharedModule({
    required ServiceApi serviceApi,
    required Setting setting,
  }) {
    final roleApi = RoleWorkflowApi(serviceApi: serviceApi, setting: setting);
    return SharedModule._(roleApi);
  }

  SharedModule._(this.roleApi)
    : roleWorkspace = RoleWorkspaceController(api: roleApi),
      commercial = CommercialController(api: roleApi),
      chat = SharedChatController(api: roleApi),
      conversationAnalysis = SharedConversationAnalysisController(api: roleApi),
      notifications = SharedNotificationsController(api: roleApi),
      voiceCall = SharedVoiceCallController(api: roleApi);

  final RoleWorkflowApi roleApi;
  final RoleWorkspaceController roleWorkspace;
  final CommercialController commercial;
  final SharedChatController chat;
  final SharedConversationAnalysisController conversationAnalysis;
  final SharedNotificationsController notifications;
  final SharedVoiceCallController voiceCall;
}
