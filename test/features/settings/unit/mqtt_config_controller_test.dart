import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:mobile_companion_app/features/settings/state/mqtt_config_controller.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

MqttConfig _configWith(String broker) {
  return MqttConfig(
    broker: broker,
    port: 1883,
    clientId: 'canapp',
    passwordSet: false,
    tls: const MqttTlsConfig(enabled: false, insecureSkipVerify: false),
    keepAliveSeconds: 30,
    qos: 1,
    retain: false,
    cleanSession: true,
  );
}

final _initial = _configWith('broker.local');

const _updated = MqttConfig(
  broker: 'new.local',
  port: 8883,
  clientId: 'canapp',
  passwordSet: true,
  tls: MqttTlsConfig(enabled: true, insecureSkipVerify: false),
  keepAliveSeconds: 30,
  qos: 1,
  retain: false,
  cleanSession: true,
  sideEffects: ['client reconnected'],
);

const _update = MqttConfigUpdate(broker: 'new.local');

class _FakeService extends MqttConfigService {
  _FakeService({
    Future<MqttConfig> Function(String host)? onFetch,
    Future<MqttConfig> Function(MqttConfigUpdate update)? onUpdate,
    Future<MqttStatus> Function()? onStatus,
  }) : _onFetch = onFetch ?? ((_) async => _initial),
       _onUpdate = onUpdate ?? ((_) async => _updated),
       _onStatus = onStatus ?? (() async => const MqttStatus(connected: true));

  final Future<MqttConfig> Function(String host) _onFetch;
  final Future<MqttConfig> Function(MqttConfigUpdate update) _onUpdate;
  final Future<MqttStatus> Function() _onStatus;

  int fetchCalls = 0;
  int updateCalls = 0;
  int statusCalls = 0;
  final List<Map<String, dynamic>> sentUpdates = [];

  @override
  Future<MqttConfig> fetchConfig({required String host, required int port}) {
    fetchCalls++;
    return _onFetch(host);
  }

  @override
  Future<MqttConfig> updateConfig({
    required String host,
    required int port,
    required MqttConfigUpdate update,
  }) {
    updateCalls++;
    sentUpdates.add(update.toJson());
    return _onUpdate(update);
  }

