import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/screens/settings_screen.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:provider/provider.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

class _FakeCanConfigService extends CanConfigService {
  int calls = 0;

  @override
  Future<CanReaderConfig> fetchReaderConfig({
    required String host,
    required int port,
    required String canPort,
  }) async {
    calls++;
    return const CanReaderConfig(baudRate: 250000);
  }
}

class _FakeMqttConfigService extends MqttConfigService {
  int calls = 0;

  @override
  Future<MqttConfig> fetchConfig({
    required String host,
    required int port,
  }) async {
    calls++;
    return const MqttConfig(
      broker: 'broker.local',
      port: 1883,
      clientId: 'gateway-1',
      passwordSet: false,
      tls: MqttTlsConfig(enabled: false, insecureSkipVerify: false),
      keepAliveSeconds: 60,
      qos: 1,
      retain: false,
      cleanSession: true,
    );
  }

  @override
  Future<MqttStatus> fetchStatus({
    required String host,
    required int port,
  }) async {
    return const MqttStatus(connected: true);
  }
}

ActiveGatewayController _activeGateway() {
  return ActiveGatewayController()
    ..selectGateway(
      GatewayInfo(name: 'Test gateway', host: '192.168.0.100', port: 10000),
    )
    ..selectPort(CanPort(name: 'can0', halName: 'CAN1', enabled: true));
}

Future<void> _pump(
  WidgetTester tester, {
  required ActiveGatewayController activeGateway,
  _FakeCanConfigService? canService,
  _FakeMqttConfigService? mqttService,
  Duration? refreshInterval,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<ActiveGatewayController>.value(
      value: activeGateway,
      child: MaterialApp(
        home: Scaffold(
          body: SettingsScreen(
            canConfigService: canService ?? _FakeCanConfigService(),
            mqttConfigService: mqttService ?? _FakeMqttConfigService(),
            refreshInterval: refreshInterval,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the CAN configuration section before the others', (
    tester,
  ) async {
    await _pump(tester, activeGateway: ActiveGatewayController());

    final canSection = tester.getTopLeft(find.text('Readers / CAN ports')).dy;
    final network = tester.getTopLeft(find.text('Network & Connectivity')).dy;

    expect(canSection, lessThan(network));
  });

  testWidgets('keeps the other settings sections', (tester) async {
    await _pump(tester, activeGateway: ActiveGatewayController());

    expect(find.text('Network & Connectivity'), findsOneWidget);
    expect(find.text('MQTT Broker'), findsOneWidget);
    expect(find.text('GNSS & Location'), findsOneWidget);
  });

  testWidgets('keeps the CAN configuration section collapsed at first', (
    tester,
  ) async {
    await _pump(tester, activeGateway: ActiveGatewayController());

    expect(
      find.text('Connect to a gateway to see its CAN configuration.'),
      findsNothing,
    );
  });

  testWidgets('has no global save button', (tester) async {
    await _pump(tester, activeGateway: ActiveGatewayController());

    expect(find.text('Save changes'), findsNothing);
  });

  testWidgets('shows the configuration of the active port', (tester) async {
    await _pump(tester, activeGateway: _activeGateway());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Readers / CAN ports'));
    await tester.pumpAndSettle();

    expect(find.text('250 kbit/s'), findsOneWidget);
  });

  testWidgets('shows the MQTT settings of the active gateway', (tester) async {
    await _pump(tester, activeGateway: _activeGateway());
    await tester.pumpAndSettle();

    await tester.tap(find.text('MQTT Broker'));
    await tester.pumpAndSettle();

    expect(find.text('broker.local'), findsOneWidget);
  });

  testWidgets('refreshes the open sections with one shared timer', (
    tester,
  ) async {
    final canService = _FakeCanConfigService();
    final mqttService = _FakeMqttConfigService();

    await _pump(
      tester,
      activeGateway: _activeGateway(),
      canService: canService,
      mqttService: mqttService,
      refreshInterval: const Duration(seconds: 10),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Readers / CAN ports'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MQTT Broker'));
    await tester.pumpAndSettle();

    final canBefore = canService.calls;
    final mqttBefore = mqttService.calls;

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();

    expect(canService.calls, canBefore + 1);
    expect(mqttService.calls, mqttBefore + 1);
  });
}
