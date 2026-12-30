import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/services/push/android_push_notifications.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const _notificationChannel = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

class _MockWorkmanager extends Mock implements Workmanager {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_notificationChannel, null);
  });

  testWidgets('không poll khi quyền thông báo Android bị từ chối', (
    tester,
  ) async {
    _setNotificationHandler(permissionGranted: false);
    final workmanager = _mockWorkmanager();
    var loaderCalls = 0;
    final service = AndroidPushNotifications(
      workmanager: workmanager,
      notificationLoader: (_) async {
        loaderCalls++;
        return const [];
      },
    );

    await service.initialize();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await service.registerForRole('SALE', 'qa-sale-1');

    expect(loaderCalls, 0);
    verifyNever(
      () => workmanager.registerPeriodicTask(
        any(),
        any(),
        frequency: any(named: 'frequency'),
        constraints: any(named: 'constraints'),
        existingWorkPolicy: any(named: 'existingWorkPolicy'),
      ),
    );
    await service.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('chỉ hiện một lần cho cùng thông báo chưa đọc', (tester) async {
    final emitted = <Map<Object?, Object?>>[];
    _setNotificationHandler(
      permissionGranted: true,
      onShow: (arguments) => emitted.add(arguments),
    );
    final workmanager = _mockWorkmanager();
    var loaderCalls = 0;
    final service = AndroidPushNotifications(
      workmanager: workmanager,
      notificationLoader: (role) async {
        expect(role, 'SALE');
        loaderCalls++;
        return const [
          {
            'notificationId': 'qa-notification-1',
            'kind': 'LEAD_ASSIGNED',
            'message': 'Có lead mới cần tiếp nhận.',
            'isRead': false,
            'referenceType': 'LEAD',
            'referenceId': 'QA-LEAD-1',
          },
        ];
      },
    );

    await service.initialize();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await service.registerForRole('SALE', 'qa-sale-1');
    await tester.pump();
    expect(emitted, hasLength(1));
    expect(emitted.single['title'], 'Lead Assigned');
    expect(emitted.single['body'], 'Có lead mới cần tiếp nhận.');
    expect(
      emitted.single['payload'],
      '{"role":"SALE","referenceType":"LEAD","referenceId":"QA-LEAD-1"}',
    );

    service.didChangeAppLifecycleState(AppLifecycleState.paused);
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();

    expect(loaderCalls, 2);
    expect(emitted, hasLength(1));
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList(
        'metalift.notification.delivered.SALE.qa-sale-1',
      ),
      ['qa-notification-1'],
    );
    await service.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}

_MockWorkmanager _mockWorkmanager() {
  final workmanager = _MockWorkmanager();
  when(() => workmanager.initialize(notificationBackgroundDispatcher))
      .thenAnswer((_) async {});
  when(
    () => workmanager.registerPeriodicTask(
      any(),
      any(),
      frequency: any(named: 'frequency'),
      constraints: any(named: 'constraints'),
      existingWorkPolicy: any(named: 'existingWorkPolicy'),
    ),
  ).thenAnswer((_) async {});
  return workmanager;
}

void _setNotificationHandler({
  required bool permissionGranted,
  void Function(Map<Object?, Object?> arguments)? onShow,
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_notificationChannel, (call) async {
        switch (call.method) {
          case 'initialize':
          case 'requestNotificationsPermission':
            return permissionGranted;
          case 'getNotificationAppLaunchDetails':
            return null;
          case 'areNotificationsEnabled':
            return true;
          case 'show':
            onShow?.call(call.arguments as Map<Object?, Object?>);
            return null;
          default:
            return null;
        }
      });
}
