import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';

class LocalNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _isInitialized = false;
  Future<bool>? _initialization;

  static const String _channelId = 'local_notifications';
  static const String _channelName = 'Local notifications';
  static const String _channelDescription =
      'Local notifications from Mobile Companion App';
  static const MethodChannel _settingsChannel = MethodChannel(
    'mobile_companion_app/notification_settings',
  );

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> initialize() async {
    if (!isSupported) return false;
    if (_isInitialized) return true;

    return _initialization ??= _initialize();
  }

  Future<bool> _initialize() async {
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      _isInitialized = await _plugin.initialize(settings: settings) ?? false;

      return _isInitialized;
    } catch (error) {
      debugPrint('Failed to initialize notifications: $error');
      return false;
    } finally {
      _initialization = null;
    }
  }

  Future<bool> hasPermission() async {
    if (!await initialize()) return false;

    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

          return await android?.areNotificationsEnabled() ?? false;

        case TargetPlatform.iOS:
          final ios = _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >();

          final permissions = await ios?.checkPermissions();

          return permissions?.isEnabled ?? false;

        default:
          return false;
      }
    } catch (error) {
      debugPrint('Failed to check notification permission: $error');
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!await initialize()) return false;
    if (await hasPermission()) return true;

    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

          await android?.requestNotificationsPermission();
          break;

        case TargetPlatform.iOS:
          final ios = _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >();

          await ios?.requestPermissions(alert: true, sound: true);
          break;

        default:
          return false;
      }

      return await hasPermission();
    } catch (error) {
      debugPrint('Failed to request notification permission: $error');
      return false;
    }
  }

  Future<bool> openNotificationSettings() async {
    if (!isSupported) return false;

    try {
      return await _settingsChannel.invokeMethod<bool>(
            'openNotificationSettings',
          ) ??
          false;
    } catch (error) {
      debugPrint('Failed to open notification settings: $error');
      return false;
    }
  }

  Future<bool> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!await hasPermission()) return false;

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      );

      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );

      return true;
    } catch (error) {
      debugPrint('Failed to show notification: $error');
      return false;
    }
  }

  Future<bool> showTestNotification() {
    return showNotification(
      id: 0,
      title: 'Test notification',
      body: 'Local notifications are working.',
    );
  }
}
