import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_success.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_info.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';
import 'package:mobile_companion_app/features/settings/state/gnss_config_controller.dart';

class GnssConfigSection extends StatefulWidget {
  const GnssConfigSection({
    super.key,
    required this.gateway,
    this.service,
    this.initiallyExpanded = false,
    this.refreshSignal,
  });

  final GatewayInfo? gateway;
  final GnssConfigService? service;
  final bool initiallyExpanded;
  final Listenable? refreshSignal;

  @override
  State<GnssConfigSection> createState() => _GnssConfigSectionState();
}

class _GnssConfigSectionState extends State<GnssConfigSection> {
  late final GnssConfigController _controller = GnssConfigController(
    service: widget.service,
  );

  late bool _expanded = widget.initiallyExpanded;

  @override
  void initState() {
    super.initState();
    _controller.setTarget(gateway: widget.gateway);
    widget.refreshSignal?.addListener(_refreshQuietly);
  }

  @override
  void didUpdateWidget(GnssConfigSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_refreshQuietly);
      widget.refreshSignal?.addListener(_refreshQuietly);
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
    if (_expanded) {
      _controller.refresh();
    }
  }

  void _onExpansionChanged(bool expanded) {
    _expanded = expanded;
    _refreshQuietly();
  }

  Future<void> _onToggle(bool enabled) async {
    if (!enabled) {
      final confirmed = await showConfirmationDialog(
        context,
        type: DialogType.warning,
        title: 'Turn off GNSS?',
        description:
            'Frames captured while GNSS is off will not carry the device '
            'location.',
        confirmLabel: 'Turn off',
      );
      if (!confirmed) {
        return;
      }
    }

    await _controller.save(enabled);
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
        leading: Icon(Icons.location_on_outlined, color: scheme.primary),
        title: const Text(
          'GNSS & Location',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Location tagging and current fix'),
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
      return const Text('Connect to a gateway to see its GNSS settings.');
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
          Text('Loading GNSS settings...'),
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

    if (_controller.isUnavailable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('GNSS hardware is not available on this gateway.'),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Refresh', onPressed: _controller.load),
        ],
      );
    }

    final status = _controller.status;
    if (status == null) {
      return const SizedBox.shrink();
    }

    final canToggle = status.available && !_controller.isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_controller.saveSucceeded) ...[
          InlineSuccess(
            message: 'GNSS settings saved.',
            details: _controller.sideEffects,
          ),
          const SizedBox(height: 12),
        ],
        if (_controller.saveError case final error?) ...[
          InlineError(message: error),
          const SizedBox(height: 12),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Enable GNSS'),
          subtitle: Text(
            status.available
                ? 'Frames captured with a fix carry the device location.'
                : 'GNSS hardware is not available.',
          ),
          value: status.enabled,
          onChanged: canToggle ? _onToggle : null,
        ),
        const SizedBox(height: 8),
        _ConfigRow(
          label: 'Hardware',
          value: status.available ? 'Available' : 'Not available',
        ),
        _ConfigRow(label: 'Fix', value: _fixLabel(status)),
        _ConfigRow(
          label: 'Latitude',
          value: _coordinate(status, status.latitude, 6),
        ),
        _ConfigRow(
          label: 'Longitude',
          value: _coordinate(status, status.longitude, 6),
        ),
        _ConfigRow(
          label: 'Altitude',
          value: status.hasFix && status.altitude != null
              ? '${status.altitude!.toStringAsFixed(1)} m'
              : '—',
        ),
        _ConfigRow(label: 'Last update', value: _formatTime(status.updatedAt)),
        const SizedBox(height: 4),
        SecondaryButton(label: 'Refresh', onPressed: _controller.load),
      ],
    );
  }
}

String _fixLabel(GnssStatus status) {
  if (!status.enabled) {
    return 'Off';
  }
  return status.valid ? 'Acquired' : 'No fix';
}

String _coordinate(GnssStatus status, double? value, int digits) {
  if (!status.hasFix || value == null) {
    return '—';
  }
  return value.toStringAsFixed(digits);
}

String _formatTime(DateTime? time) {
  if (time == null) {
    return '—';
  }
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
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
