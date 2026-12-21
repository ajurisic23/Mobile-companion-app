import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/features/notifications/services/local_notification_service.dart';

class NotificationSettingsSection extends StatefulWidget {
  const NotificationSettingsSection({super.key, this.service});

  final LocalNotificationService? service;

  @override
  State<NotificationSettingsSection> createState() =>
      _NotificationSettingsSectionState();
}

class _NotificationSettingsSectionState
    extends State<NotificationSettingsSection>
    with WidgetsBindingObserver {
  late final LocalNotificationService _service;

  bool _isExpanded = false;
  bool _isBusy = false;
  bool? _hasPermission;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? LocalNotificationService();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isExpanded) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    if (_isBusy || !_service.isSupported) return;

    setState(() => _isBusy = true);

    final granted = await _service.hasPermission();

    if (!mounted) return;

    setState(() {
      _hasPermission = granted;
      _isBusy = false;
    });
  }

  Future<void> _requestPermission() async {
    if (_isBusy) return;

    setState(() => _isBusy = true);

    final granted = await _service.requestPermission();

    if (!mounted) return;

    setState(() {
      _hasPermission = granted;
      _isBusy = false;
    });
  }

  Future<void> _openNotificationSettings() async {
    if (_isBusy) return;

    setState(() => _isBusy = true);

    final opened = await _service.openNotificationSettings();

    if (!mounted) return;

    setState(() => _isBusy = false);

    if (opened) {
      await _checkPermission();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open notification settings.')),
      );
    }
  }

  Future<void> _sendTestNotification() async {
    if (_isBusy || _hasPermission != true) return;

    setState(() => _isBusy = true);

    final sent = await _service.showTestNotification();
    final granted = await _service.hasPermission();

    if (!mounted) return;

    setState(() {
      _hasPermission = granted;
      _isBusy = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Test notification sent.'
              : 'Unable to send test notification.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final supported = _service.isSupported;
    final granted = _hasPermission == true;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    final String status;

    if (!supported) {
      status = 'Not supported';
    } else if (_hasPermission == null) {
      status = 'Checking...';
    } else {
      status = granted ? 'Granted' : 'Not granted';
    }

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        leading: Icon(Icons.notifications_outlined, color: scheme.primary),
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Manage local notifications'),
        onExpansionChanged: (expanded) {
          _isExpanded = expanded;

          if (expanded) {
            _checkPermission();
          }
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Notification permission', style: textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: granted ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  !supported
                      ? 'Local notifications are not supported on this platform.'
                      : granted
                      ? 'Local notifications are enabled.'
                      : 'Manage notification permissions in your device settings. ',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (supported) ...[
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: 'Manage permissions',
                    onPressed: _isBusy ? null : _openNotificationSettings,
                  ),
                  if (isIOS && !granted) ...[
                    const SizedBox(height: 8),
                    SecondaryButton(
                      label: 'Request permission',
                      onPressed: _isBusy || _hasPermission == null
                          ? null
                          : _requestPermission,
                    ),
                  ],
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: 'Send test notification',
                    onPressed: _isBusy || !granted
                        ? null
                        : _sendTestNotification,
                  ),
                ],
                if (_isBusy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
