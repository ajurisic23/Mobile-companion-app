import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';
import 'package:mobile_companion_app/features/settings/state/gnss_config_controller.dart';

const _on = GnssStatus(
  enabled: true,
  available: true,
  valid: true,
  latitude: 46.3,
  longitude: 16.3,
);

const _off = GnssStatus(enabled: false, available: true, valid: false);

const _unavailable = GnssStatus(enabled: false, available: false, valid: false);

class _FakeService extends GnssConfigService {
  _FakeService({
    Future<GnssStatus> Function()? onFetch,
    Future<GnssStatus> Function(bool enabled)? onUpdate,
  }) : _onFetch = onFetch ?? (() async => _off),
       _onUpdate = onUpdate ?? ((enabled) async => enabled ? _on : _off);

  final Future<GnssStatus> Function() _onFetch;
  final Future<GnssStatus> Function(bool enabled) _onUpdate;

  int fetchCalls = 0;
  final List<bool> sent = [];

  @override
  Future<GnssStatus> fetchStatus({required String host, required int port}) {
    fetchCalls++;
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

final _gateway = GatewayInfo(
  name: 'Test gateway',
  host: '192.168.0.100',
  port: 10000,
);

const _hardwareUnavailable = NetworkException(
  NetworkFailureType.badStatus,
  statusCode: 503,
);

Future<GnssConfigController> _loaded(_FakeService service) async {
  final controller = GnssConfigController(service: service);
  addTearDown(controller.dispose);
  await controller.setTarget(gateway: _gateway);
  return controller;
}

void main() {
  group('loading', () {
    test('loads the status of the gateway', () async {
      final service = _FakeService();

      final controller = await _loaded(service);

      expect(controller.status?.enabled, isFalse);
      expect(controller.loadError, isNull);
      expect(service.fetchCalls, 1);
    });

    test('does not call the service without a gateway', () async {
      final service = _FakeService();
      final controller = GnssConfigController(service: service);
      addTearDown(controller.dispose);

      await controller.setTarget(gateway: null);

      expect(service.fetchCalls, 0);
      expect(controller.status, isNull);
    });

    test('keeps a user-facing message when loading fails', () async {
      final service = _FakeService(
        onFetch: () async =>
            throw const NetworkException(NetworkFailureType.timeout),
      );

      final controller = await _loaded(service);

      expect(controller.status, isNull);
      expect(
        controller.loadError,
        'The gateway did not respond in time. Please try again.',
      );
    });

    test('treats unavailable hardware as a state, not an error', () async {
      final service = _FakeService(
        onFetch: () async => throw _hardwareUnavailable,
      );

      final controller = await _loaded(service);

      expect(controller.isUnavailable, isTrue);
      expect(controller.loadError, isNull);
      expect(controller.status, isNull);
    });
  });

  group('saving', () {
    test('turns GNSS on and shows the resulting status', () async {
      final service = _FakeService();
      final controller = await _loaded(service);

      final result = await controller.save(true);

      expect(result, isTrue);
      expect(service.sent, [true]);
      expect(controller.status?.hasFix, isTrue);
      expect(controller.saveSucceeded, isTrue);
    });

    test('does not send an unchanged value', () async {
      final service = _FakeService();
      final controller = await _loaded(service);

      final result = await controller.save(false);

      expect(result, isFalse);
      expect(service.sent, isEmpty);
    });

    test('does not send when the hardware is unavailable', () async {
      final service = _FakeService(onFetch: () async => _unavailable);
      final controller = await _loaded(service);

      final result = await controller.save(true);

      expect(result, isFalse);
      expect(service.sent, isEmpty);
    });

    test('does not send before the status is loaded', () async {
      final service = _FakeService();
      final controller = GnssConfigController(service: service);
      addTearDown(controller.dispose);

      final result = await controller.save(true);

      expect(result, isFalse);
      expect(service.sent, isEmpty);
    });

    test('keeps the status and reports a failure', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw _hardwareUnavailable,
      );
      final controller = await _loaded(service);

      final result = await controller.save(true);

      expect(result, isFalse);
      expect(controller.saveSucceeded, isFalse);
      expect(
        controller.saveError,
        'GNSS hardware is not available on this gateway.',
      );
      expect(controller.status?.enabled, isFalse);
    });
  });

  group('refresh', () {
    test('picks up a new fix without a loading state', () async {
      var fetches = 0;
      final service = _FakeService(
        onFetch: () async {
          fetches++;
          return fetches == 1 ? _off : _on;
        },
      );
      final controller = await _loaded(service);
      final loadingStates = <bool>[];
      controller.addListener(() => loadingStates.add(controller.isLoading));

      await controller.refresh();

      expect(controller.status?.hasFix, isTrue);
      expect(loadingStates, [false]);
    });

    test('keeps the current status when refreshing fails', () async {
      var fetches = 0;
      final service = _FakeService(
        onFetch: () async {
          fetches++;
          if (fetches == 1) {
            return _on;
          }
          throw const NetworkException(NetworkFailureType.network);
        },
      );
      final controller = await _loaded(service);

      await controller.refresh();

      expect(controller.status?.hasFix, isTrue);
      expect(controller.loadError, isNull);
    });

    test('marks the hardware unavailable when it disappears', () async {
      var fetches = 0;
      final service = _FakeService(
        onFetch: () async {
          fetches++;
          if (fetches == 1) {
            return _on;
          }
          throw _hardwareUnavailable;
        },
      );
      final controller = await _loaded(service);

      await controller.refresh();

      expect(controller.isUnavailable, isTrue);
      expect(controller.status, isNull);
    });

    test('does not refresh while saving', () async {
      final completer = Completer<GnssStatus>();
      final service = _FakeService(onUpdate: (_) => completer.future);
      final controller = await _loaded(service);

      final saving = controller.save(true);
      await controller.refresh();
      completer.complete(_on);
      await saving;

      expect(service.fetchCalls, 1);
    });
  });
}
