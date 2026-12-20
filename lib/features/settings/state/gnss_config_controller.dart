import 'package:flutter/foundation.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/core/network/network_failure_message.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';

class GnssConfigController extends ChangeNotifier {
  GnssConfigController({GnssConfigService? service})
    : _service = service ?? GnssConfigService();

  final GnssConfigService _service;

  GatewayInfo? _gateway;
  GnssStatus? _status;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUnavailable = false;
  bool _saveSucceeded = false;
  String? _loadError;
  String? _saveError;
  List<String> _sideEffects = const [];
  int _requestId = 0;
  bool _disposed = false;

  GatewayInfo? get gateway => _gateway;
  GnssStatus? get status => _status;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isUnavailable => _isUnavailable;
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

    _status = null;
    _loadError = null;
    _isUnavailable = false;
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
      final status = await _service.fetchStatus(
        host: gateway.host,
        port: gateway.port,
      );

      if (_isStale(requestId)) {
        return;
      }
      _status = status;
    } catch (error) {
      if (_isStale(requestId)) {
        return;
      }
      if (_isHardwareUnavailable(error)) {
        _isUnavailable = true;
      } else {
        _loadError = networkFailureMessage(error);
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    final gateway = _gateway;

    if (gateway == null ||
        (_status == null && !_isUnavailable) ||
        _isLoading ||
        _isSaving) {
      return;
    }

    final requestId = ++_requestId;

    try {
      final status = await _service.fetchStatus(
        host: gateway.host,
        port: gateway.port,
      );

      if (_isStale(requestId)) {
        return;
      }

      _status = status;
      _isUnavailable = false;
      notifyListeners();
    } catch (error) {
      if (_isStale(requestId) || !_isHardwareUnavailable(error)) {
        return;
      }

      _status = null;
      _isUnavailable = true;
      notifyListeners();
    }
  }

  Future<bool> save(bool enabled) async {
    final gateway = _gateway;
    final current = _status;

    if (gateway == null ||
        current == null ||
        !current.available ||
        current.enabled == enabled ||
        _isLoading ||
        _isSaving) {
      return false;
    }

    final requestId = ++_requestId;

    _isSaving = true;
    _clearSaveResult();
    notifyListeners();

    try {
      final status = await _service.updateEnabled(
        host: gateway.host,
        port: gateway.port,
        enabled: enabled,
      );

      if (_isStale(requestId)) {
        return false;
      }

      _status = status;
      _sideEffects = status.sideEffects;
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

  bool _isHardwareUnavailable(Object error) {
    return error is NetworkException &&
        error.type == NetworkFailureType.badStatus &&
        error.statusCode == 503;
  }

  String _saveFailureMessage(Object error) {
    if (_isHardwareUnavailable(error)) {
      return 'GNSS hardware is not available on this gateway.';
    }

    if (error is NetworkException &&
        error.type == NetworkFailureType.badStatus &&
        error.statusCode == 400) {
      final detail = error.message?.trim();
      if (detail != null && detail.isNotEmpty) {
        return 'The gateway rejected the setting: $detail';
      }
    }
    return networkFailureMessage(error);
  }

  bool _isStale(int requestId) => _disposed || requestId != _requestId;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
