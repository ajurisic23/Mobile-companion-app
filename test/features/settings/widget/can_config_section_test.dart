import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/widgets/can_config_section.dart';

typedef _Handler = Future<CanReaderConfig> Function(
    String host,
    int port,
    String canPort,
    );

class _FakeCanConfigService extends CanConfigService {
  _FakeCanConfigService(this._handler);

  final _Handler _handler;
  int calls = 0;

  @override
  Future<CanReaderConfig> fetchReaderConfig({
    required String host,
    required int port,
    required String canPort,
  }) {
    calls++;
    return _handler(host, port, canPort);
  }
}

final _gateway = GatewayInfo(
  name: 'Test gateway',
  host: '192.168.0.100',
  port: 10000,
);
final _can0 = CanPort(name: 'can0', halName: 'CAN1', enabled: true);
final _can1 = CanPort(name: 'can1', halName: 'CAN2', enabled: true);

const _fullConfig = CanReaderConfig(
  enabled: true,
  termination: true,
  transceiverPower: true,
  baudRate: 250000,
  activeProfile: 'j1939-default',
  discoveryMode: false,
);

Future<void> _pump(
    WidgetTester tester, {
      required GatewayInfo? gateway,
      required CanPort? canPort,
      required CanConfigService service,
    }) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CanConfigSection(
            gateway: gateway,
            canPort: canPort,
            service: service,
            initiallyExpanded: true,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('asks to connect when there is no active gateway',
          (tester) async {
        final service = _FakeCanConfigService((_, _,
            _) async => _fullConfig);

        await _pump(tester, gateway: null, canPort: null, service: service);

        expect(
          find.text('Connect to a gateway to see its CAN configuration.'),
          findsOneWidget,
        );
        expect(service.calls, 0);
      });

  testWidgets('asks to select a CAN port when none is selected',
          (tester) async {
        final service = _FakeCanConfigService((_, _,
            _) async => _fullConfig);

        await _pump(tester, gateway: _gateway, canPort: null, service: service);

        expect(
          find.text(
            'Select a CAN port on the Live Dashboard to see its configuration.',
          ),
          findsOneWidget,
        );
        expect(service.calls, 0);
      });

  testWidgets('shows loading while the configuration is fetched',
          (tester) async {
        final completer = Completer<CanReaderConfig>();
        final service = _FakeCanConfigService((_, _, _) => completer.future);

        await _pump(
            tester, gateway: _gateway, canPort: _can0, service: service);
        await tester.pump();

        expect(find.text('Loading CAN configuration...'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        completer.complete(_fullConfig);
        await tester.pumpAndSettle();

        expect(find.text('Loading CAN configuration...'), findsNothing);
      });

  testWidgets('shows the values returned by the gateway', (tester) async {
    final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
    await tester.pumpAndSettle();

    expect(find.text('Reader enabled'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('Baud rate'), findsOneWidget);
    expect(find.text('250 kbit/s'), findsOneWidget);
    expect(find.text('Active profile'), findsOneWidget);
    expect(find.text('j1939-default'), findsOneWidget);
    expect(find.text('Termination'), findsOneWidget);
    expect(find.text('Discovery mode'), findsOneWidget);
    expect(find.text('Transceiver power'), findsOneWidget);
    expect(find.text('On'), findsNWidgets(2));
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('shows a dash for values the gateway does not return',
          (tester) async {
        final service =
        _FakeCanConfigService((_, _, _) async => const CanReaderConfig());

        await _pump(
            tester, gateway: _gateway, canPort: _can0, service: service);
        await tester.pumpAndSettle();

        expect(find.text('—'), findsNWidgets(6));
      });

  testWidgets('shows an error message and a retry button', (tester) async {
    final service = _FakeCanConfigService(
          (_, _, _) async =>
      throw const NetworkException(NetworkFailureType.timeout),
    );

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
    await tester.pumpAndSettle();

    expect(
      find.text('The gateway did not respond in time. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('fetches again when Try again is tapped', (tester) async {
    var attempts = 0;
    final service = _FakeCanConfigService((_, _, _) async {
      attempts++;
      if (attempts == 1) {
        throw const NetworkException(NetworkFailureType.network);
      }
      return _fullConfig;
    });

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(service.calls, 2);
    expect(find.text('250 kbit/s'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('requests the configuration of the selected port',
          (tester) async {
        final requests = <String>[];
        final service = _FakeCanConfigService((host, port, canPort) async {
          requests.add('$host:$port/$canPort');
          return _fullConfig;
        });

        await _pump(
            tester, gateway: _gateway, canPort: _can0, service: service);
        await tester.pumpAndSettle();

        expect(requests, ['192.168.0.100:10000/can0']);
      });

  testWidgets('fetches again when the CAN port changes', (tester) async {
    final requests = <String>[];
    final service = _FakeCanConfigService((host, port, canPort) async {
      requests.add(canPort);
      return _fullConfig;
    });

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
    await tester.pumpAndSettle();
    await _pump(tester, gateway: _gateway, canPort: _can1, service: service);
    await tester.pumpAndSettle();

    expect(requests, ['can0', 'can1']);
  });

  testWidgets('ignores a late response for a previous port', (tester) async {
    final first = Completer<CanReaderConfig>();
    final service = _FakeCanConfigService((host, port, canPort) {
      if (canPort == 'can0') {
        return first.future;
      }
      return Future.value(const CanReaderConfig(activeProfile: 'second'));
    });

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
    await _pump(tester, gateway: _gateway, canPort: _can1, service: service);
    await tester.pumpAndSettle();

    first.complete(const CanReaderConfig(activeProfile: 'first'));
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
    expect(find.text('first'), findsNothing);
  });
}