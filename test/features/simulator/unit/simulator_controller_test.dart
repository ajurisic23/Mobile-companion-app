import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:mobile_companion_app/features/simulator/models/simulator_status.dart';
import 'package:mobile_companion_app/features/simulator/services/simulator_service.dart';
import 'package:mobile_companion_app/features/simulator/state/simulator_controller.dart';

const _gateway = GatewayInfo(
  name: 'Test gateway',
  host: '192.168.0.100',
  port: 10000,
);

const _timeout = NetworkException(NetworkFailureType.timeout);

const _notFound = NetworkException(
  NetworkFailureType.badStatus,
  statusCode: 404,
);

class _FakeSimulatorService extends SimulatorService {
  bool isOn = false;
  int fetchCalls = 0;
  Object? fetchError;
  Object? updateError;

  @override
  Future<SimulatorStatus> fetchStatus({
    required String host,
    required int port,
  }) async {
    fetchCalls++;
    final error = fetchError;
    if (error != null) throw error;
    return SimulatorStatus(
      enabled: isOn,
      running: isOn,
      scenario: 'truck',
      port: 'can0',
    );
  }

  @override
  Future<void> updateEnabled({
    required String host,
    required int port,
    required bool enabled,
  }) async {
    final error = updateError;
    if (error != null) throw error;
    isOn = enabled;
  }
}

void main() {
  late ActiveGatewayController gatewayController;
  late _FakeSimulatorService service;

  setUp(() {
    gatewayController = ActiveGatewayController();
    service = _FakeSimulatorService();
  });

  SimulatorController createController() {
    final controller = SimulatorController(
      gatewayController: gatewayController,
      service: service,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  group('SimulatorController', () {
    test('does not call the service without a gateway', () async {
      final controller = createController();

      await controller.refresh();

      expect(service.fetchCalls, 0);
      expect(controller.status, isNull);
    });

    test('loads the status of the active gateway', () async {
      service.isOn = true;
      gatewayController.selectGateway(_gateway);
      final controller = createController();

      await controller.refresh();

      expect(controller.isRunning, isTrue);
      expect(controller.status?.scenario, 'truck');
    });

    test('starts and stops the simulation', () async {
      gatewayController.selectGateway(_gateway);
      final controller = createController();

      await controller.setEnabled(true);
      expect(controller.isRunning, isTrue);

      await controller.setEnabled(false);
      expect(controller.isRunning, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('shows an error when the simulation cannot start', () async {
      service.updateError = _timeout;
      gatewayController.selectGateway(_gateway);
      final controller = createController();

      await controller.setEnabled(true);

      expect(
        controller.errorMessage,
        startsWith('Could not start the simulation.'),
      );
      expect(controller.isRunning, isFalse);
      expect(controller.isBusy, isFalse);
    });

    test('recognizes a gateway without simulator support', () async {
      service.fetchError = _notFound;
      gatewayController.selectGateway(_gateway);
      final controller = createController();

      await controller.refresh();

      expect(controller.isSupported, isFalse);
    });

    test('keeps the last status after a temporary failure', () async {
      service.isOn = true;
      gatewayController.selectGateway(_gateway);
      final controller = createController();
      await controller.refresh();

      service.fetchError = _timeout;
      await controller.refresh();

      expect(controller.isRunning, isTrue);
    });

    test('clears the status when the gateway is removed', () async {
      service.isOn = true;
      gatewayController.selectGateway(_gateway);
      final controller = createController();
      await controller.refresh();

      gatewayController.clear();

      expect(controller.status, isNull);
      expect(controller.isRunning, isFalse);
    });
  });
}