import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/core/network/network_failure_message.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:mobile_companion_app/features/simulator/models/simulator_status.dart';
import 'package:mobile_companion_app/features/simulator/services/simulator_service.dart';

class SimulatorController extends ChangeNotifier {
  SimulatorController({
    required ActiveGatewayController gatewayController,
    SimulatorService? service,
  }) : _gatewayController = gatewayController,
        _service = service ?? SimulatorService() {
    _gatewayController.addListener(_handleGatewayChanged);
    _handleGatewayChanged();
  }

  static const Duration refreshInterval = Duration(seconds: 5);

  final ActiveGatewayController _gatewayController;
  final SimulatorService _service;

  GatewayInfo? _gateway;
  SimulatorStatus? _status;
  String? _errorMessage;
  bool _isBusy = false;
  bool _isSupported = true;
  Timer? _refreshTimer;
  int _requestId = 0;
  bool _isDisposed = false;

  SimulatorStatus? get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;
  bool get isSupported => _isSupported;
  bool get isRunning => _status?.running ?? false;

  Future<void> refresh() async {
    final gateway = _gateway;
    if (gateway == null || _isBusy) return;

    final requestId = ++_requestId;
    try {
      final status = await _fetchStatus(gateway);
      if (_isOutdated(requestId)) return;
      _status = status;
      _isSupported = true;
    } catch (error) {
      if (_isOutdated(requestId)) return;
      // Keep the last known status after a temporary network failure.
      if (_isNotFound(error)) {
        _status = null;
        _isSupported = false;
      }
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool enabled) async {
    final gateway = _gateway;
    if (gateway == null || _isBusy) return;

    final requestId = ++_requestId;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.updateEnabled(
        host: gateway.host,
        port: gateway.port,
        enabled: enabled,
      );
      final status = await _fetchStatus(gateway);
      if (_isOutdated(requestId)) return;
      _status = status;
    } catch (error) {
      if (_isOutdated(requestId)) return;
      _errorMessage = _failureMessage(enabled, error);
    }

    _isBusy = false;
    notifyListeners();
  }

  Future<SimulatorStatus> _fetchStatus(GatewayInfo gateway) {
    return _service.fetchStatus(host: gateway.host, port: gateway.port);
  }

  void _handleGatewayChanged() {
    final gateway = _gatewayController.gateway;
    if (gateway?.address == _gateway?.address) return;

    _gateway = gateway;
    _requestId++;
    _status = null;
    _errorMessage = null;
    _isBusy = false;
    _isSupported = true;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    notifyListeners();

    if (gateway != null) {
      refresh();
      _refreshTimer = Timer.periodic(refreshInterval, (_) => refresh());
    }
  }

  String _failureMessage(bool enabled, Object error) {
    if (_isNotFound(error)) {
      return 'This gateway does not support simulation.';
    }
    final action = enabled ? 'start' : 'stop';
    return 'Could not $action the simulation. ${networkFailureMessage(error)}';
  }

  bool _isNotFound(Object error) =>
      error is NetworkException && error.statusCode == 404;

  bool _isOutdated(int requestId) => _isDisposed || requestId != _requestId;

  @override
  void dispose() {
    _isDisposed = true;
    _refreshTimer?.cancel();
    _gatewayController.removeListener(_handleGatewayChanged);
    super.dispose();
  }
}