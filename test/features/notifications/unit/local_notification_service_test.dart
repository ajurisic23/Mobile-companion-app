import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/notifications/services/local_notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  late LocalNotificationService service;
  late List<MethodCall> calls;
  late bool permissionGranted;
  late bool grantPermissionOnRequest;
  late bool shouldFail;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    permissionGranted = false;
    grantPermissionOnRequest = false;
    shouldFail = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);

          if (shouldFail) {
            throw PlatformException(
              code: 'notification_error',
              message: 'Simulated notification failure',
            );
          }

          switch (call.method) {
            case 'initialize':
              return true;

            case 'areNotificationsEnabled':
              return permissionGranted;

            case 'requestNotificationsPermission':
              permissionGranted = grantPermissionOnRequest;
              return permissionGranted;

            case 'show':
              return null;

            default:
              throw MissingPluginException(call.method);
          }
        });

    service = LocalNotificationService();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);

    debugDefaultTargetPlatformOverride = null;
  });

  int countCalls(String method) {
    return calls.where((call) => call.method == method).length;
  }

  group('LocalNotificationService', () {
    test('initializes once without requesting permission', () async {
      expect(await service.initialize(), isTrue);
      expect(await service.initialize(), isTrue);

      expect(countCalls('initialize'), 1);
      expect(countCalls('requestNotificationsPermission'), 0);
    });

    test('requests and receives notification permission', () async {
      expect(await service.hasPermission(), isFalse);

      grantPermissionOnRequest = true;

      expect(await service.requestPermission(), isTrue);
      expect(await service.hasPermission(), isTrue);
      expect(countCalls('requestNotificationsPermission'), 1);
    });

    test('handles denied permission without showing notifications', () async {
      expect(await service.requestPermission(), isFalse);
      expect(await service.hasPermission(), isFalse);
      expect(await service.showTestNotification(), isFalse);

      expect(countCalls('requestNotificationsPermission'), 1);
      expect(countCalls('show'), 0);
    });

    test('shows a test notification when permission is granted', () async {
      permissionGranted = true;

      expect(await service.showTestNotification(), isTrue);
      expect(countCalls('show'), 1);

      final call = calls.singleWhere((call) => call.method == 'show');

      expect(call.arguments['id'], 0);
      expect(call.arguments['title'], 'Test notification');
      expect(call.arguments['body'], 'Local notifications are working.');
    });

    test('handles unsupported platforms safely', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      expect(service.isSupported, isFalse);
      expect(await service.initialize(), isFalse);
      expect(await service.hasPermission(), isFalse);
      expect(await service.requestPermission(), isFalse);
      expect(await service.showTestNotification(), isFalse);

      expect(calls, isEmpty);
    });

    test('handles plugin failures safely', () async {
      shouldFail = true;

      expect(await service.initialize(), isFalse);
      expect(await service.requestPermission(), isFalse);
      expect(await service.showTestNotification(), isFalse);

      shouldFail = false;

      expect(await service.initialize(), isTrue);
    });
  });
}
