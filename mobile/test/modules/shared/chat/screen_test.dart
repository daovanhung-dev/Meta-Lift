import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/chat/controller.dart';
import 'package:metalift_mobile/modules/shared/chat/screen.dart';

void main() {
  testWidgets('guest invite stays locked until the server verifies it', (
    tester,
  ) async {
    final controller = _FakeSharedChatController();

    await tester.pumpWidget(
      MaterialApp(home: SharedChatScreen(controller: controller, guest: true)),
    );
    await tester.pumpAndSettle();

    const inviteCode = 'QA-INVALID-20261230';
    await tester.enterText(find.byType(TextField), inviteCode);
    await tester.tap(find.text('Mở trò chuyện'));
    await tester.pumpAndSettle();

    expect(find.text('Không thể kết nối. Vui lòng thử lại.'), findsOneWidget);
    expect(find.text('Mã mời từ Sale'), findsOneWidget);
    expect(find.text('Nhập tin nhắn'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      inviteCode,
    );
    expect(controller.calls, ['chat.guest']);

    controller.guestInviteAccepted = true;
    await tester.tap(find.text('Mở trò chuyện'));
    await tester.pumpAndSettle();

    expect(find.text('QA Guest'), findsOneWidget);
    expect(find.text('Nhập tin nhắn'), findsOneWidget);
    expect(controller.calls, ['chat.guest', 'chat.guest']);
    expect(controller.calls, isNot(contains('chat.guest.send')));
  });

  testWidgets('empty invite does not request a conversation', (tester) async {
    final controller = _FakeSharedChatController();

    await tester.pumpWidget(
      MaterialApp(home: SharedChatScreen(controller: controller, guest: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở trò chuyện'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập mã mời.'), findsOneWidget);
    expect(find.text('Mã mời từ Sale'), findsOneWidget);
    expect(find.text('Nhập tin nhắn'), findsNothing);
    expect(controller.calls, isEmpty);

    await tester.enterText(find.byType(TextField), 'QA-TEST-20261230');
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập mã mời.'), findsNothing);
  });

  testWidgets(
    'invite input stays locked while server verification is pending',
    (tester) async {
      final controller = _FakeSharedChatController();
      final response = Completer<Object?>();
      controller.pendingGuestInvite = response;

      await tester.pumpWidget(
        MaterialApp(
          home: SharedChatScreen(controller: controller, guest: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'QA-PENDING-20261230');
      await tester.tap(find.text('Mở trò chuyện'));
      await tester.pump();

      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(
        tester
            .widget<MlButton>(find.widgetWithText(MlButton, 'Mở trò chuyện'))
            .isBusy,
        isTrue,
      );
      expect(find.text('Nhập tin nhắn'), findsNothing);

      response.complete({
        'name': 'QA Guest',
        'messages': <Map<String, dynamic>>[],
      });
      await tester.pumpAndSettle();

      expect(find.text('QA Guest'), findsOneWidget);
      expect(find.text('Nhập tin nhắn'), findsOneWidget);
    },
  );
}

class _FakeSharedChatController extends Fake implements SharedChatController {
  bool guestInviteAccepted = false;
  Completer<Object?>? pendingGuestInvite;
  final List<String> calls = [];

  @override
  Future<Object?> request(
    String key, {
    String? lead,
    String? code,
    String? peer,
    Map<String, Object?>? body,
    bool revoke = false,
    int? before,
  }) async {
    calls.add(key);
    if (key != 'chat.guest') {
      throw StateError('Unexpected request: $key');
    }
    if (pendingGuestInvite != null) return pendingGuestInvite!.future;
    if (!guestInviteAccepted) {
      throw 'Không thể kết nối. Vui lòng thử lại.';
    }
    return {'name': 'QA Guest', 'messages': <Map<String, dynamic>>[]};
  }
}
