import 'dart:async';

import 'package:can_core/can_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/feedback/gateway_indicatorStatus_row.dart'
as globalni_status_row;

import '../generated/can_module_registry.g.dart';
import '../../can/state/live_can_controller.dart';
import '../../can/state/live_signal_store.dart';
import '../../gateway/models/gateway_info.dart';
import '../../gateway/models/gateway_websocket_status.dart';
import '../../gateway/services/can_ports_service.dart';
import '../../gateway/services/gateway_websocket_status_service.dart';
import '../../gateway/state/active_gateway_controller.dart';
import '../../gateway/widgets/can_port_selector.dart';
import '../services/live_can_signal_source.dart';
import 'dashboard_preview_screen.dart';
import '../state/favorites_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.canPortsService,
    this.statusWebSocketService,
    this.now,
  });

  final CanPortsService? canPortsService;
  final GatewayStatusWebSocketService? statusWebSocketService;
  final DateTime Function()? now;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Duration _reconnectBannerDebounce = Duration(milliseconds: 400);

  late final LiveCanSignalSource _signalSource;
  late final GatewayStatusWebSocketService _statusWsService;
  late final LiveCanController _liveCanController;
  StreamSubscription<List<SignalDisplayData>>? _signalsSubscription;

  bool _isConnecting = false;
  bool _connectionFailed = false;
  List<SignalDisplayData> _signals = const [];

  GatewayInfo? _observedGateway;
  GatewayStatusMessage? _statusMessage;
  bool _isStatusLoading = false;
  bool _isReconnecting = false;
  bool _showReconnectingBanner = false;
  bool _hasStatusError = false;
  Timer? _reconnectDebounceTimer;
  int _statusRequestId = 0;
  int _canRequestId = 0;

  @override
  void initState() {
    super.initState();
    _signalSource = LiveCanSignalSource(
      context.read<LiveSignalStore>(),
      now: widget.now,
    );
    _liveCanController = context.read<LiveCanController>();
    _statusWsService =
        widget.statusWebSocketService ?? GatewayStatusWebSocketService();

    _signalsSubscription = _signalSource.signals.listen((signals) {
      if (!mounted) return;
      setState(() {
        _signals = signals;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentGateway = context.read<ActiveGatewayController>().gateway;
    final hasChanged = switch ((_observedGateway, currentGateway)) {
      (null, null) => false,
      (null, _?) || (_?, null) => true,
      (final oldGw?, final newGw?) => !oldGw.hasSameAddressAs(newGw),
    };

    if (hasChanged) {
      _observedGateway = currentGateway;
      _onGatewayChanged(currentGateway);
    }
  }

  Future<void> _onGatewayChanged(GatewayInfo? gateway) async {
    _canRequestId++;
    await _liveCanController.disconnect();

    if (mounted) {
      setState(() {
        _signals = const [];
        _isConnecting = false;
        _connectionFailed = false;
      });
    }

    await _syncStatusWebSocket(gateway);
  }

  void _cancelReconnectBanner({bool updateState = false}) {
    _reconnectDebounceTimer?.cancel();
    _reconnectDebounceTimer = null;
    if (!_showReconnectingBanner) return;
    _showReconnectingBanner = false;
    if (updateState && mounted) {
      setState(() {});
    }
  }

  void _scheduleReconnectBanner(int requestId, int attempt) {
    _reconnectDebounceTimer?.cancel();

    // Od 2. pokušaja nadalje prikazujemo odmah, a na 1. pokušaju tek ako
    // potraje duže od 400 ms da izbjegnemo blicanje kod brzih failova.
    if (attempt >= 2) {
      if (!_showReconnectingBanner && mounted) {
        setState(() {
          _showReconnectingBanner = true;
        });
      }
      return;
    }

    _reconnectDebounceTimer = Timer(_reconnectBannerDebounce, () {
      if (!mounted || requestId != _statusRequestId) return;
      if (!_isReconnecting) return;
      setState(() {
        _showReconnectingBanner = true;
      });
    });
  }

  Future<void> _syncStatusWebSocket(GatewayInfo? gateway) async {
    final requestId = ++_statusRequestId;
    _cancelReconnectBanner();
    await _statusWsService.disconnect();

    if (!mounted || requestId != _statusRequestId) return;

    if (gateway == null) {
      setState(() {
        _statusMessage = null;
        _isStatusLoading = false;
        _isReconnecting = false;
        _showReconnectingBanner = false;
        _hasStatusError = false;
      });
      return;
    }

    setState(() {
      _statusMessage = null;
      _isStatusLoading = true;
      _isReconnecting = false;
      _showReconnectingBanner = false;
      _hasStatusError = false;
    });

    await _statusWsService.connect(
      host: gateway.host,
      port: gateway.port,
      onConnected: () {
        if (!mounted || requestId != _statusRequestId) return;
        _cancelReconnectBanner();
        setState(() {
          _isStatusLoading = false;
          _isReconnecting = false;
          _hasStatusError = false;
        });
      },
      onReconnecting: (attempt, _) {
        if (!mounted || requestId != _statusRequestId) return;
        setState(() {
          _isStatusLoading = false;
          _isReconnecting = true;
          _hasStatusError = false;
        });
        _scheduleReconnectBanner(requestId, attempt);
      },
      onStatus: (status) {
        if (!mounted || requestId != _statusRequestId) return;
        _cancelReconnectBanner();
        setState(() {
          _statusMessage = status;
          _isStatusLoading = false;
          _isReconnecting = false;
          _hasStatusError = false;
        });
      },
      onError: (_) {
        if (!mounted || requestId != _statusRequestId) return;
        _cancelReconnectBanner();
        setState(() {
          _statusMessage = null;
          _isStatusLoading = false;
          _isReconnecting = false;
          _hasStatusError = true;
        });
      },
      onDisconnected: () {
        if (!mounted || requestId != _statusRequestId) return;
        _cancelReconnectBanner();
        setState(() {
          _statusMessage = null;
          _isStatusLoading = false;
          _isReconnecting = false;
          _hasStatusError = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _statusRequestId++;
    _canRequestId++;
    _reconnectDebounceTimer?.cancel();
    _reconnectDebounceTimer = null;
    _signalsSubscription?.cancel();
    unawaited(_statusWsService.disconnect());
    unawaited(_liveCanController.disconnect());
    super.dispose();
  }

  String _formatStaleTimestamp(DateTime? dt) {
    if (dt == null) return '—';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString().padLeft(4, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return 'Last updated: $day.$month.$year $hour:$minute';
  }

  String? _resolveStaleStatusText() {
    if (_signals.isEmpty) return null;

    final allStale = _signals.every((s) => s.status == SignalStatus.stale);
    if (!allStale) return null;

    DateTime? latestUpdatedAt;
    for (final signal in _signals) {
      final updatedAt = signal.lastUpdatedAt;
      if (updatedAt != null &&
          (latestUpdatedAt == null || updatedAt.isAfter(latestUpdatedAt))) {
        latestUpdatedAt = updatedAt;
      }
    }

    return _formatStaleTimestamp(latestUpdatedAt);
  }

  (String statusText, bool? isActive, bool isLoading) _resolveStatusRowProps() {
    if (_isStatusLoading) {
      return ('Connecting...', null, true);
    }

    final state = _statusWsService.connectionState;
    final canShowReconnecting =
        state != GatewayStatusConnectionState.disconnected &&
            state != GatewayStatusConnectionState.error &&
            state != GatewayStatusConnectionState.connected;

    if (canShowReconnecting && (_showReconnectingBanner || _isReconnecting && _showReconnectingBanner)) {
      return ('Reconnecting...', null, true);
    }

    final isConnected =
        state == GatewayStatusConnectionState.connected && !_hasStatusError;

    if (isConnected) {
      final msg = _statusMessage;
      if (msg != null) {
        final raw = msg.status.trim();
        if (raw.toLowerCase() == 'ok' || raw.toLowerCase() == 'active') {
          return ('Active', true, false);
        }
        if (raw.isNotEmpty) {
          return (raw, msg.isOk, false);
        }
      }
      return ('Active', true, false);
    }

    if (_hasStatusError ||
        state == GatewayStatusConnectionState.error ||
        state == GatewayStatusConnectionState.disconnected) {
      return ('Disconnected', false, false);
    }

    return ('Inactive', false, false);
  }

  @override
  Widget build(BuildContext context) {
    final activeGateway = context.watch<ActiveGatewayController>();
    final gateway = activeGateway.gateway;
    final selectedPort = activeGateway.port;

    final (wsStatusText, wsIsActive, wsIsLoading) = _resolveStatusRowProps();
    final staleStatusText = _resolveStaleStatusText();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CanPortSelector(
              gateway: gateway,
              selectedPort: selectedPort,
              onSelected: (canPort) async {
                if (gateway == null || !canPort.enabled) {
                  return;
                }

                final requestId = ++_canRequestId;

                setState(() {
                  _isConnecting = true;
                  _connectionFailed = false;
                });

                activeGateway.selectPort(canPort);

                try {
                  await _liveCanController.connect(
                    gateway: gateway,
                    canPort: canPort,
                  );

                  if (!mounted || requestId != _canRequestId) return;

                  setState(() {
                    _connectionFailed = !_liveCanController.isConnected;
                  });
                } catch (error) {
                  debugPrint('CAN connection failed: $error');

                  if (!mounted || requestId != _canRequestId) return;

                  setState(() {
                    _connectionFailed = true;
                  });
                } finally {
                  if (mounted && requestId == _canRequestId) {
                    setState(() {
                      _isConnecting = false;
                    });
                  }
                }
              },
              service: widget.canPortsService,
            ),

            if (gateway != null) ...[
              const SizedBox(height: 12),
              globalni_status_row.GatewayStatusRow(
                host: 'WebSocket status:',
                statusText: wsStatusText,
                isActive: wsIsActive,
                isLoading: wsIsLoading,
              ),
              if (staleStatusText != null) ...[
                const SizedBox(height: 8),
                globalni_status_row.GatewayStatusRow(
                  host: 'Stale data:',
                  statusText: staleStatusText,
                  isActive: false,
                ),
              ],
            ],

            const SizedBox(height: 20),

            Expanded(
              child: DashboardPreviewScreen(
                signalSource: _signalSource,
                views: registeredCanViews,
                hasGateway: gateway != null,
                hasSelectedPort: selectedPort != null,
                isConnecting: _isConnecting,
                connectionFailed: _connectionFailed,
                favoritesController: context.read<FavoritesController?>(),
                gatewayHost: gateway?.host,
                gatewayPort: gateway?.port,
                canPort: selectedPort?.name,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
