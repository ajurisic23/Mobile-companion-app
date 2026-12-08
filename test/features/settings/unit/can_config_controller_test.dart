import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/state/can_config_controller.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';
import 'package:mobile_companion_app/features/settings/services/profile_service.dart';

const _initial = CanReaderConfig(
  enabled: true,
  baudRate: 250000,
  activeProfile: 'j1939-default',
);

const _updated = CanReaderConfig(
  enabled: true,
  baudRate: 500000,
  activeProfile: 'j1939-default',
  sideEffects: ['reader restarted: baud rate changed'],
);

class _FakeService extends CanConfigService {
  _FakeService({
    Future<CanReaderConfig> Function(String canPort)? onFetch,
    Future<CanReaderConfig> Function(String canPort, CanConfigUpdate update)?
    onUpdate,
  })  : _onFetch = onFetch ?? ((_) async => _initial),
        _onUpdate = onUpdate ?? ((_, _) async => _updated);

  final Future<CanReaderConfig> Function(String canPort) _onFetch;
  final Future<CanReaderConfig> Function(String canPort, CanConfigUpdate update)
  _onUpdate;

  int fetchCalls = 0;
  int updateCalls = 0;
  final List<String> updatedPorts = [];
  final List<Map<String, Object>> sentUpdates = [];

  @override
  Future<CanReaderConfig> fetchReaderConfig({
    required String host,
    required int port,
    required String canPort,
  }) {
    fetchCalls++;
    return _onFetch(canPort);
  }

  @override
  Future<CanReaderConfig> updateReaderConfig({
    required String host,
    required int port,
    required String canPort,
    required CanConfigUpdate update,
  }) {
    updateCalls++;
    updatedPorts.add(canPort);
    sentUpdates.add(update.toJson());
    return _onUpdate(canPort, update);
  }
}

const _profiles = [
  CanProfile(name: 'j1939-can0.json', kind: 'template', readOnly: true),
  CanProfile(name: 'custom.json', kind: 'user'),
];

class _FakeProfileService extends ProfileService {
  _FakeProfileService([Future<List<CanProfile>> Function()? onFetch])
      : _onFetch = onFetch ?? (() async => _profiles);

  final Future<List<CanProfile>> Function() _onFetch;
  int calls = 0;

  @override
  Future<List<CanProfile>> fetchProfiles({
    required String host,
    required int port,
  }) {
    calls++;
    return _onFetch();
  }
}

final _otherGateway = GatewayInfo(
  name: 'Other gateway',
  host: '192.168.0.101',
  port: 10000,
);

Future<CanConfigController> _loadedControllerWith(
    _FakeProfileService profileService,
    ) async {
  final controller = CanConfigController(
    service: _FakeService(),
    profileService: profileService,
  );
  addTearDown(controller.dispose);
  await controller.setTarget(gateway: _gateway, canPort: _can0);
  return controller;
}

final _gateway = GatewayInfo(
  name: 'Test gateway',
  host: '192.168.0.100',
  port: 10000,
);
final _can0 = CanPort(name: 'can0', halName: 'CAN1', enabled: true);
final _can1 = CanPort(name: 'can1', halName: 'CAN2', enabled: true);

Future<CanConfigController> _loadedController(_FakeService service) async {
  final controller = CanConfigController(service: service);
  addTearDown(controller.dispose);
  await controller.setTarget(gateway: _gateway, canPort: _can0);
  return controller;
}

