import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/features/gateway/models/can_port.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';
import 'package:mobile_companion_app/features/settings/services/profile_service.dart';
import 'package:mobile_companion_app/features/settings/state/can_config_controller.dart';
import 'package:mobile_companion_app/features/settings/widgets/can_config_form.dart';

class CanConfigSection extends StatefulWidget {
  const CanConfigSection({
    super.key,
    required this.gateway,
    required this.canPort,
    this.service,
    this.profileService,
    this.initiallyExpanded = false,
    this.refreshInterval = const Duration(seconds: 10),
  });

  final GatewayInfo? gateway;
  final CanPort? canPort;
  final CanConfigService? service;
  final ProfileService? profileService;
  final bool initiallyExpanded;
  final Duration? refreshInterval;

  @override
  State<CanConfigSection> createState() => _CanConfigSectionState();
}

class _CanConfigSectionState extends State<CanConfigSection> {
  late final CanConfigController _controller = CanConfigController(
    service: widget.service,
    profileService: widget.profileService,
  );

  late bool _expanded = widget.initiallyExpanded;
  bool _editing = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.setTarget(gateway: widget.gateway, canPort: widget.canPort);

    final interval = widget.refreshInterval;
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) => _refreshQuietly());
    }
  }

  @override
  void didUpdateWidget(CanConfigSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    final targetChanged = oldWidget.gateway?.host != widget.gateway?.host ||
        oldWidget.gateway?.port != widget.gateway?.port ||
        oldWidget.canPort?.name != widget.canPort?.name;
    if (targetChanged) {
      _editing = false;
    }

    _controller.setTarget(gateway: widget.gateway, canPort: widget.canPort);
  }

  @override
  void dispose() {
    _timer?.cancel();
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
    _controller.loadProfiles();
  }

  void _cancelEditing() {
    _controller.clearSaveResult();
    setState(() => _editing = false);
  }

  Future<void> _save(CanConfigUpdate update) async {
    final saved = await _controller.save(update);
    if (saved && mounted) {
      setState(() => _editing = false);
    }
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
        onExpansionChanged: _onExpansionChanged,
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
      return const _Message(
        'Connect to a gateway to see its CAN configuration.',
      );
    }

    if (widget.canPort == null) {
      return const _Message(
        'Select a CAN port on the Live Dashboard to see its configuration.',
      );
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
          Text('Loading CAN configuration...'),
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
      return CanConfigForm(
        config: config,
        isSaving: _controller.isSaving,
        errorMessage: _controller.saveError,
        profiles: _controller.profiles,
        isLoadingProfiles: _controller.isLoadingProfiles,
        profilesError: _controller.profilesError,
        onRetryProfiles: _controller.loadProfiles,
        onSave: _save,
        onCancel: _cancelEditing,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_controller.saveSucceeded) ...[
          _SavedMessage(sideEffects: _controller.sideEffects),
          const SizedBox(height: 12),
        ],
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
        const SizedBox(height: 4),
        SecondaryButton(
          label: 'Edit configuration',
          onPressed: _startEditing,
        ),
        const SizedBox(height: 8),
        SecondaryButton(label: 'Refresh', onPressed: _controller.load),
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

class _SavedMessage extends StatelessWidget {
  const _SavedMessage({required this.sideEffects});

  final List<String> sideEffects;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = scheme.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline, color: color),
              const SizedBox(width: 8),
              Text(
                'Configuration saved.',
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          for (final effect in sideEffects)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 32),
              child: Text(effect, style: TextStyle(color: color)),
            ),
        ],
      ),
    );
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