  @override
  Future<MqttStatus> fetchStatus({required String host, required int port}) {
    statusCalls++;
    return _onStatus();
  }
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

Future<MqttConfigController> _loadedController(_FakeService service) async {
  final controller = MqttConfigController(service: service);
  addTearDown(controller.dispose);
  await controller.setTarget(gateway: _gateway);
  return controller;
}

void main() {
  group('loading', () {
    test('starts without a configuration', () {
      final controller = MqttConfigController(service: _FakeService());
      addTearDown(controller.dispose);

      expect(controller.config, isNull);
      expect(controller.isLoading, isFalse);
      expect(controller.loadError, isNull);
    });

    test('loads the configuration of the gateway', () async {
      final service = _FakeService();

      final controller = await _loadedController(service);

      expect(controller.config?.broker, 'broker.local');
      expect(controller.isLoading, isFalse);
      expect(controller.loadError, isNull);
      expect(service.fetchCalls, 1);
    });

    test('does not call the service without a gateway', () async {
      final service = _FakeService();
      final controller = MqttConfigController(service: service);
      addTearDown(controller.dispose);

      await controller.setTarget(gateway: null);

      expect(service.fetchCalls, 0);
      expect(controller.config, isNull);
    });

    test('keeps a user-facing message when loading fails', () async {
      final service = _FakeService(
        onFetch: (_) async =>
            throw const NetworkException(NetworkFailureType.timeout),
      );

      final controller = await _loadedController(service);

      expect(controller.config, isNull);
      expect(
        controller.loadError,
        'The gateway did not respond in time. Please try again.',
      );
      expect(controller.isLoading, isFalse);
    });

    test('loads again after a failure when load is called', () async {
      var attempts = 0;
      final service = _FakeService(
        onFetch: (_) async {
          attempts++;
          if (attempts == 1) {
            throw const NetworkException(NetworkFailureType.network);
          }
          return _initial;
        },
      );
      final controller = await _loadedController(service);

      await controller.load();

      expect(controller.loadError, isNull);
      expect(controller.config?.broker, 'broker.local');
    });

    test('does not load again when the target stays the same', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.setTarget(gateway: _gateway);

      expect(service.fetchCalls, 1);
    });

    test('loads again when the gateway changes', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.setTarget(gateway: _otherGateway);

      expect(service.fetchCalls, 2);
    });

    test('clears the configuration when the gateway is removed', () async {
      final controller = await _loadedController(_FakeService());

      await controller.setTarget(gateway: null);

      expect(controller.config, isNull);
      expect(controller.loadError, isNull);
    });

    test('ignores a late response for a previous gateway', () async {
      final first = Completer<MqttConfig>();
      final service = _FakeService(
        onFetch: (host) => host == '192.168.0.100'
            ? first.future
            : Future.value(_configWith('second')),
      );
      final controller = MqttConfigController(service: service);
      addTearDown(controller.dispose);

      final firstLoad = controller.setTarget(gateway: _gateway);
      await controller.setTarget(gateway: _otherGateway);
      first.complete(_configWith('first'));
      await firstLoad;

      expect(controller.config?.broker, 'second');
    });

    test('notifies listeners when loading starts and finishes', () async {
      final controller = MqttConfigController(service: _FakeService());
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setTarget(gateway: _gateway);

      expect(notifications, 2);
    });

    test('does not fail when disposed while a request is running', () async {
      final completer = Completer<MqttConfig>();
      final service = _FakeService(onFetch: (_) => completer.future);
      final controller = MqttConfigController(service: service);

      final load = controller.setTarget(gateway: _gateway);
      controller.dispose();
      completer.complete(_initial);

      await load;
    });
  });

  group('saving', () {
    test('sends the update to the gateway', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.save(_update);

      expect(service.sentUpdates, [
        {'broker': 'new.local'},
      ]);
    });

    test('shows the resulting configuration only after success', () async {
      final completer = Completer<MqttConfig>();
      final service = _FakeService(onUpdate: (_) => completer.future);
      final controller = await _loadedController(service);

      final result = controller.save(_update);

      expect(controller.isSaving, isTrue);
      expect(controller.saveSucceeded, isFalse);
      expect(controller.config?.broker, 'broker.local');

      completer.complete(_updated);

      expect(await result, isTrue);
      expect(controller.isSaving, isFalse);
      expect(controller.saveSucceeded, isTrue);
      expect(controller.config?.broker, 'new.local');
      expect(controller.sideEffects, ['client reconnected']);
    });

    test('keeps the old configuration and reports a failure', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
        ),
      );
      final controller = await _loadedController(service);

      final result = await controller.save(_update);

      expect(result, isFalse);
      expect(controller.saveSucceeded, isFalse);
      expect(
        controller.saveError,
        'The gateway returned an error (status 400).',
      );
      expect(controller.config?.broker, 'broker.local');
      expect(controller.isSaving, isFalse);
    });

    test('does not send an empty update', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      final result = await controller.save(const MqttConfigUpdate());

      expect(result, isFalse);
      expect(service.updateCalls, 0);
    });

    test('does not save without a gateway', () async {
      final service = _FakeService();
      final controller = MqttConfigController(service: service);
      addTearDown(controller.dispose);

      final result = await controller.save(_update);

      expect(result, isFalse);
      expect(service.updateCalls, 0);
    });

    test('does not save while the configuration is loading', () async {
      final completer = Completer<MqttConfig>();
      final service = _FakeService(onFetch: (_) => completer.future);
      final controller = MqttConfigController(service: service);
      addTearDown(controller.dispose);

      final loading = controller.setTarget(gateway: _gateway);
      final result = await controller.save(_update);
      completer.complete(_initial);
      await loading;

      expect(result, isFalse);
      expect(service.updateCalls, 0);
    });

    test('ignores a second save while one is running', () async {
      final completer = Completer<MqttConfig>();
      final service = _FakeService(onUpdate: (_) => completer.future);
      final controller = await _loadedController(service);

      final first = controller.save(_update);
      final second = await controller.save(const MqttConfigUpdate(port: 9999));
      completer.complete(_updated);

      expect(second, isFalse);
      expect(await first, isTrue);
      expect(service.updateCalls, 1);
    });

    test('clears the previous result when a new save starts', () async {
      var attempts = 0;
      final service = _FakeService(
        onUpdate: (_) async {
          attempts++;
          if (attempts == 1) {
            throw const NetworkException(NetworkFailureType.network);
          }
          return _updated;
        },
      );
      final controller = await _loadedController(service);

      await controller.save(_update);
      expect(controller.saveError, isNotNull);

      await controller.save(_update);

      expect(controller.saveError, isNull);
      expect(controller.saveSucceeded, isTrue);
    });

    test('clearSaveResult removes the success state and messages', () async {
      final controller = await _loadedController(_FakeService());
      await controller.save(_update);

      controller.clearSaveResult();

      expect(controller.saveSucceeded, isFalse);
      expect(controller.saveError, isNull);
      expect(controller.sideEffects, isEmpty);
    });
  });

  group('save failure messages', () {
    test('shows the reason given by the gateway', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
          message:
              'invalid broker configuration: port 0 is out of range 1-65535',
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(_update);

      expect(
        controller.saveError,
        'The gateway rejected the settings: port 0 is out of range 1-65535',
      );
    });

    test('keeps a reason that has no known prefix', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
          message: 'tls.caCert is not a valid PEM certificate bundle',
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(_update);

      expect(
        controller.saveError,
        'The gateway rejected the settings: '
        'tls.caCert is not a valid PEM certificate bundle',
      );
    });

    test('uses the general message when only the prefix was sent', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
          message: 'invalid broker configuration:',
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(_update);

      expect(
        controller.saveError,
        'The gateway returned an error (status 400).',
      );
    });

    test('uses the general message for other statuses', () async {
      final service = _FakeService(
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 500,
          message: 'internal failure',
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(_update);

      expect(
        controller.saveError,
        'The gateway returned an error (status 500).',
      );
    });
  });

  group('refresh', () {
    test('replaces the configuration without a loading state', () async {
      var fetches = 0;
      final service = _FakeService(
        onFetch: (_) async {
          fetches++;
          return fetches == 1 ? _initial : _updated;
        },
      );
      final controller = await _loadedController(service);
      final loadingStates = <bool>[];
      controller.addListener(() => loadingStates.add(controller.isLoading));

      await controller.refresh();

      expect(controller.config?.broker, 'new.local');
      expect(loadingStates, [false]);
    });

    test('keeps the current configuration when refreshing fails', () async {
      var fetches = 0;
      final service = _FakeService(
        onFetch: (_) async {
          fetches++;
          if (fetches == 1) {
            return _initial;
          }
          throw const NetworkException(NetworkFailureType.network);
        },
      );
      final controller = await _loadedController(service);

      await controller.refresh();

      expect(controller.config?.broker, 'broker.local');
      expect(controller.loadError, isNull);
    });

    test('does nothing without a gateway', () async {
      final service = _FakeService();
      final controller = MqttConfigController(service: service);
      addTearDown(controller.dispose);

      await controller.refresh();

      expect(service.fetchCalls, 0);
    });

    test('does nothing when the configuration was never loaded', () async {
      final service = _FakeService(
        onFetch: (_) async =>
            throw const NetworkException(NetworkFailureType.network),
      );
      final controller = await _loadedController(service);

      await controller.refresh();

      expect(service.fetchCalls, 1);
    });

    test('does not refresh while saving', () async {
      final completer = Completer<MqttConfig>();
      final service = _FakeService(onUpdate: (_) => completer.future);
      final controller = await _loadedController(service);

      final saving = controller.save(_update);
      await controller.refresh();
      completer.complete(_updated);
      await saving;

      expect(service.fetchCalls, 1);
    });

    test('ignores a late refresh for a previous gateway', () async {
      final completer = Completer<MqttConfig>();
      var fetches = 0;
      final service = _FakeService(
        onFetch: (_) {
          fetches++;
          if (fetches == 1) {
            return Future.value(_initial);
          }
          if (fetches == 2) {
            return completer.future;
          }
          return Future.value(_configWith('second'));
        },
      );
      final controller = await _loadedController(service);

      final refreshing = controller.refresh();
      await controller.setTarget(gateway: _otherGateway);
      completer.complete(_configWith('first'));
      await refreshing;

      expect(controller.config?.broker, 'second');
    });

    test('ignores a late refresh after the configuration was saved', () async {
      final completer = Completer<MqttConfig>();
      var fetches = 0;
      final service = _FakeService(
        onFetch: (_) {
          fetches++;
          return fetches == 1 ? Future.value(_initial) : completer.future;
        },
      );
      final controller = await _loadedController(service);

      final refreshing = controller.refresh();
      await controller.save(_update);
      completer.complete(_configWith('old'));
      await refreshing;

      expect(controller.config?.broker, 'new.local');
    });

    test(
      'notifies listeners once when the new configuration arrives',
      () async {
        final controller = await _loadedController(_FakeService());
        var notifications = 0;
        controller.addListener(() => notifications++);

        await controller.refresh();

        expect(notifications, 1);
      },
    );
  });
  group('status', () {
    test('loads the status together with the configuration', () async {
      final service = _FakeService();

      final controller = await _loadedController(service);

      expect(controller.status?.connected, isTrue);
      expect(service.statusCalls, 1);
    });

    test('reports a disconnected gateway', () async {
      final service = _FakeService(
        onStatus: () async => const MqttStatus(connected: false),
      );

      final controller = await _loadedController(service);

      expect(controller.status?.connected, isFalse);
    });

    test('still shows the configuration when the status fails', () async {
      final service = _FakeService(
        onStatus: () async =>
            throw const NetworkException(NetworkFailureType.network),
      );

      final controller = await _loadedController(service);

      expect(controller.config?.broker, 'broker.local');
      expect(controller.loadError, isNull);
      expect(controller.status, isNull);
    });

    test('clears the status when the gateway is removed', () async {
      final controller = await _loadedController(_FakeService());

      await controller.setTarget(gateway: null);

      expect(controller.status, isNull);
    });

    test('updates the status when refreshing', () async {
      var fetches = 0;
      final service = _FakeService(
        onStatus: () async {
          fetches++;
          return MqttStatus(connected: fetches > 1);
        },
      );
      final controller = await _loadedController(service);
      expect(controller.status?.connected, isFalse);

      await controller.refresh();

      expect(controller.status?.connected, isTrue);
    });

    test('shows an unknown status when a refresh cannot read it', () async {
      var fetches = 0;
      final service = _FakeService(
        onStatus: () async {
          fetches++;
          if (fetches == 1) {
            return const MqttStatus(connected: true);
          }
          throw const NetworkException(NetworkFailureType.timeout);
        },
      );
      final controller = await _loadedController(service);

      await controller.refresh();

      expect(controller.status, isNull);
      expect(controller.config?.broker, 'broker.local');
    });
  });
}
