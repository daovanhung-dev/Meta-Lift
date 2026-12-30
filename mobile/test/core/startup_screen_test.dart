import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/startup_screen.dart';

void main() {
  testWidgets('startup shows progress while app dependencies initialize', (
    tester,
  ) async {
    await tester.pumpWidget(const AppStartupScreen());

    expect(find.text('Meta Lift'), findsOneWidget);
    expect(find.text('Đang khởi động ứng dụng…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('startup failure gives a retry action', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      AppStartupScreen(failed: true, onRetry: () => retried = true),
    );

    expect(
      find.text('Chưa thể khởi động ứng dụng. Vui lòng thử lại.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Thử lại'));
    expect(retried, isTrue);
  });

  testWidgets('bootstrap swaps to the app when initialization completes', (
    tester,
  ) async {
    final initialization = Completer<Widget>();
    await tester.pumpWidget(
      AppBootstrapApp(initialize: () => initialization.future),
    );

    expect(find.text('Đang khởi động ứng dụng…'), findsOneWidget);
    initialization.complete(const MaterialApp(home: Text('QA ready')));
    await tester.pumpAndSettle();
    expect(find.text('QA ready'), findsOneWidget);
  });

  testWidgets('bootstrap failure can retry initialization', (tester) async {
    var attempts = 0;
    Future<Widget> initialize() {
      attempts++;
      if (attempts == 1) throw StateError('QA initialization error');
      return Future.value(const MaterialApp(home: Text('QA ready')));
    }

    await tester.pumpWidget(AppBootstrapApp(initialize: initialize));
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa thể khởi động ứng dụng. Vui lòng thử lại.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('QA ready'), findsOneWidget);
  });
}
