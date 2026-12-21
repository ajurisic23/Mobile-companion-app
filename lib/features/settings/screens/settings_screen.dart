import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:mobile_companion_app/features/settings/mock_data.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:mobile_companion_app/features/settings/widgets/can_config_section.dart';
import 'package:mobile_companion_app/features/settings/widgets/gnss_config_section.dart';
import 'package:mobile_companion_app/features/settings/widgets/mqtt_config_section.dart';
import 'package:provider/provider.dart';
import 'package:mobile_companion_app/features/notifications/widgets/notification_settings_section.dart';

import '../models/gateway_setting_section.dart';
import '../widgets/settings_section_card.dart';

class SettingsScreen extends StatefulWidget {
  final List<GatewaySettingSection>? sections;
  final CanConfigService? canConfigService;
  final MqttConfigService? mqttConfigService;
  final GnssConfigService? gnssConfigService;
  final Duration? refreshInterval;

  const SettingsScreen({
    super.key,
    this.sections,
    this.canConfigService,
    this.mqttConfigService,
    this.gnssConfigService,
    this.refreshInterval = const Duration(seconds: 10),
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _RefreshTicker extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ticker = _RefreshTicker();
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    final interval = widget.refreshInterval;
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) => _ticker.tick());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activeGateway = context.watch<ActiveGatewayController>();

    const String connectionInterface = 'CAN0';
    const String ipAddress = '192.168.0.100';

    final displaySections = widget.sections ?? mockGatewaySections;

    return ListView(
      children: [
        Text('Configure the gateway', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          '$connectionInterface\n$ipAddress',
          style: textTheme.bodyMedium?.copyWith(color: Colors.grey),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CanConfigSection(
            gateway: activeGateway.gateway,
            canPort: activeGateway.port,
            service: widget.canConfigService,
            refreshSignal: _ticker,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MqttConfigSection(
            gateway: activeGateway.gateway,
            service: widget.mqttConfigService,
            refreshSignal: _ticker,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GnssConfigSection(
            gateway: activeGateway.gateway,
            service: widget.gnssConfigService,
            refreshSignal: _ticker,
          ),
        ),
        ...displaySections.map((section) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SettingsSectionCard(section: section),
          );
        }),
        const SizedBox(height: 12),
        Text('App settings', style: textTheme.titleLarge),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: NotificationSettingsSection(),
        ),
      ],
    );
  }
}
