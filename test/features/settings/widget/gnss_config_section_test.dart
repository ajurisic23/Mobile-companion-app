import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';
import 'package:mobile_companion_app/features/settings/widgets/gnss_config_section.dart';

const _on = GnssStatus(
  enabled: true,
  available: true,
  valid: true,
  latitude: 46.3,
  longitude: 16.3,
  altitude: 170.5,
);

const _noFix = GnssStatus(enabled: true, available: true, valid: false);
const _off = GnssStatus(enabled: false, available: true, valid: false);
const _unavailable = GnssStatus(enabled: false, available: false, valid: false);

class _FakeService extends GnssConfigService {
  _FakeService(this._onFetch, {Future<GnssStatus> Function(bool)? onUpdate})
    : _onUpdate = onUpdate ?? ((enabled) async => enabled ? _on : _off);

  final Future<GnssStatus> Function() _onFetch;
  final Future<GnssStatus> Function(bool enabled) _onUpdate;
  int calls = 0;
  final List<bool> sent = [];

  @override
  Future<GnssStatus> fetchStatus({required String host, required int port}) {
    calls++;
    return _onFetch();
  }

  @override
  Future<GnssStatus> updateEnabled({
    required String host,
    required int port,
    required bool enabled,
  }) {
    sent.add(enabled);
    return _onUpdate(enabled);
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

Future<void> _pump(
  WidgetTester tester, {
  required GatewayInfo? gateway,
  required GnssConfigService service,
  Listenable? refreshSignal,
}) {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GnssConfigSection(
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
    final service = _FakeService(() async => _on);

    await _pump(tester, gateway: null, service: service);

    expect(
      find.text('Connect to a gateway to see its GNSS settings.'),
      findsOneWidget,
    );
    expect(service.calls, 0);
  });

  testWidgets('shows the fix and the coordinates', (tester) async {
    final service = _FakeService(() async => _on);

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(find.text('Acquired'), findsOneWidget);
    expect(find.text('46.300000'), findsOneWidget);
    expect(find.text('16.300000'), findsOneWidget);
    expect(find.text('170.5 m'), findsOneWidget);
  });

  testWidgets('shows no coordinates without a fix', (tester) async {
    final service = _FakeService(() async => _noFix);

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(find.text('No fix'), findsOneWidget);
    expect(find.text('46.300000'), findsNothing);
  });

  testWidgets('disables the switch when the hardware is unavailable', (
    tester,
  ) async {
    final service = _FakeService(() async => _unavailable);

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    expect(find.text('Not available'), findsOneWidget);
  });

  testWidgets('shows a message when the gateway reports no GNSS hardware', (
    tester,
  ) async {
    final service = _FakeService(
      () async => throw const NetworkException(
        NetworkFailureType.badStatus,
        statusCode: 503,
      ),
    );

    await _pump(tester, gateway: _gateway, service: service);
    await tester.pumpAndSettle();

    expect(
      find.text('GNSS hardware is not available on this gateway.'),
      findsOneWidget,
    );
    expect(find.byType(Switch), findsNothing);
  });

  group('switching', () {
    testWidgets('turns GNSS on without asking for confirmation', (
      tester,
    ) async {
      final service = _FakeService(() async => _off);
      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmationDialog), findsNothing);
      expect(service.sent, [true]);
      expect(find.text('GNSS settings saved.'), findsOneWidget);
      expect(find.text('Acquired'), findsOneWidget);
    });

    testWidgets('sends nothing when turning off is cancelled', (tester) async {
      final service = _FakeService(() async => _on);
      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmationDialog), findsOneWidget);

      await tester.tap(_dialogButton('Cancel'));
      await tester.pumpAndSettle();

      expect(service.sent, isEmpty);
      expect(find.text('GNSS settings saved.'), findsNothing);
    });

    testWidgets('turns GNSS off after confirming', (tester) async {
      final service = _FakeService(() async => _on);
      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(_dialogButton('Turn off'));
      await tester.pumpAndSettle();

      expect(service.sent, [false]);
      expect(find.text('GNSS settings saved.'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
    });

    testWidgets('shows an error when saving fails', (tester) async {
      final service = _FakeService(
        () async => _off,
        onUpdate: (_) async =>
            throw const NetworkException(NetworkFailureType.timeout),
      );
      await _pump(tester, gateway: _gateway, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(
        find.text('The gateway did not respond in time. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('GNSS settings saved.'), findsNothing);
    });
  });

  testWidgets('shows a new fix when the refresh signal fires', (tester) async {
    final signal = _Signal();
    var fetches = 0;
    final service = _FakeService(() async {
      fetches++;
      return fetches == 1 ? _noFix : _on;
    });

    await _pump(
      tester,
      gateway: _gateway,
      service: service,
      refreshSignal: signal,
    );
    await tester.pumpAndSettle();
    expect(find.text('No fix'), findsOneWidget);

    signal.tick();
    await tester.pumpAndSettle();

    expect(find.text('Acquired'), findsOneWidget);
    expect(find.text('46.300000'), findsOneWidget);
  });
}
