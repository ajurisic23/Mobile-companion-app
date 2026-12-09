import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:mobile_companion_app/features/settings/widgets/mqtt_config_section.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

class _FakeService extends MqttConfigService {
  _FakeService(this._onFetch, {this.onUpdate, this.onStatus});

  final Future<MqttConfig> Function() _onFetch;
  final Future<MqttConfig> Function(MqttConfigUpdate update)? onUpdate;
  final Future<MqttStatus> Function()? onStatus;
  int calls = 0;
  final List<MqttConfigUpdate> updates = [];

  @override
  Future<MqttConfig> fetchConfig({required String host, required int port}) {
    calls++;
    return _onFetch();
  }

  @override
  Future<MqttConfig> updateConfig({
    required String host,
    required int port,
    required MqttConfigUpdate update,
  }) {
    updates.add(update);
    return onUpdate!(update);
  }

  @override
  Future<MqttStatus> fetchStatus({required String host, required int port}) {
    final handler = onStatus;
    if (handler == null) {
      return Future.value(_connectedStatus);
    }
    return handler();
  }
}

class _Signal extends ChangeNotifier {
  void tick() => notifyListeners();
}

final _gateway = GatewayInfo(
  name: 'Test gateway',
  host: '192.168.0.100',
  port: 10000,
);
final _otherGateway = GatewayInfo(
  name: 'Other gateway',
  host: '192.168.0.101',
  port: 10000,
);
final _connectedStatus = MqttStatus(
  connected: true,
  connectedSince: DateTime.utc(2026, 12, 9, 10, 21, 42),
);

MqttConfig _config({
  int port = 1883,
  bool passwordSet = true,
  List<String> sideEffects = const [],
}) {
  return MqttConfig(
    broker: 'broker.local',
    port: port,
    clientId: 'gateway-1',
    username: 'user',
    passwordSet: passwordSet,
    tls: const MqttTlsConfig(enabled: false, insecureSkipVerify: false),
    keepAliveSeconds: 60,
    qos: 1,
    retain: false,
    cleanSession: true,
    sideEffects: sideEffects,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required GatewayInfo? gateway,
  required MqttConfigService service,
  Listenable? refreshSignal,
}) {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MqttConfigSection(
            gateway: gateway,
            service: service,
            initiallyExpanded: true,
            refreshSignal: refreshSignal,
          ),
        ),
      ),
    ),
  );
}

Finder _dialogButton(String label) {
  return find.descendant(
    of: find.byType(ConfirmationDialog),
    matching: find.text(label),
  );
}

