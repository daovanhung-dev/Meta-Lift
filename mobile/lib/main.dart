import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:metalift_mobile/app.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/core/startup_screen.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/init.dart';
import 'package:metalift_mobile/modules/auth/init.dart';
import 'package:metalift_mobile/modules/common/init.dart';
import 'package:metalift_mobile/modules/customer/init.dart';
import 'package:metalift_mobile/modules/engineer/init.dart';
import 'package:metalift_mobile/modules/sale/init.dart';
import 'package:metalift_mobile/modules/shared/init.dart';
import 'package:metalift_mobile/services/push/android_push_notifications.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  runApp(const AppBootstrapApp(initialize: _initializeMetaLiftApp));
}

Future<Widget> _initializeMetaLiftApp() async {
  await dotenv.load(fileName: '.env');

  const qaApiBaseUrl = String.fromEnvironment('METALIFT_QA_API_BASE_URL');
  const overrideApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  final environment = Setting.resolveEnvironmentForBuild(
    environment: dotenv.env,
    isReleaseBuild: kReleaseMode,
    qaApiBaseUrl: qaApiBaseUrl,
    overrideApiBaseUrl: overrideApiBaseUrl,
    isWeb: kIsWeb,
    webOrigin: kIsWeb ? Uri.base : null,
  );
  final setting = Setting(environment: environment);
  final database = await AppDatabase.open(setting: setting);
  final authServiceApi = ServiceApi(setting: setting);
  final auth = AuthModule(
    authServiceApi: authServiceApi,
    database: database,
    setting: setting,
  );
  final serviceApi = ServiceApi(setting: setting, authSession: auth.login);
  final shared = SharedModule(serviceApi: serviceApi, setting: setting);
  final admin = AdminModule(
    serviceApi: serviceApi,
    setting: setting,
    roleApi: shared.roleApi,
  );
  final pushNotifications = AndroidPushNotifications(
    notificationLoader: (role) async {
      if (role.toUpperCase() == 'ADMIN') {
        return (await admin.notifications.loadNotifications())
            .map(
              (notification) => <String, Object?>{
                'notificationId': notification.notificationId,
                'kind': notification.kind,
                'message': notification.message,
                'createdAt': notification.createdAt,
                'readAt': notification.isRead
                    ? (notification.createdAt ?? 'read')
                    : null,
                'referenceType': notification.relatedEntityType,
                'referenceId': notification.relatedEntityId,
              },
            )
            .toList(growable: false);
      }
      final result = await shared.notifications.loadNotifications(role);
      if (result.error != null) {
        throw StateError('Không tải được hộp thư.');
      }
      return result.notifications;
    },
  );
  await pushNotifications.initialize();
  final common = CommonModule(api: shared.roleApi);
  final customer = CustomerModule(api: shared.roleApi);
  final engineer = EngineerModule(api: shared.roleApi);
  final sale = SaleModule(api: shared.roleApi);

  const appearancePreferences = MlAppearancePreferences();
  final initialAppearance = await appearancePreferences.load();
  final glassCapabilities = await MlGlassCapabilities.initialize();

  return MetaLiftApp(
    setting: setting,
    database: database,
    authServiceApi: authServiceApi,
    serviceApi: serviceApi,
    admin: admin,
    auth: auth,
    common: common,
    customer: customer,
    engineer: engineer,
    sale: sale,
    shared: shared,
    pushNotifications: pushNotifications,
    appearancePreferences: appearancePreferences,
    initialAppearance: initialAppearance,
    glassCapabilities: glassCapabilities,
  );
}
