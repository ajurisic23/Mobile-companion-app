import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/utils/network_failure_message.dart';

class CanConfigSection extends StatefulWidget {
  const CanConfigSection({
    super.key,
    required this.gateway,
    required this.canPort,
    this.service,
    this.initiallyExpanded=false,
  });

  final GatewayInfo? gateway;
  final CanPort? canPort;
  final CanConfigService? service;
  final bool initiallyExpanded;

  @override
  State<CanConfigSection> createState() => _CanConfigSectionState();
}

class _CanConfigSectionState extends State<CanConfigSection> {
  late final CanConfigService _service = widget.service ?? CanConfigService();

  bool _isLoading = false;
  CanReaderConfig? _config;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CanConfigSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    final gatewayChanged = oldWidget.gateway?.host != widget.gateway?.host ||
        oldWidget.gateway?.port != widget.gateway?.port;
    final portChanged = oldWidget.canPort?.name != widget.canPort?.name;

    if (gatewayChanged || portChanged) {
      _start();
    }
  }

  void _start() {
    final gateway = widget.gateway;
    final canPort = widget.canPort;
    final requestId = ++_requestId;

    _config = null;
    _errorMessage = null;

    if (gateway == null || canPort == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _fetch(gateway, canPort, requestId);
  }

  Future<void> _fetch(
      GatewayInfo gateway,
      CanPort canPort,
      int requestId,
      ) async {
    try {
      final config = await _service.fetchReaderConfig(
        host: gateway.host,
        port: gateway.port,
        canPort: canPort.name,
      );

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _config = config;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _errorMessage = networkFailureMessage(error);
        _isLoading = false;
      });
    }
  }

  void _retry() {
    setState(_start);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canPort = widget.canPort;

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        initiallyExpanded: widget.initiallyExpanded,
        leading: Icon(
          Icons.settings_input_component_outlined,
          color: scheme.primary,
        ),
        title: const Text(
          'Readers / CAN ports',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          canPort == null
              ? 'Reader configuration of a CAN port'
              : 'Reader configuration of ${canPort.name}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [_buildBody()],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.gateway == null) {
      return const _Message(
        'Connect to a gateway to see its CAN configuration.',
      );
    }

    if (widget.canPort == null) {
      return const _Message(
        'Select a CAN port on the Live Dashboard to see its configuration.',
      );
    }

    if (_isLoading) {
      return const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Loading CAN configuration...'),
        ],
      );
    }

    final errorMessage = _errorMessage;
    if (errorMessage != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineError(message: errorMessage),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Try again', onPressed: _retry),
        ],
      );
    }

    final config = _config;
    if (config == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        _ConfigRow(label: 'Reader enabled', value: _yesNo(config.enabled)),
        _ConfigRow(label: 'Baud rate', value: config.baudRateLabel ?? '—'),
        _ConfigRow(
          label: 'Active profile',
          value: config.activeProfile ?? '—',
        ),
        _ConfigRow(label: 'Termination', value: _onOff(config.termination)),
        _ConfigRow(
          label: 'Discovery mode',
          value: _onOff(config.discoveryMode),
        ),
        _ConfigRow(
          label: 'Transceiver power',
          value: _onOff(config.transceiverPower),
        ),
      ],
    );
  }
}

String _yesNo(bool? value) {
  if (value == null) {
    return '—';
  }
  return value ? 'Yes' : 'No';
}

String _onOff(bool? value) {
  if (value == null) {
    return '—';
  }
  return value ? 'On' : 'Off';
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text);
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: Text(value),
      ),
    );
  }
}