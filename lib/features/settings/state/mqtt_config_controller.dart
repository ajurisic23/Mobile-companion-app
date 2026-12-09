import 'package:flutter/foundation.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/core/network/network_failure_message.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';

class MqttConfigController extends ChangeNotifier {
  MqttConfigController({MqttConfigService? service})
    : _service = service ?? MqttConfigService();

  final MqttConfigService _service;

  GatewayInfo? _gateway;
  MqttConfig? _config;
  MqttStatus? _status;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _saveSucceeded = false;
  String? _loadError;
  String? _saveError;
  List<String> _sideEffects = const [];
  int _requestId = 0;
  bool _disposed = false;

  GatewayInfo? get gateway => _gateway;
  MqttConfig? get config => _config;
  MqttStatus? get status => _status;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get saveSucceeded => _saveSucceeded;
  String? get loadError => _loadError;
  String? get saveError => _saveError;
  List<String> get sideEffects => _sideEffects;

  Future<void> setTarget({required GatewayInfo? gateway}) {
    final changed =
        gateway?.host != _gateway?.host || gateway?.port != _gateway?.port;

    _gateway = gateway;

    if (!changed) {
      return Future.value();
    }
    return load();
  }

  Future<void> load() async {
    final gateway = _gateway;
    final requestId = ++_requestId;

    _config = null;
    _status = null;
    _loadError = null;
    _isSaving = false;
    _clearSaveResult();

    if (gateway == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final statusRequest = _fetchStatus(gateway);
      final config = await _service.fetchConfig(
        host: gateway.host,
        port: gateway.port,
      );
      final status = await statusRequest;

      if (_isStale(requestId)) {
        return;
      }
      _config = config;
      _status = status;
    } catch (error) {
      if (_isStale(requestId)) {
        return;
      }
      _loadError = networkFailureMessage(error);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    final gateway = _gateway;

    if (gateway == null || _config == null || _isLoading || _isSaving) {
      return;
    }

    final requestId = ++_requestId;

    try {
      final statusRequest = _fetchStatus(gateway);
      final config = await _service.fetchConfig(
        host: gateway.host,
        port: gateway.port,
      );
      final status = await statusRequest;

      if (_isStale(requestId)) {
        return;
      }

      _config = config;
      _status = status;
      notifyListeners();
    } catch (_) {
      return;
    }
  }

  Future<bool> save(MqttConfigUpdate update) async {
    final gateway = _gateway;

    if (gateway == null || _isLoading || _isSaving || update.isEmpty) {
      return false;
    }

    final requestId = ++_requestId;

    _isSaving = true;
    _clearSaveResult();
    notifyListeners();

    try {
      final config = await _service.updateConfig(
        host: gateway.host,
        port: gateway.port,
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

      _saveError = _saveFailureMessage(error);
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

  Future<MqttStatus?> _fetchStatus(GatewayInfo gateway) async {
    try {
      return await _service.fetchStatus(host: gateway.host, port: gateway.port);
    } catch (_) {
      return null;
    }
  }

  String _saveFailureMessage(Object error) {
    if (error is NetworkException &&
        error.type == NetworkFailureType.badStatus &&
        error.statusCode == 400) {
      final detail = _serverDetail(error.message);
      if (detail != null) {
        return 'The gateway rejected the settings: $detail';
      }
    }
    return networkFailureMessage(error);
  }

  String? _serverDetail(String? message) {
    if (message == null) {
      return null;
    }

    final detail = message
        .replaceFirst(
          RegExp(r'^invalid broker configuration:\s*', caseSensitive: false),
          '',
        )
        .trim();

    return detail.isEmpty ? null : detail;
  }

  bool _isStale(int requestId) => _disposed || requestId != _requestId;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
