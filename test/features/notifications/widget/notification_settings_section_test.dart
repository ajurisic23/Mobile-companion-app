import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/notifications/services/local_notification_service.dart';
import 'package:mobile_companion_app/features/notifications/widgets/notification_settings_section.dart';

class _FakeLocalNotificationService extends LocalNotificationService {
  bool permissionGranted = false;

  int permissionChecks = 0;
  int permissionRequests = 0;
  int settingsOpenCount = 0;
  int notificationCount = 0;

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasPermission() async {
    permissionChecks++;
    return permissionGranted;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<bool> openNotificationSettings() async {
    settingsOpenCount++;
    return true;
  }

  @override
  Future<bool> showTestNotification() async {
    notificationCount++;
    return permissionGranted;
  }
}

Future<void> _pumpSection(
  WidgetTester tester,
  _FakeLocalNotificationService service,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: TargetPlatform.android),
      home: Scaffold(
        body: ListView(
          children: [NotificationSettingsSection(service: service)],
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _expandSection(WidgetTester tester) async {
  await tester.tap(find.text('Notifications'));
  await tester.pumpAndSettle();
}

FilledButton _testNotificationButton(WidgetTester tester) {
  return tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Send test notification'),
  );
}

void main() {
  testWidgets(
    'checks permission on expansion and disables test notification when denied',
    (tester) async {
      final service = _FakeLocalNotificationService();

      await _pumpSection(tester, service);

      expect(service.permissionChecks, 0);
      expect(service.permissionRequests, 0);

      await _expandSection(tester);

      expect(service.permissionChecks, 1);
      expect(find.text('Not granted'), findsOneWidget);
      expect(find.text('Manage permissions'), findsOneWidget);
      expect(find.text('Request permission'), findsNothing);

      expect(_testNotificationButton(tester).onPressed, isNull);

      expect(service.permissionRequests, 0);
      expect(service.notificationCount, 0);
    },
  );

  testWidgets(
    'opens settings, refreshes permission on resume and sends test notification',
    (tester) async {
      final service = _FakeLocalNotificationService();

      await _pumpSection(tester, service);
      await _expandSection(tester);

      await tester.tap(find.text('Manage permissions'));
      await tester.pumpAndSettle();

      expect(service.settingsOpenCount, 1);
      expect(service.permissionRequests, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      service.permissionGranted = true;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpAndSettle();

      expect(find.text('Granted'), findsOneWidget);

      expect(_testNotificationButton(tester).onPressed, isNotNull);

      await tester.tap(find.text('Send test notification'));
      await tester.pumpAndSettle();

      expect(service.notificationCount, 1);
      expect(find.text('Test notification sent.'), findsOneWidget);

      await tester.tap(find.text('Manage permissions'));
      await tester.pumpAndSettle();

      expect(service.settingsOpenCount, 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      service.permissionGranted = false;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpAndSettle();

      expect(find.text('Not granted'), findsOneWidget);

      expect(_testNotificationButton(tester).onPressed, isNull);

      expect(service.notificationCount, 1);
      expect(service.permissionRequests, 0);
    },
  );
}
