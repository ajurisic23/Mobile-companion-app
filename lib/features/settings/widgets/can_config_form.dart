import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/utils/can_config_changes.dart';
import 'package:mobile_companion_app/features/settings/utils/can_config_validation.dart';

class CanConfigForm extends StatefulWidget {
  const CanConfigForm({
    super.key,
    required this.config,
    required this.isSaving,
    required this.errorMessage,
    required this.onSave,
    required this.onCancel,
  });

  final CanReaderConfig config;
  final bool isSaving;
  final String? errorMessage;
  final ValueChanged<CanConfigUpdate> onSave;
  final VoidCallback onCancel;

  @override
  State<CanConfigForm> createState() => _CanConfigFormState();
}

class _CanConfigFormState extends State<CanConfigForm> {
  final _formKey = GlobalKey<FormState>();

  late bool _enabled = widget.config.enabled ?? false;
  late bool _termination = widget.config.termination ?? false;
  late bool _discoveryMode = widget.config.discoveryMode ?? false;
  late final TextEditingController _baudRate = TextEditingController(
    text: widget.config.baudRate?.toString() ?? '',
  );

  @override
  void initState() {
    super.initState();
    _baudRate.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _baudRate.dispose();
    super.dispose();
  }

  CanConfigUpdate _currentUpdate() {
    return buildCanConfigUpdate(
      current: widget.config,
      enabled: _enabled,
      termination: _termination,
      discoveryMode: _discoveryMode,
      baudRate: parseBaudRate(_baudRate.text),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final update = _currentUpdate();
    if (update.isEmpty) {
      return;
    }

    widget.onSave(update);
  }

  @override
  Widget build(BuildContext context) {
    final saving = widget.isSaving;
    final errorMessage = widget.errorMessage;
    final canSave = !saving && !_currentUpdate().isEmpty;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reader enabled'),
            value: _enabled,
            onChanged:
            saving ? null : (value) => setState(() => _enabled = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Termination'),
            value: _termination,
            onChanged:
            saving ? null : (value) => setState(() => _termination = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Discovery mode'),
            value: _discoveryMode,
            onChanged: saving
                ? null
                : (value) => setState(() => _discoveryMode = value),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _baudRate,
            enabled: !saving,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Baud rate (bit/s)',
              border: OutlineInputBorder(),
            ),
            validator: validateBaudRate,
          ),
          const SizedBox(height: 16),
          _ReadOnlyField(
            label: 'Active profile',
            value: widget.config.activeProfile ?? '—',
          ),
          _ReadOnlyField(
            label: 'Transceiver power',
            value: _onOff(widget.config.transceiverPower),
          ),
          if (errorMessage != null) ...[
            InlineError(message: errorMessage),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            label: saving ? 'Saving...' : 'Save changes',
            onPressed: canSave ? _submit : null,
          ),
          const SizedBox(height: 8),
          SecondaryButton(
            label: 'Cancel',
            onPressed: saving ? null : widget.onCancel,
          ),
        ],
      ),
    );
  }
}

String _onOff(bool? value) {
  if (value == null) {
    return '—';
  }
  return value ? 'On' : 'Off';
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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