void main() {
  testWidgets('asks to connect when there is no active gateway', (
    tester,
  ) async {
    final service = _FakeService(() async => _config());

    await _pump(tester, gateway: null, service: service);

    expect(
      find.text('Connect to a gateway to see its MQTT settings.'),
      findsOneWidget,
    );
    expect(service.calls, 0);
  });

  testWidgets('shows loading while the settings are fetched', (tester) async {
    final completer = Completer<MqttConfig>();
    final service = _FakeService(() => completer.future);

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pump();

    expect(find.text('Loading MQTT settings...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_config());
    await tester.pumpAndSettle();

    expect(find.text('Loading MQTT settings...'), findsNothing);
  });

  testWidgets('shows the settings and never the password', (tester) async {
    final service = _FakeService(() async => _config());

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(find.text('broker.local'), findsOneWidget);
    expect(find.text('1883'), findsOneWidget);
    expect(find.text('gateway-1'), findsOneWidget);
    expect(find.text('user'), findsOneWidget);
    expect(find.text('60 s'), findsOneWidget);
    expect(find.text('Set'), findsOneWidget);
  });

  testWidgets('shows an error and fetches again on Try again', (tester) async {
    var attempts = 0;
    final service = _FakeService(() async {
      attempts++;
      if (attempts == 1) {
        throw const NetworkException(NetworkFailureType.timeout);
      }
      return _config();
    });

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(
      find.text('The gateway did not respond in time. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Edit settings'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(service.calls, 2);
    expect(find.text('broker.local'), findsOneWidget);
  });

  group('editing', () {
    Future<_FakeService> openForm(
      WidgetTester tester, {
      Future<MqttConfig> Function(MqttConfigUpdate update)? onUpdate,
    }) async {
      final service = _FakeService(
        () async => _config(),
        onUpdate:
            onUpdate ??
            (_) async => _config(
              port: 8883,
              sideEffects: const ['reconnecting to the broker'],
            ),
      );
      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit settings'));
      await tester.pumpAndSettle();
      return service;
    }

    Future<void> changePortAndSave(WidgetTester tester) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Port'),
        '8883',
      );
      await tester.pump();
      await tester.tap(find.text('Save MQTT settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('returns to the values without saving on Cancel', (
      tester,
    ) async {
      final service = await openForm(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Edit settings'), findsOneWidget);
      expect(find.text('Save MQTT settings'), findsNothing);
      expect(service.updates, isEmpty);
    });

    testWidgets('asks for confirmation before sending anything', (
      tester,
    ) async {
      final service = await openForm(tester);

      await changePortAndSave(tester);

      expect(find.byType(ConfirmationDialog), findsOneWidget);
      expect(service.updates, isEmpty);
    });

    testWidgets(
      'sends nothing and keeps the form when the dialog is declined',
      (tester) async {
        final service = await openForm(tester);

        await changePortAndSave(tester);
        await tester.tap(_dialogButton('Cancel'));
        await tester.pumpAndSettle();

        expect(service.updates, isEmpty);
        expect(find.text('Save MQTT settings'), findsOneWidget);
        expect(find.text('MQTT settings saved.'), findsNothing);
      },
    );

    testWidgets('sends the change and shows the saved settings', (
      tester,
    ) async {
      final service = await openForm(tester);

      await changePortAndSave(tester);
      await tester.tap(_dialogButton('Save'));
      await tester.pumpAndSettle();

      expect(service.updates.single.toJson()['port'], 8883);
      expect(find.text('MQTT settings saved.'), findsOneWidget);
      expect(find.text('reconnecting to the broker'), findsOneWidget);
      expect(find.text('8883'), findsOneWidget);
      expect(find.text('Edit settings'), findsOneWidget);
    });

    testWidgets('shows success only after the gateway confirms', (
      tester,
    ) async {
      final completer = Completer<MqttConfig>();
      await openForm(tester, onUpdate: (_) => completer.future);

      await changePortAndSave(tester);
      await tester.tap(_dialogButton('Save'));
      await tester.pump();

      expect(find.text('Saving...'), findsOneWidget);
      expect(find.text('MQTT settings saved.'), findsNothing);

      completer.complete(_config(port: 8883));
      await tester.pumpAndSettle();

      expect(find.text('MQTT settings saved.'), findsOneWidget);
    });

    testWidgets(
      'keeps the form and shows the gateway error when saving fails',
      (tester) async {
        await openForm(
          tester,
          onUpdate: (_) async => throw const NetworkException(
            NetworkFailureType.badStatus,
            statusCode: 400,
            message: 'invalid broker configuration: port out of range',
          ),
        );

        await changePortAndSave(tester);
        await tester.tap(_dialogButton('Save'));
        await tester.pumpAndSettle();

        expect(
          find.text('The gateway rejected the settings: port out of range'),
          findsOneWidget,
        );
        expect(find.text('MQTT settings saved.'), findsNothing);
        expect(find.text('Save MQTT settings'), findsOneWidget);
      },
    );

    testWidgets('closes the form when the gateway changes', (tester) async {
      final service = await openForm(tester);

      await _pump(tester, gateway: _otherGateway, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Save MQTT settings'), findsNothing);
      expect(find.text('Edit settings'), findsOneWidget);
    });
  });

  group('refreshing', () {
    testWidgets('loads the settings again when Refresh is tapped', (
      tester,
    ) async {
      var fetches = 0;
      final service = _FakeService(() async {
        fetches++;
        return fetches == 1 ? _config() : _config(port: 8883);
      });

      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      expect(service.calls, 2);
      expect(find.text('8883'), findsOneWidget);
    });

    testWidgets('refreshes the values when the refresh signal fires', (
      tester,
    ) async {
      final signal = _Signal();
      var fetches = 0;
      final service = _FakeService(() async {
        fetches++;
        return fetches == 1 ? _config() : _config(port: 8883);
      });

      await _pump(
        tester,
        gateway: _gateway,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();
      expect(find.text('1883'), findsOneWidget);

      signal.tick();
      await tester.pumpAndSettle();

      expect(find.text('8883'), findsOneWidget);
    });

    testWidgets('does not refresh while the form is open', (tester) async {
      final signal = _Signal();
      final service = _FakeService(() async => _config());

      await _pump(
        tester,
        gateway: _gateway,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit settings'));
      await tester.pumpAndSettle();

      signal.tick();
      signal.tick();
      await tester.pumpAndSettle();

      expect(service.calls, 1);
    });

    testWidgets('does not refresh while collapsed and refreshes on opening', (
      tester,
    ) async {
      final signal = _Signal();
      final service = _FakeService(() async => _config());

      await _pump(
        tester,
        gateway: _gateway,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('MQTT Broker'));
      await tester.pumpAndSettle();
      signal.tick();
      await tester.pump();
      expect(service.calls, 1);

      await tester.tap(find.text('MQTT Broker'));
      await tester.pumpAndSettle();
      expect(service.calls, 2);
    });
  });

  group('connection status', () {
    testWidgets('shows a connected gateway', (tester) async {
      final service = _FakeService(() async => _config());

      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Connection'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Last error'), findsNothing);
    });

    testWidgets('shows a disconnected gateway', (tester) async {
      final service = _FakeService(
        () async => _config(),
        onStatus: () async => const MqttStatus(connected: false),
      );

      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Disconnected'), findsOneWidget);
    });

    testWidgets(
      'shows Disconnected and the error when the broker is unreachable',
      (tester) async {
        final service = _FakeService(
          () async => _config(),
          onStatus: () async =>
              const MqttStatus(connected: true, lastError: 'EOF'),
        );

        await _pump(tester, gateway: _gateway, service: service);
        await tester.pumpAndSettle();

        expect(find.text('Disconnected'), findsOneWidget);
        expect(find.text('Last error'), findsOneWidget);
        expect(find.text('EOF'), findsOneWidget);
      },
    );

    testWidgets('shows a dash when the status is unknown', (tester) async {
      final service = _FakeService(
        () async => _config(),
        onStatus: () async =>
            throw const NetworkException(NetworkFailureType.network),
      );

      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      expect(find.text('—'), findsOneWidget);
      expect(find.text('broker.local'), findsOneWidget);
    });

    testWidgets('shows the Connection row above the broker host', (
      tester,
    ) async {
      final service = _FakeService(() async => _config());

      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      final connection = tester.getTopLeft(find.text('Connection')).dy;
      final broker = tester.getTopLeft(find.text('Broker host')).dy;

      expect(connection, lessThan(broker));
    });

    testWidgets('updates the status when the refresh signal fires', (
      tester,
    ) async {
      final signal = _Signal();
      var statusFetches = 0;
      final service = _FakeService(
        () async => _config(),
        onStatus: () async {
          statusFetches++;
          if (statusFetches == 1) {
            return const MqttStatus(connected: true, lastError: 'EOF');
          }
          return _connectedStatus;
        },
      );

      await _pump(
        tester,
        gateway: _gateway,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();
      expect(find.text('Disconnected'), findsOneWidget);

      signal.tick();
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Last error'), findsNothing);
    });
  });
}
