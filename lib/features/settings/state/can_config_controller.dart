import 'package:flutter/foundation.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/profile_service.dart';
import 'package:mobile_companion_app/features/settings/utils/network_failure_message.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';

class CanConfigController extends ChangeNotifier {
  CanConfigController({
    CanConfigService? service,
    ProfileService? profileService,
  })  : _service = service ?? CanConfigService(),
        _profileService = profileService ?? ProfileService();

  final CanConfigService _service;
  final ProfileService _profileService;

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

  List<CanProfile> _profiles = const [];
  bool _isLoadingProfiles = false;
  bool _profilesLoaded = false;
  String? _profilesError;
  int _profilesRequestId = 0;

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
  List<CanProfile> get profiles => _profiles;
  bool get isLoadingProfiles => _isLoadingProfiles;
  String? get profilesError => _profilesError;

  Future<void> setTarget({
    required GatewayInfo? gateway,
    required CanPort? canPort,
  }) {
    final gatewayChanged = gateway?.host != _gateway?.host ||
        gateway?.port != _gateway?.port;
    final changed = gatewayChanged || canPort?.name != _canPort?.name;

    _gateway = gateway;
    _canPort = canPort;

    if (gatewayChanged) {
      _resetProfiles();
    }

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

  Future<void> refresh() async {
    final gateway = _gateway;
    final canPort = _canPort;

    if (gateway == null ||
        canPort == null ||
        _config == null ||
        _isLoading ||
        _isSaving) {
      return;
    }

    final requestId = ++_requestId;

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
      notifyListeners();
    } catch (_) {
      return;
    }
  }

  Future<void> loadProfiles() async {
    final gateway = _gateway;

    if (gateway == null || _isLoadingProfiles || _profilesLoaded) {
      return;
    }

    final requestId = ++_profilesRequestId;

    _isLoadingProfiles = true;
    _profilesError = null;
    notifyListeners();

    try {
      final profiles = await _profileService.fetchProfiles(
        host: gateway.host,
        port: gateway.port,
      );

      if (_isProfilesStale(requestId)) {
        return;
      }
      _profiles = profiles;
      _profilesLoaded = true;
    } catch (error) {
      if (_isProfilesStale(requestId)) {
        return;
      }
      _profilesError = networkFailureMessage(error);
    }

    _isLoadingProfiles = false;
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

      _saveError = _saveFailureMessage(error, update);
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

  String _saveFailureMessage(Object error, CanConfigUpdate update) {
    final profileMissing = error is NetworkException &&
        error.type == NetworkFailureType.badStatus &&
        error.statusCode == 404 &&
        update.activeProfile != null;

    if (profileMissing) {
      return 'The selected profile does not exist on the gateway.';
    }
    return networkFailureMessage(error);
  }

  void _resetProfiles() {
    _profilesRequestId++;
    _profiles = const [];
    _isLoadingProfiles = false;
    _profilesLoaded = false;
    _profilesError = null;
  }

  bool _isStale(int requestId) => _disposed || requestId != _requestId;

  bool _isProfilesStale(int requestId) =>
      _disposed || requestId != _profilesRequestId;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}