import 'package:flutter/foundation.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/utils/network_failure_message.dart';

class CanConfigController extends ChangeNotifier {
  CanConfigController({CanConfigService? service})
      : _service = service ?? CanConfigService();

  final CanConfigService _service;

  GatewayInfo? _gateway;
  CanPort? _canPort;
  CanReaderConfig? _config;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _saveSucceeded = false;
  String? _loadError;
  String? _saveError;
  List<String> _sideEffects = const [];
  int _requestId = 0;
  bool _disposed = false;

  GatewayInfo? get gateway => _gateway;
  CanPort? get canPort => _canPort;
  CanReaderConfig? get config => _config;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get saveSucceeded => _saveSucceeded;
  String? get loadError => _loadError;
  String? get saveError => _saveError;
  List<String> get sideEffects => _sideEffects;

  Future<void> setTarget({
    required GatewayInfo? gateway,
    required CanPort? canPort,
  }) {
    final changed = gateway?.host != _gateway?.host ||
        gateway?.port != _gateway?.port ||
        canPort?.name != _canPort?.name;

    _gateway = gateway;
    _canPort = canPort;

    if (!changed) {
      return Future.value();
    }
    return load();
  }

  Future<void> load() async {
    final gateway = _gateway;
    final canPort = _canPort;
    final requestId = ++_requestId;

    _config = null;
    _loadError = null;
    _isSaving = false;
    _clearSaveResult();

    if (gateway == null || canPort == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final config = await _service.fetchReaderConfig(
        host: gateway.host,
        port: gateway.port,
        canPort: canPort.name,
      );

      if (_isStale(requestId)) {
        return;
      }
      _config = config;
    } catch (error) {
      if (_isStale(requestId)) {
        return;
      }
      _loadError = networkFailureMessage(error);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> save(CanConfigUpdate update) async {
    final gateway = _gateway;
    final canPort = _canPort;

    if (gateway == null ||
        canPort == null ||
        _isLoading ||
        _isSaving ||
        update.isEmpty) {
      return false;
    }

    final requestId = ++_requestId;

    _isSaving = true;
    _clearSaveResult();
    notifyListeners();

    try {
      final config = await _service.updateReaderConfig(
        host: gateway.host,
        port: gateway.port,
        canPort: canPort.name,
        update: update,
      );

      if (_isStale(requestId)) {
        return false;
      }

      _config = config;
      _sideEffects = config.sideEffects;
      _saveSucceeded = true;
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (error) {
      if (_isStale(requestId)) {
        return false;
      }

      _saveError = networkFailureMessage(error);
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void clearSaveResult() {
    _clearSaveResult();
    notifyListeners();
  }

  void _clearSaveResult() {
    _saveError = null;
    _saveSucceeded = false;
    _sideEffects = const [];
  }

  bool _isStale(int requestId) => _disposed || requestId != _requestId;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}