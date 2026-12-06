import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import '../models/alert_rule_model.dart';

class AlertRuleDialog extends StatefulWidget {
  const AlertRuleDialog({
    super.key,
    this.initialRule,
    this.gatewayId = '',
    this.availableSignals = const [],
  });

  final AlertRule? initialRule;
  final String gatewayId;
  final List<String> availableSignals;

  @override
  State<AlertRuleDialog> createState() => _AlertRuleDialogState();
}

class _AlertRuleDialogState extends State<AlertRuleDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _signalController;
  late final TextEditingController _thresholdController;
  late final TextEditingController _durationSecondsController;
  late final TextEditingController _hysteresisController;

  late AlertOperator _operator;
  late AlertSeverity _severity;

  bool get _isEditing => widget.initialRule != null;

  @override
  void initState() {
    super.initState();
    final rule = widget.initialRule;

    _signalController = TextEditingController(
      text: rule?.signalName ??
          (widget.availableSignals.isNotEmpty
              ? widget.availableSignals.first
              : ''),
    );
    _thresholdController = TextEditingController(
      text: rule != null ? _formatNumber(rule.threshold) : '',
    );
    _durationSecondsController = TextEditingController(
      text: rule != null && rule.durationMs > 0
          ? _formatNumber(rule.durationMs / 1000)
          : '0',
    );
    _hysteresisController = TextEditingController(
      text: rule != null ? _formatNumber(rule.hysteresis) : '0',
    );

    _operator = rule?.operator ?? AlertOperator.greaterThan;
    _severity = rule?.severity ?? AlertSeverity.warning;
  }

  @override
  void dispose() {
    _signalController.dispose();
    _thresholdController.dispose();
    _durationSecondsController.dispose();
    _hysteresisController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  String _operatorLabel(AlertOperator op) {
    return switch (op) {
      AlertOperator.greaterThan => '>  Greater than',
      AlertOperator.greaterThanOrEqual => '≥  Greater or equal',
      AlertOperator.lessThan => '<  Less than',
      AlertOperator.lessThanOrEqual => '≤  Less or equal',
      AlertOperator.equal => '=  Equal',
      AlertOperator.notEqual => '≠  Not equal',
    };
  }

  String _severityLabel(AlertSeverity severity) {
    return switch (severity) {
      AlertSeverity.info => 'Info',
      AlertSeverity.warning => 'Warning',
      AlertSeverity.critical => 'Critical',
    };
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final threshold =
    double.parse(_thresholdController.text.trim().replaceAll(',', '.'));
    final durationSeconds = double.tryParse(
      _durationSecondsController.text.trim().replaceAll(',', '.'),
    ) ??
        0;
    final hysteresis = double.tryParse(
      _hysteresisController.text.trim().replaceAll(',', '.'),
    ) ??
        0;

    final durationMs = (durationSeconds * 1000).round();
    final signalName = _signalController.text.trim();

    final result = _isEditing
        ? widget.initialRule!.copyWith(
      signalName: signalName,
      operator: _operator,
      threshold: threshold,
      durationMs: durationMs,
      hysteresis: hysteresis,
      severity: _severity,
    )
        : AlertRule(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      gatewayId: widget.gatewayId,
      signalName: signalName,
      operator: _operator,
      threshold: threshold,
      durationMs: durationMs,
      hysteresis: hysteresis,
      severity: _severity,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final selectedSignal = widget.availableSignals.contains(_signalController.text)
        ? _signalController.text
        : (widget.availableSignals.isNotEmpty
        ? widget.availableSignals.first
        : null);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Alert Rule' : 'Add Alert Rule',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              if (widget.availableSignals.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selectedSignal,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Signal',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.availableSignals
                      .map(
                        (signal) => DropdownMenuItem<String>(
                      value: signal,
                      child: Text(
                        signal,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _signalController.text = value);
                    }
                  },
                )
              else
                TextFormField(
                  controller: _signalController,
                  decoration: const InputDecoration(
                    labelText: 'Signal Name',
                    hintText: 'e.g. Coolant Temp',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter signal name';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 14),
              DropdownButtonFormField<AlertOperator>(
                value: _operator,
                decoration: const InputDecoration(
                  labelText: 'Operator',
                  border: OutlineInputBorder(),
                ),
                items: AlertOperator.values
                    .map(
                      (op) => DropdownMenuItem<AlertOperator>(
                    value: op,
                    child: Text(_operatorLabel(op)),
                  ),
                )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _operator = value);
                  }
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _thresholdController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Threshold',
                  hintText: 'e.g. 100',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter threshold';
                  }
                  final parsed =
                  double.tryParse(value.trim().replaceAll(',', '.'));
                  if (parsed == null) {
                    return 'Invalid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationSecondsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Duration (s)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = double.tryParse(
                          value.trim().replaceAll(',', '.'),
                        );
                        if (parsed == null || parsed < 0) {
                          return 'Invalid';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hysteresisController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Hysteresis',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = double.tryParse(
                          value.trim().replaceAll(',', '.'),
                        );
                        if (parsed == null || parsed < 0) {
                          return 'Invalid';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<AlertSeverity>(
                value: _severity,
                decoration: const InputDecoration(
                  labelText: 'Severity',
                  border: OutlineInputBorder(),
                ),
                items: AlertSeverity.values
                    .map(
                      (severity) => DropdownMenuItem<AlertSeverity>(
                    value: severity,
                    child: Text(_severityLabel(severity)),
                  ),
                )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _severity = value);
                  }
                },
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: _isEditing ? 'Save Changes' : 'Add Rule',
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<AlertRule?> showAlertRuleDialog(
    BuildContext context, {
      AlertRule? initialRule,
      String gatewayId = '',
      List<String> availableSignals = const [],
    }) {
  return showDialog<AlertRule>(
    context: context,
    builder: (_) => AlertRuleDialog(
      initialRule: initialRule,
      gatewayId: gatewayId,
      availableSignals: availableSignals,
    ),
  );
}