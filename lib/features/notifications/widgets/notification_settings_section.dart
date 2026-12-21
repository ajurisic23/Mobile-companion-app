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
    final IconData statusIcon;
    final Color statusColor;

    if (!supported) {
      status = 'Not supported';
      statusIcon = Icons.info_outline;
      statusColor = scheme.onSurfaceVariant;
    } else if (_hasPermission == null) {
      status = 'Checking...';
      statusIcon = Icons.hourglass_empty;
      statusColor = scheme.onSurfaceVariant;
    } else if (granted) {
      status = 'Granted';
      statusIcon = Icons.check_circle_outline;
      statusColor = Colors.green.shade700;
    } else {
      status = 'Not granted';
      statusIcon = Icons.warning_amber_rounded;
      statusColor = Colors.orange.shade800;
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Notification permission',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(statusIcon, size: 20, color: statusColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  !supported
                      ? 'Local notifications are not supported on this platform.'
                      : _hasPermission == null
                      ? 'Checking notification permissions.'
                      : granted
                      ? 'Local notifications are enabled.'
                      : 'Enable notifications in your device settings to receive local notifications.',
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
