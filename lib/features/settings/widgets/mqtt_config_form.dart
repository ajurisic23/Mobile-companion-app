import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/core/widgets/inputs/app_text_field.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/utils/mqtt_config_changes.dart';
import 'package:mobile_companion_app/features/settings/utils/mqtt_config_validation.dart';

class MqttConfigForm extends StatefulWidget {
  const MqttConfigForm({
    super.key,
    required this.config,
    required this.isSaving,
    required this.errorMessage,
    required this.onSave,
    required this.onCancel,
  });

  final MqttConfig config;
  final bool isSaving;
  final String? errorMessage;
  final ValueChanged<MqttConfigUpdate> onSave;
  final VoidCallback onCancel;

  @override
  State<MqttConfigForm> createState() => _MqttConfigFormState();
}

class _MqttConfigFormState extends State<MqttConfigForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _broker = TextEditingController(
    text: widget.config.broker,
  );
  late final TextEditingController _port = TextEditingController(
    text: widget.config.port.toString(),
  );
  late final TextEditingController _clientId = TextEditingController(
    text: widget.config.clientId,
  );
  late final TextEditingController _username = TextEditingController(
    text: widget.config.username ?? '',
  );
  late final TextEditingController _password = TextEditingController();
  late final TextEditingController _keepAlive = TextEditingController(
    text: widget.config.keepAliveSeconds.toString(),
  );
  late final TextEditingController _caCert = TextEditingController(
    text: widget.config.tls.caCert ?? '',
  );

  late int _qos = widget.config.qos;
  late bool _retain = widget.config.retain;
  late bool _cleanSession = widget.config.cleanSession;
  late bool _tlsEnabled = widget.config.tls.enabled;
  late bool _insecureSkipVerify = widget.config.tls.insecureSkipVerify;
  bool _clearPassword = false;

  @override
  void dispose() {
    _broker.dispose();
    _port.dispose();
    _clientId.dispose();
    _username.dispose();
    _password.dispose();
    _keepAlive.dispose();
    _caCert.dispose();
    super.dispose();
  }

  MqttConfigUpdate _currentUpdate() {
    return buildMqttConfigUpdate(
      current: widget.config,
      broker: _broker.text,
      port: parseMqttPort(_port.text) ?? widget.config.port,
      clientId: _clientId.text,
      username: _username.text,
      password: _password.text,
      clearPassword: _clearPassword,
      tlsEnabled: _tlsEnabled,
      insecureSkipVerify: _insecureSkipVerify,
      caCert: _caCert.text,
      keepAliveSeconds:
          parseMqttKeepAlive(_keepAlive.text) ?? widget.config.keepAliveSeconds,
      qos: _qos,
      retain: _retain,
      cleanSession: _cleanSession,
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

  void _rebuild([Object? _]) => setState(() {});

  Widget _spaced(Widget child) {
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: child);
  }

  @override
  Widget build(BuildContext context) {
    final saving = widget.isSaving;
    final errorMessage = widget.errorMessage;
    final canSave = !saving && !_currentUpdate().isEmpty;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _spaced(
            AppTextField(
              controller: _broker,
              label: 'Broker host',
              enabled: !saving,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              validator: validateMqttBroker,
              onChanged: _rebuild,
            ),
          ),
          _spaced(
            AppTextField(
              controller: _port,
              label: 'Port',
              enabled: !saving,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: validateMqttPort,
              onChanged: _rebuild,
            ),
          ),
          _spaced(
            AppTextField(
              controller: _clientId,
              label: 'Client ID',
              enabled: !saving,
              textInputAction: TextInputAction.next,
              validator: validateMqttClientId,
              onChanged: _rebuild,
            ),
          ),
          _spaced(
            AppTextField(
              controller: _username,
              label: 'Username',
              enabled: !saving,
              textInputAction: TextInputAction.next,
              onChanged: _rebuild,
            ),
          ),
          _spaced(
            AppTextField(
              controller: _password,
              label: 'Password',
              enabled: !saving && !_clearPassword,
              obscureText: true,
              helperText: widget.config.passwordSet
                  ? 'A password is set. Leave empty to keep it.'
                  : null,
              textInputAction: TextInputAction.next,
              onChanged: _rebuild,
            ),
          ),
          if (widget.config.passwordSet)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Remove the saved password'),
              value: _clearPassword,
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      _clearPassword = value ?? false;
                      if (_clearPassword) {
                        _password.clear();
                      }
                    }),
            ),
          _spaced(
            AppTextField(
              controller: _keepAlive,
              label: 'Keep alive (seconds)',
              enabled: !saving,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: validateMqttKeepAlive,
              onChanged: _rebuild,
            ),
          ),
          _spaced(
            DropdownButtonFormField<int>(
              initialValue: _qos,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'QoS',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('0 – At most once')),
                DropdownMenuItem(value: 1, child: Text('1 – At least once')),
                DropdownMenuItem(value: 2, child: Text('2 – Exactly once')),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() => _qos = value ?? _qos),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Retain messages'),
            value: _retain,
            onChanged: saving
                ? null
                : (value) => setState(() => _retain = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Clean session'),
            value: _cleanSession,
            onChanged: saving
                ? null
                : (value) => setState(() => _cleanSession = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use TLS'),
            value: _tlsEnabled,
            onChanged: saving
                ? null
                : (value) => setState(() => _tlsEnabled = value),
          ),
          if (_tlsEnabled) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Skip certificate check'),
              value: _insecureSkipVerify,
              onChanged: saving
                  ? null
                  : (value) => setState(() => _insecureSkipVerify = value),
            ),
            const SizedBox(height: 8),
            _spaced(
              AppTextField(
                controller: _caCert,
                label: 'CA certificate (PEM)',
                enabled: !saving,
                minLines: 3,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                validator: validateMqttCaCert,
                onChanged: _rebuild,
              ),
            ),
          ],
          if (errorMessage != null) ...[
            InlineError(message: errorMessage),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            label: saving ? 'Saving...' : 'Save MQTT settings',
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
