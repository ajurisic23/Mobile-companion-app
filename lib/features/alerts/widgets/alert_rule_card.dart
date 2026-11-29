import 'package:flutter/material.dart';

import '../models/alert_rule_model.dart';

class AlertRuleCard extends StatelessWidget {
  const AlertRuleCard({
    super.key,
    required this.rule,
    this.unit,
    this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final AlertRule rule;
  final String? unit;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String _operatorSymbol(AlertOperator op) {
    return switch (op) {
      AlertOperator.greaterThan => '>',
      AlertOperator.greaterThanOrEqual => '≥',
      AlertOperator.lessThan => '<',
      AlertOperator.lessThanOrEqual => '≤',
      AlertOperator.equal => '=',
      AlertOperator.notEqual => '≠',
    };
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  String _formatDuration(int ms) {
    if (ms <= 0) return 'instant';
    if (ms % 1000 == 0) {
      return '${ms ~/ 1000}s';
    }
    final seconds = (ms / 1000).toStringAsFixed(1);
    return '${seconds}s';
  }

  String _formatSubtitle() {
    final durationText = rule.durationMs > 0
        ? 'for ${_formatDuration(rule.durationMs)}'
        : 'instant';
    final hysteresisText =
    rule.hysteresis > 0 ? ' · hyst ${_formatNumber(rule.hysteresis)}' : '';
    return '$durationText · ${rule.severity.name}$hysteresisText';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final valueText = unit != null && unit!.isNotEmpty
        ? '${_formatNumber(rule.threshold)} $unit'
        : _formatNumber(rule.threshold);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      style: textTheme.titleMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                      children: [
                        TextSpan(text: '${rule.signalName} '),
                        TextSpan(
                          text: '${_operatorSymbol(rule.operator)} ',
                          style: TextStyle(color: scheme.primary),
                        ),
                        TextSpan(
                          text: valueText,
                          style: TextStyle(color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatSubtitle(),
                    style: textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: rule.isEnabled,
              onChanged: onToggle,
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit rule',
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete rule',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}