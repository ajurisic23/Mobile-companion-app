import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mobile_companion_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:mobile_companion_app/features/can/state/live_can_controller.dart';
import 'package:mobile_companion_app/features/can/state/live_signal_store.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/gateway/services/can_ports_service.dart';
import 'package:mobile_companion_app/features/gateway/services/gateway_websocket_service.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_websocket_status.dart';
import 'package:mobile_companion_app/features/gateway/services/gateway_websocket_status_service.dart';

const _gateway = GatewayInfo(
  name: 'Address 1',
  host: '192.168.0.100',
  port: 10000,
);

const _otherGateway = GatewayInfo(
  name: 'Address 2',
  host: '192.168.0.101',
  port: 8080,
);

const _can0 = CanPort(name: 'can0', halName: 'CAN1', enabled: true);

const _can1 = CanPort(name: 'can1', halName: 'CAN2', enabled: true);

class _FakeCanPortsService extends CanPortsService {
  final List<String> calls = [];

  @override
  Future<List<CanPort>> fetchPorts({
    required String host,
    required int port,
  }) async {
    calls.add('$host:$port');
    return [_can0, _can1];
  }
}

class _FakeWebSocketService extends GatewayWebSocketService {
  final List<String> connectionCalls = [];

  int disconnectCalls = 0;

  bool shouldFail = false;

  Completer<void>? connectionCompleter;

  void Function(String message)? _onMessage;

  GatewayWebSocketStatus _fakeStatus = GatewayWebSocketStatus.disconnected;

  @override
  GatewayWebSocketStatus get status => _fakeStatus;

  @override
  bool get isConnected => _fakeStatus == GatewayWebSocketStatus.connected;

  @override
  Future<void> connect({
    required String host,
    required int port,
    required String canPort,
    required void Function(String message) onMessage,
  }) async {
    connectionCalls.add('$host:$port/$canPort');

    _fakeStatus = GatewayWebSocketStatus.connecting;

    if (connectionCompleter != null) {
      await connectionCompleter!.future;
    }

    if (shouldFail) {
      _fakeStatus = GatewayWebSocketStatus.error;
      throw Exception('Connection failed');
    }

    _onMessage = onMessage;

    _fakeStatus = GatewayWebSocketStatus.connected;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;

    _onMessage = null;

    _fakeStatus = GatewayWebSocketStatus.disconnected;
  }

  void emit(String message) {
    _onMessage?.call(message);
  }
}

class _FakeStatusWebSocketService extends GatewayStatusWebSocketService {
  GatewayStatusConnectionState _fakeState =
      GatewayStatusConnectionState.disconnected;

  int disconnectCalls = 0;

  void Function(GatewayStatusMessage status)? _onStatus;
  void Function(Object error)? _onError;
  void Function()? _onDisconnected;
  void Function()? _onConnected;
  void Function(int attempt, Duration nextDelay)? _onReconnecting;

  @override
  GatewayStatusConnectionState get connectionState => _fakeState;

  @override
  bool get isConnected => _fakeState == GatewayStatusConnectionState.connected;

  @override
  Future<void> connect({
    required String host,
    required int port,
    required void Function(GatewayStatusMessage status) onStatus,
    void Function(Object error)? onError,
    void Function()? onDisconnected,
    void Function()? onConnected,
    void Function(int attempt, Duration nextDelay)? onReconnecting,
  }) async {
    _onStatus = onStatus;
    _onError = onError;
    _onDisconnected = onDisconnected;
    _onConnected = onConnected;
    _onReconnecting = onReconnecting;

    _fakeState = GatewayStatusConnectionState.connected;
    onConnected?.call();
    onStatus(GatewayStatusMessage.fromJson({'type': 'status', 'status': 'ok'}));
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    _fakeState = GatewayStatusConnectionState.disconnected;
  }

  void emitDisconnected() {
    _fakeState = GatewayStatusConnectionState.disconnected;
    _onDisconnected?.call();
  }

  void emitReconnecting({
    int attempt = 1,
    Duration nextDelay = const Duration(seconds: 1),
  }) {
    _fakeState = GatewayStatusConnectionState.reconnecting;
    _onReconnecting?.call(attempt, nextDelay);
  }

  void emitConnected() {
    _fakeState = GatewayStatusConnectionState.connected;
    _onConnected?.call();
  }

