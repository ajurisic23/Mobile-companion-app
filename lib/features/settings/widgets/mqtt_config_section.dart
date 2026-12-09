import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_success.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:mobile_companion_app/features/settings/state/mqtt_config_controller.dart';
import 'package:mobile_companion_app/features/settings/widgets/mqtt_config_form.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

class MqttConfigSection extends StatefulWidget {
  const MqttConfigSection({
    super.key,
    required this.gateway,
    this.service,
    this.initiallyExpanded = false,
    this.refreshSignal,
  });

  final GatewayInfo? gateway;
  final MqttConfigService? service;
  final bool initiallyExpanded;
  final Listenable? refreshSignal;

  @override
  State<MqttConfigSection> createState() => _MqttConfigSectionState();
}

class _MqttConfigSectionState extends State<MqttConfigSection> {
  late final MqttConfigController _controller = MqttConfigController(
    service: widget.service,
  );

  late bool _expanded = widget.initiallyExpanded;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller.setTarget(gateway: widget.gateway);
    widget.refreshSignal?.addListener(_refreshQuietly);
  }

  @override
  void didUpdateWidget(MqttConfigSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_refreshQuietly);
      widget.refreshSignal?.addListener(_refreshQuietly);
    }

    final targetChanged =
        oldWidget.gateway?.host != widget.gateway?.host ||
        oldWidget.gateway?.port != widget.gateway?.port;
    if (targetChanged) {
      _editing = false;
    }

    _controller.setTarget(gateway: widget.gateway);
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_refreshQuietly);
    _controller.dispose();
    super.dispose();
  }

  void _refreshQuietly() {
    if (_expanded && !_editing) {
      _controller.refresh();
    }
  }

  void _onExpansionChanged(bool expanded) {
    _expanded = expanded;
    _refreshQuietly();
  }

  void _startEditing() {
    _controller.clearSaveResult();
    setState(() => _editing = true);
  }

  void _cancelEditing() {
    _controller.clearSaveResult();
    setState(() => _editing = false);
  }

  Future<void> _save(MqttConfigUpdate update) async {
    final confirmed = await showConfirmationDialog(
      context,
      type: DialogType.warning,
      title: 'Save MQTT settings?',
      description:
          'Changing the connection settings can briefly disconnect the '
          'gateway from the MQTT broker.',
      confirmLabel: 'Save',
    );
    if (!confirmed) {
      return;
    }

    final saved = await _controller.save(update);
    if (saved && mounted) {
      setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        initiallyExpanded: widget.initiallyExpanded,
        onExpansionChanged: _onExpansionChanged,
        leading: Icon(Icons.cloud_outlined, color: scheme.primary),
        title: const Text(
          'MQTT Broker',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Where the gateway publishes CAN data'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.gateway == null) {
      return const Text('Connect to a gateway to see its MQTT settings.');
    }

    if (_controller.isLoading) {
      return const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Loading MQTT settings...'),
        ],
      );
    }

    final errorMessage = _controller.loadError;
    if (errorMessage != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineError(message: errorMessage),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Try again', onPressed: _controller.load),
        ],
      );
    }

    final config = _controller.config;
    if (config == null) {
      return const SizedBox.shrink();
    }

    if (_editing) {
      return MqttConfigForm(
        config: config,
        isSaving: _controller.isSaving,
        errorMessage: _controller.saveError,
        onSave: _save,
        onCancel: _cancelEditing,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_controller.saveSucceeded) ...[
          InlineSuccess(
            message: 'MQTT settings saved.',
            details: _controller.sideEffects,
          ),
          const SizedBox(height: 12),
        ],
        _StatusRow(status: _controller.status),
        if (_controller.status?.lastError case final error?)
          _ConfigRow(label: 'Last error', value: error),
        _ConfigRow(label: 'Broker host', value: config.broker),
        _ConfigRow(label: 'Port', value: config.port.toString()),
        _ConfigRow(label: 'Client ID', value: config.clientId),
        _ConfigRow(label: 'Username', value: config.username ?? '—'),
        _ConfigRow(
          label: 'Password',
          value: config.passwordSet ? 'Set' : 'Not set',
        ),
        _ConfigRow(label: 'Keep alive', value: '${config.keepAliveSeconds} s'),
        _ConfigRow(label: 'QoS', value: config.qos.toString()),
        _ConfigRow(label: 'Retain messages', value: _onOff(config.retain)),
        _ConfigRow(label: 'Clean session', value: _onOff(config.cleanSession)),
        _ConfigRow(label: 'TLS', value: _onOff(config.tls.enabled)),
        if (config.tls.enabled) ...[
          _ConfigRow(
            label: 'Certificate check',
            value: config.tls.insecureSkipVerify ? 'Skipped' : 'Enabled',
          ),
          _ConfigRow(
            label: 'CA certificate',
            value: config.tls.caCert == null ? 'Not provided' : 'Provided',
          ),
        ],
        const SizedBox(height: 4),
        SecondaryButton(label: 'Edit settings', onPressed: _startEditing),
        const SizedBox(height: 8),
        SecondaryButton(label: 'Refresh', onPressed: _controller.load),
      ],
    );
  }
}

String _onOff(bool value) => value ? 'On' : 'Off';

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

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.status});

  final MqttStatus? status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = this.status;

    final text = switch (status) {
      null => '—',
      MqttStatus(isEstablished: true) => 'Connected',
      MqttStatus() => 'Disconnected',
    };
    final color = status?.isEstablished == true
        ? scheme.primary
        : scheme.outline;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Connection',
          border: OutlineInputBorder(),
        ),
        child: Row(
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 8),
            Text(text),
          ],
        ),
      ),
    );
  }
}
