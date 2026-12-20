import 'package:flutter/material.dart';
import 'package:mobile_companion_app/features/settings/models/gateway_setting_section.dart';
import 'package:mobile_companion_app/features/settings/models/gateway_setting_item.dart';

final List<GatewaySettingSection> mockGatewaySections = [
  const GatewaySettingSection(
    title: 'Network & Connectivity',
    subtitle: 'IP address, Wi-Fi and port configuration',
    icon: Icons.wifi_rounded,
    initiallyExpanded: false,
    settings: [
      GatewaySettingItem(label: 'IP Address', value: '192.168.0.100'),
      GatewaySettingItem(label: 'Subnet Mask', value: '255.255.255.0'),
      GatewaySettingItem(label: 'Port', value: '8883'),
    ],
  ),
];