  void emitStatus(String status) {
    _fakeState = GatewayStatusConnectionState.connected;
    _onStatus?.call(
      GatewayStatusMessage.fromJson({'type': 'status', 'status': status}),
    );
  }
}

const _rawCanMessage = '''
{
  "type": "parsed",
  "port": "can1",
  "timestamp": 1795472175760,
  "messages": [
    {
      "id": 217056256,
      "category": "known",
      "group": "ELECTRONIC ENGINE CONTROLLER 1",
      "timestamp": 1795472174565,
      "variables": [
        {
          "name": "Engine speed",
          "tag": "engine_speed",
          "type": "WORD",
          "value": 1200,
          "unit": "rpm"
        }
      ]
    }
  ]
}
''';

Widget _wrap(
    ActiveGatewayController controller,
    CanPortsService service, {
      _FakeWebSocketService? webSocketService,
      _FakeStatusWebSocketService? statusWebSocketService,
      DateTime Function()? now,
    }) {
  final socketService = webSocketService ?? _FakeWebSocketService();
  final statusService = statusWebSocketService ?? _FakeStatusWebSocketService();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ActiveGatewayController>.value(value: controller),

      ChangeNotifierProvider<LiveSignalStore>(
        create: (_) => LiveSignalStore(now: now),
      ),

      ChangeNotifierProvider<LiveCanController>(
        create: (context) => LiveCanController(
          webSocketService: socketService,
          signalStore: context.read<LiveSignalStore>(),
        ),
      ),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: DashboardScreen(
          canPortsService: service,
          statusWebSocketService: statusService,
          now: now,
        ),
      ),
    ),
  );
}

