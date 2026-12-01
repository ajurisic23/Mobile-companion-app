import 'dart:async';

import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

import '../interfaces/can_signal_source.dart';
import '../models/favorite_signal_key.dart';
import '../models/favorites_filter_mode.dart';
import '../services/favorite_signals_presenter.dart';
import '../state/favorites_controller.dart';
import '../widgets/favorites_filter.dart';
import '../widgets/favorites_empty_state.dart';

class DashboardPreviewScreen extends StatefulWidget {
  const DashboardPreviewScreen({
    super.key,
    required this.signalSource,
    required this.views,
    this.hasGateway = true,
    this.hasSelectedPort = true,
    this.isConnecting = false,
    this.connectionFailed = false,
    this.favoritesController,
    this.gatewayHost,
    this.gatewayPort,
    this.canPort,
  });

  final CanSignalSource signalSource;
  final List<CanSignalView> views;

  final bool hasGateway;
  final bool hasSelectedPort;
  final bool isConnecting;
  final bool connectionFailed;

  final FavoritesController? favoritesController;
  final String? gatewayHost;
  final int? gatewayPort;
  final String? canPort;

  @override
  State<DashboardPreviewScreen> createState() => _DashboardPreviewScreenState();
}

class _DashboardPreviewScreenState extends State<DashboardPreviewScreen> {
  String? _selectedViewId;

  FavoritesFilterMode _filter = FavoritesFilterMode.all;

  List<SignalDisplayData> _signals = [];

  StreamSubscription<List<SignalDisplayData>>? _subscription;

  bool get _favoritesAvailable =>
      widget.favoritesController != null &&
      widget.gatewayHost != null &&
      widget.gatewayPort != null &&
      widget.canPort != null;

  bool get _hasFavoritesForCurrentSource {
    if (!_favoritesAvailable) return false;

    return widget.favoritesController!.favorites.any(
      (key) =>
          key.gatewayHost == widget.gatewayHost &&
          key.gatewayPort == widget.gatewayPort &&
          key.canPort == widget.canPort,
    );
  }

  @override
  void initState() {
    super.initState();

    _subscription = widget.signalSource.signals.listen((signals) {
      if (!mounted) return;

      setState(() {
        _signals = signals;
      });
    });
  }

  @override
  void didUpdateWidget(covariant DashboardPreviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.gatewayHost != widget.gatewayHost ||
        oldWidget.gatewayPort != widget.gatewayPort ||
        oldWidget.canPort != widget.canPort) {
      _filter = FavoritesFilterMode.all;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _toggleFavorite(String signalTag) {
    if (!_favoritesAvailable) return;

    final key = FavoriteSignalKey(
      gatewayHost: widget.gatewayHost!,
      gatewayPort: widget.gatewayPort!,
      canPort: widget.canPort!,
      signalTag: signalTag,
    );

    widget.favoritesController!.toggleFavorite(key);
  }

  List<SignalDisplayData> _prepareSignals() {
    if (!_favoritesAvailable) {
      return _signals;
    }

    return FavoriteSignalsPresenter.prepare(
      signals: _signals,
      controller: widget.favoritesController!,
      gatewayHost: widget.gatewayHost!,
      gatewayPort: widget.gatewayPort!,
      canPort: widget.canPort!,
      filter: _filter,
    );
  }

  Widget _buildStatus({
    required IconData icon,
    required String title,
    required String description,
    bool isLoading = false,
    bool isError = false,
  }) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            else
              Icon(
                icon,
                size: 48,
                color: isError
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),

            const SizedBox(height: 20),

            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable:
          widget.favoritesController ?? const AlwaysStoppedAnimation<double>(0),
      builder: (context, child) {
        return _buildContent();
      },
    );
  }

  Widget _buildContent() {
    if (!widget.hasGateway) {
      return _buildStatus(
        icon: Icons.router_outlined,
        title: 'Select a gateway',
        description: 'Connect to a gateway to access CAN ports.',
      );
    }

    if (!widget.hasSelectedPort) {
      return _buildStatus(
        icon: Icons.cable,
        title: 'Select a CAN port',
        description: 'Choose a CAN port to start receiving live data.',
      );
    }

    if (widget.isConnecting) {
      return _buildStatus(
        icon: Icons.sync,
        title: 'Connecting...',
        description: 'Establishing a connection to the CAN port.',
        isLoading: true,
      );
    }

    if (widget.connectionFailed) {
      return _buildStatus(
        icon: Icons.error_outline,
        title: 'Connection failed',
        description: 'Unable to connect to the selected CAN port.',
        isError: true,
      );
    }

    if (_signals.isEmpty &&
        (!_favoritesAvailable ||
            _filter == FavoritesFilterMode.all ||
            widget.views.isEmpty)) {
      return _buildStatus(
        icon: Icons.sensors,
        title: 'Waiting for CAN signals...',
        description: 'Waiting for incoming live data.',
        isLoading: true,
      );
    }

    if (widget.views.isEmpty) {
      return _buildStatus(
        icon: Icons.extension_off_outlined,
        title: 'No signal display modules available.',
        description: 'Add a CAN visualization module to display signals.',
      );
    }

    final selectedId =
        _selectedViewId != null &&
            widget.views.any((view) => view.id == _selectedViewId)
        ? _selectedViewId!
        : widget.views.first.id;

    final selectedView = widget.views.firstWhere(
      (view) => view.id == selectedId,
    );

    final displaySignals = _prepareSignals();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'CAN signals:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(width: 8),

              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: widget.views.map((view) {
                  return ButtonSegment<String>(
                    value: view.id,
                    icon: Icon(view.icon),
                    tooltip: view.label,
                  );
                }).toList(),
                selected: {selectedId},
                onSelectionChanged: (selection) {
                  setState(() {
                    _selectedViewId = selection.first;
                  });
                },
              ),
            ],
          ),
        ),

        if (_favoritesAvailable) ...[
          const SizedBox(height: 4),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FavoritesFilter(
                selected: _filter,
                onChanged: (filter) {
                  setState(() {
                    _filter = filter;
                  });
                },
              ),
            ),
          ),
        ],

        Expanded(
          child:
              _favoritesAvailable &&
                  _filter == FavoritesFilterMode.favorites &&
                  displaySignals.isEmpty
              ? FavoritesEmptyState(
                  hasFavorites: _hasFavoritesForCurrentSource,
                  onShowAllSignals: () {
                    setState(() {
                      _filter = FavoritesFilterMode.all;
                    });
                  },
                )
              : selectedView.buildView(
                  displaySignals,
                  onFavoriteToggle: _favoritesAvailable
                      ? _toggleFavorite
                      : null,
                ),
        ),
      ],
    );
  }
}
