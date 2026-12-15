import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/profile_service.dart';
import 'package:mobile_companion_app/features/settings/widgets/can_config_section.dart';

typedef _Handler = Future<CanReaderConfig> Function(
  String host,
  int port,
  String canPort,
);

class _FakeCanConfigService extends CanConfigService {
  _FakeCanConfigService(this._handler, {this.onUpdate});

  final _Handler _handler;
  final Future<CanReaderConfig> Function(CanConfigUpdate update)? onUpdate;
  int calls = 0;
  int updateCalls = 0;
  final List<Map<String, Object>> sentUpdates = [];

  @override
  Future<CanReaderConfig> fetchReaderConfig({
    required String host,
    required int port,
    required String canPort,
  }) {
    calls++;
    return _handler(host, port, canPort);
  }

  @override
  Future<CanReaderConfig> updateReaderConfig({
    required String host,
    required int port,
    required String canPort,
    required CanConfigUpdate update,
  }) {
    updateCalls++;
    sentUpdates.add(update.toJson());
    return onUpdate!(update);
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

const _profiles = [
  CanProfile(name: 'j1939-default'),
  CanProfile(name: 'custom.json'),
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

Future<void> _pump(
  WidgetTester tester, {
  required GatewayInfo? gateway,
  required CanPort? canPort,
  required CanConfigService service,
  ProfileService? profileService,
  Listenable? refreshSignal,
}) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CanConfigSection(
            gateway: gateway,
            canPort: canPort,
            service: service,
            profileService: profileService,
            initiallyExpanded: true,
            refreshSignal: refreshSignal,
          ),
        ),
      ),
    ),
  );
}