Future<void> _selectPort(WidgetTester tester, String portLabel) async {
  await tester.tap(find.text(portLabel));

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  testWidgets('asks to connect without a gateway', (tester) async {
    await tester.pumpWidget(
      _wrap(ActiveGatewayController(), _FakeCanPortsService()),
    );

    expect(
      find.text('Connect to a gateway to see its CAN ports.'),
      findsOneWidget,
    );

    expect(find.text('Select a gateway'), findsOneWidget);

    expect(find.text('Active'), findsNothing);

    expect(find.text('Stale data:'), findsNothing);
    expect(find.textContaining('Last updated:'), findsNothing);
  });

  testWidgets('shows the ports of the active gateway', (tester) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final service = _FakeCanPortsService();

    await tester.pumpWidget(_wrap(controller, service));

    await tester.pumpAndSettle();

    expect(service.calls, ['192.168.0.100:10000']);

    expect(find.text('2 ports'), findsOneWidget);
  });

  testWidgets('hides gateway address and preserves WebSocket status', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    await tester.pumpWidget(_wrap(controller, _FakeCanPortsService()));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('192.168.0.100'), findsNothing);
    expect(find.text('WebSocket status:'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('loads the ports when a gateway becomes active', (tester) async {
    final controller = ActiveGatewayController();

    final service = _FakeCanPortsService();

    await tester.pumpWidget(_wrap(controller, service));

    controller.selectGateway(_gateway);

    await tester.pumpAndSettle();

    expect(service.calls, ['192.168.0.100:10000']);

    expect(find.text('2 ports'), findsOneWidget);
  });

  testWidgets('selecting a port stores it in the controller', (tester) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    await tester.pumpWidget(_wrap(controller, _FakeCanPortsService()));

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    expect(controller.port, _can1);
  });

  testWidgets('changing the gateway clears the port and loads new ports', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final service = _FakeCanPortsService();

    await tester.pumpWidget(_wrap(controller, service));

    await tester.pumpAndSettle();

    controller.selectPort(_can0);

    await tester.pump();
    await tester.pump();

    controller.selectGateway(_otherGateway);

    await tester.pumpAndSettle();

    expect(controller.port, isNull);

    expect(service.calls, ['192.168.0.100:10000', '192.168.0.101:8080']);

    expect(find.text('Select a CAN port'), findsWidgets);
  });

  testWidgets('shows port selection state when no port is selected', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    await tester.pumpWidget(_wrap(controller, _FakeCanPortsService()));

    await tester.pumpAndSettle();

    expect(
      find.text('Choose a CAN port to start receiving live data.'),
      findsOneWidget,
    );

    expect(find.byType(SegmentedButton<String>), findsNothing);
  });

  testWidgets('automatically connects when a CAN port is selected', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    expect(socketService.connectionCalls, ['192.168.0.100:10000/can1']);

    expect(socketService.isConnected, isTrue);

    expect(find.text('Start live CAN'), findsNothing);
  });

  testWidgets('shows loading state while connecting', (tester) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService()
      ..connectionCompleter = Completer<void>();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    expect(find.text('Connecting...'), findsOneWidget);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    socketService.connectionCompleter!.complete();

    await tester.pump();
    await tester.pump();

    expect(find.text('Connecting...'), findsNothing);

    expect(find.text('Waiting for CAN signals...'), findsOneWidget);
  });

  testWidgets('shows waiting state after successful connection', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    expect(find.text('Waiting for CAN signals...'), findsOneWidget);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    expect(find.byType(SegmentedButton<String>), findsNothing);

    expect(find.text('Stale data:'), findsNothing);
    expect(find.textContaining('Last updated:'), findsNothing);
  });

  testWidgets('shows an error when the CAN connection fails', (tester) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService()..shouldFail = true;

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    expect(find.text('Connection failed'), findsOneWidget);

    expect(
      find.text('Unable to connect to the selected CAN port.'),
      findsOneWidget,
    );

    expect(find.byType(SegmentedButton<String>), findsNothing);

    expect(socketService.isConnected, isFalse);
  });

  testWidgets('automatically displays received CAN signals', (tester) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    socketService.emit(_rawCanMessage);

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Waiting for CAN signals...'), findsNothing);

    expect(find.text('Engine speed'), findsOneWidget);

    expect(find.textContaining('1200'), findsOneWidget);

    expect(find.byType(SegmentedButton<String>), findsOneWidget);

    expect(find.text('Stale data:'), findsNothing);
    expect(find.textContaining('Last updated:'), findsNothing);

    expect(find.text('Live'), findsNothing);
    expect(find.textContaining('Updated:'), findsNothing);
  });

  testWidgets('changing the CAN port reconnects and clears old signals', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    socketService.emit(_rawCanMessage);

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Engine speed'), findsOneWidget);

    final previousDisconnectCalls = socketService.disconnectCalls;

    await _selectPort(tester, 'can0 (CAN1)');

    expect(controller.port, _can0);

    expect(socketService.connectionCalls, [
      '192.168.0.100:10000/can1',
      '192.168.0.100:10000/can0',
    ]);

    expect(socketService.disconnectCalls, greaterThan(previousDisconnectCalls));

    expect(find.text('Engine speed'), findsNothing);

    expect(find.text('Waiting for CAN signals...'), findsOneWidget);
  });

  testWidgets('switching visualization does not reconnect the CAN port', (
      tester,
      ) async {
    final controller = ActiveGatewayController()..selectGateway(_gateway);

    final socketService = _FakeWebSocketService();

    await tester.pumpWidget(
      _wrap(
        controller,
        _FakeCanPortsService(),
        webSocketService: socketService,
      ),
    );

    await tester.pumpAndSettle();

    await _selectPort(tester, 'can1 (CAN2)');

    socketService.emit(_rawCanMessage);

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    final previousDisconnectCalls = socketService.disconnectCalls;

    await tester.tap(find.byIcon(Icons.view_list));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();

    expect(socketService.connectionCalls, ['192.168.0.100:10000/can1']);

    expect(socketService.disconnectCalls, previousDisconnectCalls);

    expect(socketService.isConnected, isTrue);

    expect(find.text('Engine speed'), findsOneWidget);
  });

  testWidgets(
    'shows stale warning when all signals become stale and clears it on new data',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 0.8;

      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = ActiveGatewayController()..selectGateway(_gateway);
      final socketService = _FakeWebSocketService();

      var now = DateTime(2026, 12, 17, 10, 30);

      await tester.pumpWidget(
        _wrap(
          controller,
          _FakeCanPortsService(),
          webSocketService: socketService,
          now: () => now,
        ),
      );

      await tester.pumpAndSettle();
      await _selectPort(tester, 'can1 (CAN2)');

      socketService.emit(_rawCanMessage);

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Stale data:'), findsNothing);

      now = now.add(const Duration(seconds: 6));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.text('Stale data:'), findsOneWidget);
      expect(find.text('Last updated: 17.12.2026 10:30'), findsOneWidget);

      expect(find.text('WebSocket status:'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      for (final icon in [Icons.view_list, Icons.speed, Icons.grid_view]) {
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();

        expect(find.text('Stale data:'), findsOneWidget);
        expect(find.text('Last updated: 17.12.2026 10:30'), findsOneWidget);
      }

      socketService.emit(_rawCanMessage);

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Stale data:'), findsNothing);
      expect(find.textContaining('Last updated:'), findsNothing);
      expect(find.text('Active'), findsOneWidget);

      now = now.add(const Duration(seconds: 6));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.text('Stale data:'), findsOneWidget);

      await _selectPort(tester, 'can0 (CAN1)');

      expect(find.text('Stale data:'), findsNothing);
      expect(find.textContaining('Last updated:'), findsNothing);
      expect(find.text('Waiting for CAN signals...'), findsOneWidget);
    },
  );

  testWidgets(
    'shows latest update time only when all received signals are stale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 0.8;

      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = ActiveGatewayController()..selectGateway(_gateway);
      final socketService = _FakeWebSocketService();

      var now = DateTime(2026, 12, 17, 10, 30, 58);

      final secondMessage = _rawCanMessage
          .replaceAll('Engine speed', 'Coolant temperature')
          .replaceAll('engine_speed', 'coolant_temperature')
          .replaceAll('1200', '85')
          .replaceAll('rpm', 'C');

      await tester.pumpWidget(
        _wrap(
          controller,
          _FakeCanPortsService(),
          webSocketService: socketService,
          now: () => now,
        ),
      );

      await tester.pumpAndSettle();
      await _selectPort(tester, 'can1 (CAN2)');

      socketService.emit(_rawCanMessage);

      await tester.pump();
      await tester.pumpAndSettle();

      now = now.add(const Duration(seconds: 3));

      socketService.emit(secondMessage);

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('Coolant temperature'), findsOneWidget);
      expect(find.text('Stale data:'), findsNothing);

      now = now.add(const Duration(seconds: 3));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.text('Stale data:'), findsNothing);
      expect(find.textContaining('Last updated:'), findsNothing);

      now = now.add(const Duration(seconds: 3));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.text('Stale data:'), findsOneWidget);
      expect(find.text('Last updated: 17.12.2026 10:31'), findsOneWidget);

      controller.selectGateway(_otherGateway);

      await tester.pumpAndSettle();

      expect(find.text('Stale data:'), findsNothing);
      expect(find.textContaining('Last updated:'), findsNothing);
      expect(controller.port, isNull);
    },
  );

  testWidgets(
    'transitions from Disconnected to Reconnecting and recovers to Active',
        (tester) async {
      final controller = ActiveGatewayController()..selectGateway(_gateway);
      final statusWs = _FakeStatusWebSocketService();

      await tester.pumpWidget(
        _wrap(
          controller,
          _FakeCanPortsService(),
          statusWebSocketService: statusWs,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active'), findsOneWidget);

      statusWs.emitDisconnected();
      await tester.pump();
      expect(find.text('Disconnected'), findsOneWidget);

      statusWs.emitReconnecting(
        attempt: 1,
        nextDelay: const Duration(seconds: 1),
      );
      await tester.pump();
      expect(find.text('Reconnecting...'), findsOneWidget);

      statusWs.emitConnected();
      await tester.pump();
      expect(find.text('Active'), findsOneWidget);
    },
  );

  testWidgets(
    'disconnects status websocket when gateway changes while reconnecting',
        (tester) async {
      final controller = ActiveGatewayController()..selectGateway(_gateway);
      final statusWs = _FakeStatusWebSocketService();

      await tester.pumpWidget(
        _wrap(
          controller,
          _FakeCanPortsService(),
          statusWebSocketService: statusWs,
        ),
      );
      await tester.pumpAndSettle();

      statusWs.emitReconnecting(
        attempt: 2,
        nextDelay: const Duration(seconds: 2),
      );
      await tester.pump();
      expect(find.text('Reconnecting...'), findsOneWidget);

      final previousDisconnectCalls = statusWs.disconnectCalls;

      controller.selectGateway(_otherGateway);
      await tester.pumpAndSettle();

      expect(statusWs.disconnectCalls, greaterThan(previousDisconnectCalls));
      expect(find.text('Active'), findsOneWidget);
    },
  );
}
