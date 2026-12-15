import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/buttons/secondary_button.dart';
import '../../../core/widgets/feedback/inline_error.dart';
import '../models/can_port.dart';
import '../models/gateway_info.dart';
import '../services/can_ports_service.dart';

class CanPortSelector extends StatefulWidget {
  const CanPortSelector({
    super.key,
    required this.gateway,
    required this.selectedPort,
    required this.onSelected,
    this.service,
    this.refreshInterval = const Duration(seconds: 10),
  });

  final GatewayInfo? gateway;
  final CanPort? selectedPort;
  final ValueChanged<CanPort> onSelected;
  final CanPortsService? service;
  final Duration? refreshInterval;

  @override
  State<CanPortSelector> createState() => _CanPortSelectorState();
}

class _CanPortSelectorState extends State<CanPortSelector> {
  late final CanPortsService _service;
  late final bool _ownsService;
  Timer? _refreshTimer;
  List<CanPort>? _ports;
  String? _errorMessage;
  bool _isLoading = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? CanPortsService();

    final interval = widget.refreshInterval;
    if (interval != null) {
      _refreshTimer = Timer.periodic(interval, (_) => _refresh());
    }

    if (widget.gateway != null) {
      _isLoading = true;
      _fetch();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    if (_ownsService) {
      _service.close();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(CanPortSelector oldWidget) {
    super.didUpdateWidget(oldWidget);

    final previous = oldWidget.gateway;
    final current = widget.gateway;
    final sameGateway =
        previous != null &&
        current != null &&
        previous.hasSameAddressAs(current);
    if (sameGateway || (previous == null && current == null)) return;

    _requestId++;
    _ports = null;
    _errorMessage = null;
    _isLoading = current != null;
    if (current != null) _fetch();
  }

  void _retry() {
    setState(() {
      _ports = null;
      _errorMessage = null;
      _isLoading = true;
    });
    _fetch();
  }

  void _refresh() {
    if (!mounted || _isLoading || widget.gateway == null) return;
    _fetch(silent: true);
  }

  Future<void> _fetch({bool silent = false}) async {
    final gateway = widget.gateway;
    if (gateway == null) return;

    final requestId = ++_requestId;
    List<CanPort>? ports;
    String? errorMessage;

    try {
      ports = await _service.fetchPorts(host: gateway.host, port: gateway.port);
    } on CanPortsException catch (error) {
      errorMessage = error.message;
    } catch (_) {
      errorMessage = 'Could not load the CAN ports.';
    }

    if (!mounted || requestId != _requestId) return;

    final keepPrevious = silent && _ports != null && errorMessage != null;
    setState(() {
      _isLoading = false;
      if (!keepPrevious) {
        _ports = ports;
        _errorMessage = errorMessage;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ports = _ports;
    final errorMessage = _errorMessage;

    if (widget.gateway == null) {
      return Text(
        'Connect to a gateway to see its CAN ports.',
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      );
    }

    if (_isLoading) {
      return Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text('Loading CAN ports...', style: textTheme.bodyMedium),
        ],
      );
    }

    if (errorMessage != null || ports == null || ports.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineError(
            message: errorMessage ?? 'This gateway has no CAN ports available.',
          ),
          const SizedBox(height: 8),
          SecondaryButton(label: 'Try again', onPressed: _retry),
        ],
      );
    }

    final chosen = widget.selectedPort;
    CanPort? current;
    if (chosen != null) {
      for (final port in ports) {
        if (port.name == chosen.name) {
          current = port;
          break;
        }
      }
    }

    String? selectionWarning;
    if (chosen != null && current == null) {
      selectionWarning =
          'Selected port ${chosen.label} is no longer available.';
    } else if (current != null && !current.enabled) {
      selectionWarning = 'Selected port ${current.label} is disabled.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('CAN port', style: textTheme.bodySmall),
            Text(
              ports.length == 1 ? '1 port' : '${ports.length} ports',
              style: textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (chosen == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Select a CAN port',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final port in ports)
              ChoiceChip(
                key: ValueKey('can-port-${port.name}'),
                label: Text(
                  port.enabled ? port.label : '${port.label} (disabled)',
                ),
                selected: port.name == current?.name,
                onSelected: port.enabled
                    ? (_) => widget.onSelected(port)
                    : null,
              ),
          ],
        ),
        if (selectionWarning != null) ...[
          const SizedBox(height: 8),
          InlineError(message: selectionWarning),
        ],
      ],
    );
  }
}