Future<void> _saveAndConfirm(WidgetTester tester) async {
  await tester.tap(find.text('Save CAN settings'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save').last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('asks to connect when there is no active gateway', (
    tester,
  ) async {
    final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

    await _pump(tester, gateway: null, canPort: null, service: service);

    expect(
      find.text('Connect to a gateway to see its CAN configuration.'),
      findsOneWidget,
    );
    expect(service.calls, 0);
  });

  testWidgets('asks to select a CAN port when none is selected', (
    tester,
  ) async {
    final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

    await _pump(tester, gateway: _gateway, canPort: null, service: service);

    expect(
      find.text(
        'Select a CAN port on the Live Dashboard to see its configuration.',
      ),
      findsOneWidget,
    );
    expect(service.calls, 0);
  });

  testWidgets('shows loading while the configuration is fetched', (
    tester,
  ) async {
    final completer = Completer<CanReaderConfig>();
    final service = _FakeCanConfigService((_, _, _) => completer.future);

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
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

  testWidgets('shows a dash for values the gateway does not return', (
    tester,
  ) async {
    final service = _FakeCanConfigService(
      (_, _, _) async => const CanReaderConfig(),
    );

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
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

  testWidgets('requests the configuration of the selected port', (
    tester,
  ) async {
    final requests = <String>[];
    final service = _FakeCanConfigService((host, port, canPort) async {
      requests.add('$host:$port/$canPort');
      return _fullConfig;
    });

    await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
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

  group('editing', () {
    const savedConfig = CanReaderConfig(
      enabled: true,
      termination: true,
      transceiverPower: true,
      baudRate: 250000,
      activeProfile: 'j1939-default',
      discoveryMode: true,
      sideEffects: ['reader restarted: baud rate changed'],
    );

    Finder discoverySwitch() =>
        find.widgetWithText(SwitchListTile, 'Discovery mode');
    Finder profileDropdown() => find.byType(DropdownButtonFormField<String>);

    Future<_FakeCanConfigService> openForm(
      WidgetTester tester, {
      Future<CanReaderConfig> Function(CanConfigUpdate update)? onUpdate,
      _FakeProfileService? profileService,
    }) async {
      final service = _FakeCanConfigService(
        (_, _, _) async => _fullConfig,
        onUpdate: onUpdate ?? (_) async => savedConfig,
      );
      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        profileService: profileService ?? _FakeProfileService(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit configuration'));
      await tester.pumpAndSettle();
      return service;
    }

    Future<void> chooseCustomProfile(WidgetTester tester) async {
      await tester.tap(profileDropdown());
      await tester.pumpAndSettle();
      await tester.tap(find.text('custom.json').last);
      await tester.pumpAndSettle();
    }

    testWidgets('offers editing once the configuration is loaded', (
      tester,
    ) async {
      final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

      await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Edit configuration'), findsOneWidget);
    });

    testWidgets('does not offer editing when loading failed', (tester) async {
      final service = _FakeCanConfigService(
        (_, _, _) async =>
            throw const NetworkException(NetworkFailureType.network),
      );

      await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Edit configuration'), findsNothing);
    });

    testWidgets('shows the form when Edit configuration is tapped', (
      tester,
    ) async {
      await openForm(tester);

      expect(find.text('Save CAN settings'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Edit configuration'), findsNothing);
    });

    testWidgets('returns to the values without saving on Cancel', (
      tester,
    ) async {
      final service = await openForm(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Edit configuration'), findsOneWidget);
      expect(find.text('Save CAN settings'), findsNothing);
      expect(service.updateCalls, 0);
    });

    testWidgets('asks for confirmation before sending anything', (
      tester,
    ) async {
      final service = await openForm(tester);

      await tester.tap(discoverySwitch());
      await tester.pump();
      await tester.tap(find.text('Save CAN settings'));
      await tester.pumpAndSettle();

      expect(find.text('Save CAN settings?'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(service.updateCalls, 0);
    });

    testWidgets('sends nothing when the confirmation is cancelled', (
      tester,
    ) async {
      final service = await openForm(tester);

      await tester.tap(discoverySwitch());
      await tester.pump();
      await tester.tap(find.text('Save CAN settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(service.updateCalls, 0);
      expect(find.text('Save CAN settings?'), findsNothing);
      expect(find.text('Save CAN settings'), findsOneWidget);
      expect(find.text('Configuration saved.'), findsNothing);
    });

    testWidgets('sends the change and shows the saved configuration', (
      tester,
    ) async {
      final service = await openForm(tester);

      await tester.tap(discoverySwitch());
      await tester.pump();
      await _saveAndConfirm(tester);
      await tester.pumpAndSettle();

      expect(service.sentUpdates, [
        {'discoveryMode': true},
      ]);
      expect(find.text('Configuration saved.'), findsOneWidget);
      expect(find.text('Edit configuration'), findsOneWidget);
      expect(find.text('On'), findsNWidgets(3));
    });

    testWidgets('shows success only after the gateway confirms', (
      tester,
    ) async {
      final completer = Completer<CanReaderConfig>();
      await openForm(tester, onUpdate: (_) => completer.future);

      await tester.tap(discoverySwitch());
      await tester.pump();
      await _saveAndConfirm(tester);

      expect(find.text('Saving...'), findsOneWidget);
      expect(find.text('Configuration saved.'), findsNothing);

      completer.complete(savedConfig);
      await tester.pumpAndSettle();

      expect(find.text('Configuration saved.'), findsOneWidget);
    });

    testWidgets('shows the side effects reported by the gateway', (
      tester,
    ) async {
      await openForm(tester);

      await tester.tap(discoverySwitch());
      await tester.pump();
      await _saveAndConfirm(tester);
      await tester.pumpAndSettle();

      expect(find.text('reader restarted: baud rate changed'), findsOneWidget);
    });

    testWidgets('keeps the form and shows an error when saving fails', (
      tester,
    ) async {
      await openForm(
        tester,
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 400,
        ),
      );

      await tester.tap(discoverySwitch());
      await tester.pump();
      await _saveAndConfirm(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('The gateway returned an error (status 400).'),
        findsOneWidget,
      );
      expect(find.text('Configuration saved.'), findsNothing);
      expect(find.text('Save CAN settings'), findsOneWidget);
    });

    testWidgets('closes the form when the CAN port changes', (tester) async {
      final service = await openForm(tester);

      await _pump(tester, gateway: _gateway, canPort: _can1, service: service);
      await tester.pumpAndSettle();

      expect(find.text('Save CAN settings'), findsNothing);
      expect(find.text('Edit configuration'), findsOneWidget);
    });

    testWidgets('does not load profiles before editing starts', (tester) async {
      final profileService = _FakeProfileService();
      final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        profileService: profileService,
      );
      await tester.pumpAndSettle();

      expect(profileService.calls, 0);
    });

    testWidgets('loads the profiles when editing starts', (tester) async {
      final profileService = _FakeProfileService();

      await openForm(tester, profileService: profileService);

      expect(profileService.calls, 1);
      expect(profileDropdown(), findsOneWidget);
    });

    testWidgets('saves the chosen profile', (tester) async {
      final service = await openForm(tester);

      await chooseCustomProfile(tester);
      await _saveAndConfirm(tester);
      await tester.pumpAndSettle();

      expect(service.sentUpdates, [
        {'activeProfile': 'custom.json'},
      ]);
      expect(find.text('Configuration saved.'), findsOneWidget);
    });

    testWidgets('shows an error when profiles cannot be loaded', (
      tester,
    ) async {
      await openForm(
        tester,
        profileService: _FakeProfileService(
          () async => throw const NetworkException(NetworkFailureType.timeout),
        ),
      );

      expect(
        find.text('The gateway did not respond in time. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Reload profiles'), findsOneWidget);
      expect(profileDropdown(), findsNothing);
    });

    testWidgets('reloads the profiles on request', (tester) async {
      var attempts = 0;
      final profileService = _FakeProfileService(() async {
        attempts++;
        if (attempts == 1) {
          throw const NetworkException(NetworkFailureType.network);
        }
        return _profiles;
      });
      await openForm(tester, profileService: profileService);

      await tester.tap(find.text('Reload profiles'));
      await tester.pumpAndSettle();

      expect(profileService.calls, 2);
      expect(profileDropdown(), findsOneWidget);
      expect(find.text('Reload profiles'), findsNothing);
    });

    testWidgets('explains when the chosen profile no longer exists', (
      tester,
    ) async {
      await openForm(
        tester,
        onUpdate: (_) async => throw const NetworkException(
          NetworkFailureType.badStatus,
          statusCode: 404,
        ),
      );

      await chooseCustomProfile(tester);
      await _saveAndConfirm(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('The selected profile does not exist on the gateway.'),
        findsOneWidget,
      );
      expect(find.text('Save CAN settings'), findsOneWidget);
    });
  });

  group('refreshing', () {
    const fasterConfig = CanReaderConfig(
      enabled: true,
      termination: true,
      transceiverPower: true,
      baudRate: 500000,
      activeProfile: 'j1939-default',
      discoveryMode: false,
    );

    testWidgets('refreshes the values when the refresh signal fires', (
      tester,
    ) async {
      final signal = _Signal();
      var fetches = 0;
      final service = _FakeCanConfigService((_, _, _) async {
        fetches++;
        return fetches == 1 ? _fullConfig : fasterConfig;
      });

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();
      expect(find.text('250 kbit/s'), findsOneWidget);

      signal.tick();
      await tester.pumpAndSettle();

      expect(find.text('500 kbit/s'), findsOneWidget);
      expect(find.text('250 kbit/s'), findsNothing);
    });

    testWidgets('keeps the values visible while refreshing', (tester) async {
      final signal = _Signal();
      final completer = Completer<CanReaderConfig>();
      var fetches = 0;
      final service = _FakeCanConfigService((_, _, _) {
        fetches++;
        return fetches == 1 ? Future.value(_fullConfig) : completer.future;
      });

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();

      signal.tick();
      await tester.pump();

      expect(find.text('Loading CAN configuration...'), findsNothing);
      expect(find.text('250 kbit/s'), findsOneWidget);

      completer.complete(_fullConfig);
      await tester.pumpAndSettle();
    });

    testWidgets('keeps the old values when a refresh fails', (tester) async {
      final signal = _Signal();
      var fetches = 0;
      final service = _FakeCanConfigService((_, _, _) async {
        fetches++;
        if (fetches == 1) {
          return _fullConfig;
        }
        throw const NetworkException(NetworkFailureType.network);
      });

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();

      signal.tick();
      await tester.pumpAndSettle();

      expect(find.text('250 kbit/s'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('does not refresh while the form is open', (tester) async {
      final signal = _Signal();
      final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        profileService: _FakeProfileService(),
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit configuration'));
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
      final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Readers / CAN ports'));
      await tester.pumpAndSettle();
      signal.tick();
      await tester.pump();
      expect(service.calls, 1);

      await tester.tap(find.text('Readers / CAN ports'));
      await tester.pumpAndSettle();
      expect(service.calls, 2);
    });

    testWidgets('loads the configuration again when Refresh is tapped', (
      tester,
    ) async {
      var fetches = 0;
      final service = _FakeCanConfigService((_, _, _) async {
        fetches++;
        return fetches == 1 ? _fullConfig : fasterConfig;
      });

      await _pump(tester, gateway: _gateway, canPort: _can0, service: service);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      expect(service.calls, 2);
      expect(find.text('500 kbit/s'), findsOneWidget);
    });

    testWidgets('stops refreshing once it is removed', (tester) async {
      final signal = _Signal();
      final service = _FakeCanConfigService((_, _, _) async => _fullConfig);

      await _pump(
        tester,
        gateway: _gateway,
        canPort: _can0,
        service: service,
        refreshSignal: signal,
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      signal.tick();
      await tester.pump();

      expect(service.calls, 1);
    });
  });
}