void main() {
  group('loading', () {
    test('starts without a configuration', () {
      final controller = CanConfigController(service: _FakeService());
      addTearDown(controller.dispose);

      expect(controller.config, isNull);
      expect(controller.isLoading, isFalse);
      expect(controller.loadError, isNull);
    });

    test('loads the configuration of the selected port', () async {
      final service = _FakeService();

      final controller = await _loadedController(service);

      expect(controller.config?.baudRate, 250000);
      expect(controller.isLoading, isFalse);
      expect(controller.loadError, isNull);
      expect(service.fetchCalls, 1);
    });

    test('does not call the service without a gateway or port', () async {
      final service = _FakeService();
      final controller = CanConfigController(service: service);
      addTearDown(controller.dispose);

      await controller.setTarget(gateway: null, canPort: null);
      await controller.setTarget(gateway: _gateway, canPort: null);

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
      expect(controller.config?.baudRate, 250000);
    });

    test('does not load again when the target stays the same', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.setTarget(gateway: _gateway, canPort: _can0);

      expect(service.fetchCalls, 1);
    });

    test('loads again when the CAN port changes', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.setTarget(gateway: _gateway, canPort: _can1);

      expect(service.fetchCalls, 2);
    });

    test('clears the configuration when the target is removed', () async {
      final controller = await _loadedController(_FakeService());

      await controller.setTarget(gateway: null, canPort: null);

      expect(controller.config, isNull);
      expect(controller.loadError, isNull);
    });

    test('ignores a late response for a previous port', () async {
      final first = Completer<CanReaderConfig>();
      final service = _FakeService(
        onFetch: (canPort) => canPort == 'can0'
            ? first.future
            : Future.value(const CanReaderConfig(activeProfile: 'second')),
      );
      final controller = CanConfigController(service: service);
      addTearDown(controller.dispose);

      final firstLoad = controller.setTarget(gateway: _gateway, canPort: _can0);
      await controller.setTarget(gateway: _gateway, canPort: _can1);
      first.complete(const CanReaderConfig(activeProfile: 'first'));
      await firstLoad;

      expect(controller.config?.activeProfile, 'second');
    });

    test('notifies listeners when loading starts and finishes', () async {
      final controller = CanConfigController(service: _FakeService());
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setTarget(gateway: _gateway, canPort: _can0);

      expect(notifications, 2);
    });

    test('does not fail when disposed while a request is running', () async {
      final completer = Completer<CanReaderConfig>();
      final service = _FakeService(onFetch: (_) => completer.future);
      final controller = CanConfigController(service: service);

      final load = controller.setTarget(gateway: _gateway, canPort: _can0);
      controller.dispose();
      completer.complete(_initial);

      await load;
    });
  });

  group('saving', () {
    test('sends the update to the selected port', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      await controller.save(const CanConfigUpdate(baudRate: 500000));

      expect(service.updatedPorts, ['can0']);
      expect(service.sentUpdates, [
        {'baudRate': 500000},
      ]);
    });

    test('shows the resulting configuration only after success', () async {
      final completer = Completer<CanReaderConfig>();
      final service = _FakeService(onUpdate: (_, _) => completer.future);
      final controller = await _loadedController(service);

      final result = controller.save(const CanConfigUpdate(baudRate: 500000));

      expect(controller.isSaving, isTrue);
      expect(controller.saveSucceeded, isFalse);
      expect(controller.config?.baudRate, 250000);

      completer.complete(_updated);

      expect(await result, isTrue);
      expect(controller.isSaving, isFalse);
      expect(controller.saveSucceeded, isTrue);
      expect(controller.config?.baudRate, 500000);
      expect(controller.sideEffects, ['reader restarted: baud rate changed']);
    });

    test('keeps the old configuration and reports a failure', () async {
      final service = _FakeService(
        onUpdate: (_, _) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
        ),
      );
      final controller = await _loadedController(service);

      final result = await controller.save(
        const CanConfigUpdate(baudRate: 500000),
      );

      expect(result, isFalse);
      expect(controller.saveSucceeded, isFalse);
      expect(
        controller.saveError,
        'The gateway returned an error (status 400).',
      );
      expect(controller.config?.baudRate, 250000);
      expect(controller.isSaving, isFalse);
    });

    test('does not send an empty update', () async {
      final service = _FakeService();
      final controller = await _loadedController(service);

      final result = await controller.save(const CanConfigUpdate());

      expect(result, isFalse);
      expect(service.updateCalls, 0);
    });

    test('does not save without a target', () async {
      final service = _FakeService();
      final controller = CanConfigController(service: service);
      addTearDown(controller.dispose);

      final result = await controller.save(const CanConfigUpdate(enabled: true));

      expect(result, isFalse);
      expect(service.updateCalls, 0);
    });

    test('ignores a second save while one is running', () async {
      final completer = Completer<CanReaderConfig>();
      final service = _FakeService(onUpdate: (_, _) => completer.future);
      final controller = await _loadedController(service);

      final first = controller.save(const CanConfigUpdate(enabled: false));
      final second = await controller.save(const CanConfigUpdate(enabled: true));
      completer.complete(_updated);

      expect(second, isFalse);
      expect(await first, isTrue);
      expect(service.updateCalls, 1);
    });

    test('clears the previous result when a new save starts', () async {
      var attempts = 0;
      final service = _FakeService(
        onUpdate: (_, _) async {
          attempts++;
          if (attempts == 1) {
            throw const NetworkException(NetworkFailureType.network);
          }
          return _updated;
        },
      );
      final controller = await _loadedController(service);

      await controller.save(const CanConfigUpdate(enabled: false));
      expect(controller.saveError, isNotNull);

      await controller.save(const CanConfigUpdate(enabled: false));

      expect(controller.saveError, isNull);
      expect(controller.saveSucceeded, isTrue);
    });

    test('clearSaveResult removes the success state and messages', () async {
      final controller = await _loadedController(_FakeService());
      await controller.save(const CanConfigUpdate(baudRate: 500000));

      controller.clearSaveResult();

      expect(controller.saveSucceeded, isFalse);
      expect(controller.saveError, isNull);
      expect(controller.sideEffects, isEmpty);
    });
  });
  group('profiles', () {
    test('does not load profiles together with the configuration', () async {
      final profileService = _FakeProfileService();

      final controller = await _loadedControllerWith(profileService);

      expect(controller.profiles, isEmpty);
      expect(profileService.calls, 0);
    });

    test('loads the available profiles on request', () async {
      final profileService = _FakeProfileService();
      final controller = await _loadedControllerWith(profileService);

      await controller.loadProfiles();

      expect(controller.profiles.map((profile) => profile.name), [
        'j1939-can0.json',
        'custom.json',
      ]);
      expect(controller.isLoadingProfiles, isFalse);
      expect(controller.profilesError, isNull);
    });

    test('does not load profiles without a gateway', () async {
      final profileService = _FakeProfileService();
      final controller = CanConfigController(
        service: _FakeService(),
        profileService: profileService,
      );
      addTearDown(controller.dispose);

      await controller.loadProfiles();

      expect(profileService.calls, 0);
    });

    test('keeps a user-facing message when loading profiles fails', () async {
      final profileService = _FakeProfileService(
            () async => throw const NetworkException(NetworkFailureType.network),
      );
      final controller = await _loadedControllerWith(profileService);

      await controller.loadProfiles();

      expect(controller.profiles, isEmpty);
      expect(
        controller.profilesError,
        'Could not reach the gateway. Check your connection and try again.',
      );
      expect(controller.isLoadingProfiles, isFalse);
    });

    test('does not affect the configuration when profiles fail', () async {
      final profileService = _FakeProfileService(
            () async => throw const NetworkException(NetworkFailureType.timeout),
      );
      final controller = await _loadedControllerWith(profileService);

      await controller.loadProfiles();

      expect(controller.config?.baudRate, 250000);
      expect(controller.loadError, isNull);
    });

    test('loads again after a failure', () async {
      var attempts = 0;
      final profileService = _FakeProfileService(() async {
        attempts++;
        if (attempts == 1) {
          throw const NetworkException(NetworkFailureType.network);
        }
        return _profiles;
      });
      final controller = await _loadedControllerWith(profileService);

      await controller.loadProfiles();
      await controller.loadProfiles();

      expect(controller.profilesError, isNull);
      expect(controller.profiles, hasLength(2));
      expect(profileService.calls, 2);
    });

    test('does not load again once the profiles are loaded', () async {
      final profileService = _FakeProfileService();
      final controller = await _loadedControllerWith(profileService);

      await controller.loadProfiles();
      await controller.loadProfiles();

      expect(profileService.calls, 1);
    });

    test('ignores a second request while profiles are loading', () async {
      final completer = Completer<List<CanProfile>>();
      final profileService = _FakeProfileService(() => completer.future);
      final controller = await _loadedControllerWith(profileService);

      final first = controller.loadProfiles();
      await controller.loadProfiles();
      completer.complete(_profiles);
      await first;

      expect(profileService.calls, 1);
      expect(controller.profiles, hasLength(2));
    });

    test('keeps the profiles when only the CAN port changes', () async {
      final profileService = _FakeProfileService();
      final controller = await _loadedControllerWith(profileService);
      await controller.loadProfiles();

      await controller.setTarget(gateway: _gateway, canPort: _can1);
      await controller.loadProfiles();

      expect(controller.profiles, hasLength(2));
      expect(profileService.calls, 1);
    });

    test('forgets the profiles when the gateway changes', () async {
      final profileService = _FakeProfileService();
      final controller = await _loadedControllerWith(profileService);
      await controller.loadProfiles();

      await controller.setTarget(gateway: _otherGateway, canPort: _can0);

      expect(controller.profiles, isEmpty);

      await controller.loadProfiles();

      expect(profileService.calls, 2);
    });

    test('ignores a late profile response for a previous gateway', () async {
      final completer = Completer<List<CanProfile>>();
      final profileService = _FakeProfileService(() => completer.future);
      final controller = await _loadedControllerWith(profileService);

      final load = controller.loadProfiles();
      await controller.setTarget(gateway: _otherGateway, canPort: _can0);
      completer.complete(_profiles);
      await load;

      expect(controller.profiles, isEmpty);
      expect(controller.isLoadingProfiles, isFalse);
    });

    test('notifies listeners when loading profiles starts and finishes',
            () async {
          final controller = await _loadedControllerWith(_FakeProfileService());
          var notifications = 0;
          controller.addListener(() => notifications++);

          await controller.loadProfiles();

          expect(notifications, 2);
        });
  });
  group('save failure messages', () {
    test('explains that the selected profile does not exist', () async {
      final service = _FakeService(
        onUpdate: (_, _) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 404,
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(const CanConfigUpdate(activeProfile: 'missing'));

      expect(
        controller.saveError,
        'The selected profile does not exist on the gateway.',
      );
    });

    test('keeps the general message for a 404 without a profile', () async {
      final service = _FakeService(
        onUpdate: (_, _) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 404,
        ),
      );
      final controller = await _loadedController(service);

      await controller.save(const CanConfigUpdate(discoveryMode: true));

      expect(
        controller.saveError,
        'The gateway returned an error (status 404).',
      );
    });

    test('keeps the general message for other errors with a profile',
            () async {
          final service = _FakeService(
            onUpdate: (_, _) async => throw const NetworkException(
              NetworkFailureType.badStatus,
              statusCode: 400,
            ),
          );
          final controller = await _loadedController(service);

          await controller.save(const CanConfigUpdate(activeProfile: 'custom'));

          expect(
            controller.saveError,
            'The gateway returned an error (status 400).',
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

      expect(controller.config?.baudRate, 500000);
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

      expect(controller.config?.baudRate, 250000);
      expect(controller.loadError, isNull);
    });

    test('does nothing without a target', () async {
      final service = _FakeService();
      final controller = CanConfigController(service: service);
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
      final completer = Completer<CanReaderConfig>();
      final service = _FakeService(onUpdate: (_, _) => completer.future);
      final controller = await _loadedController(service);

      final saving = controller.save(const CanConfigUpdate(enabled: false));
      await controller.refresh();
      completer.complete(_updated);
      await saving;

      expect(service.fetchCalls, 1);
    });

    test('ignores a late refresh for a previous port', () async {
      final completer = Completer<CanReaderConfig>();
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
          return Future.value(const CanReaderConfig(activeProfile: 'second'));
        },
      );
      final controller = await _loadedController(service);

      final refreshing = controller.refresh();
      await controller.setTarget(gateway: _gateway, canPort: _can1);
      completer.complete(const CanReaderConfig(activeProfile: 'first'));
      await refreshing;

      expect(controller.config?.activeProfile, 'second');
    });

    test('ignores a late refresh after the configuration was saved',
            () async {
          final completer = Completer<CanReaderConfig>();
          var fetches = 0;
          final service = _FakeService(
            onFetch: (_) {
              fetches++;
              return fetches == 1 ? Future.value(_initial) : completer.future;
            },
          );
          final controller = await _loadedController(service);

          final refreshing = controller.refresh();
          await controller.save(const CanConfigUpdate(baudRate: 500000));
          completer.complete(const CanReaderConfig(activeProfile: 'old'));
          await refreshing;

          expect(controller.config?.baudRate, 500000);
        });

    test('notifies listeners once when the new configuration arrives',
            () async {
          final controller = await _loadedController(_FakeService());
          var notifications = 0;
          controller.addListener(() => notifications++);

          await controller.refresh();

          expect(notifications, 1);
        });
  });

}