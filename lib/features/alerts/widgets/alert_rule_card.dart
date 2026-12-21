import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/theme/colors.dart';
import '../models/alert_rule_model.dart';

enum _RuleAction { edit, delete }

class AlertRuleCard extends StatelessWidget {
  const AlertRuleCard({
    super.key,
    required this.rule,
    this.unit,
    this.onEdit,
    this.onDelete,
    this.onEnabledChanged
  });

  final AlertRule rule;
  final String? unit;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onEnabledChanged;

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

  (IconData, Color) _severityVisuals(
      AlertSeverity severity,
      ColorScheme scheme,
      ) {
    return switch (severity) {
      AlertSeverity.info => (Icons.info_outline_rounded, scheme.primary),
      AlertSeverity.warning => (Icons.warning_amber_rounded, AppColors.warning),
      AlertSeverity.critical => (Icons.dangerous_outlined, AppColors.error),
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
    final disabledText = rule.isEnabled ? '' : 'disabled · ';
    return '$disabledText$durationText · ${rule.severity.name}$hysteresisText';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final (severityIcon, severityColor) =
    _severityVisuals(rule.severity, scheme);
    final valueText = unit != null && unit!.isNotEmpty
        ? '${_formatNumber(rule.threshold)} $unit'
        : _formatNumber(rule.threshold);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 44, 14),
            child: Row(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: rule.isEnabled ? 1 : 0.5,
                    child: Row(
                      children: [
                        Icon(
                          severityIcon,
                          size: 24,
                          color: severityColor,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${rule.signalName} ${_operatorSymbol(rule.operator)} $valueText',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatSubtitle(),
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Switch(
                  value: rule.isEnabled,
                  onChanged: onEnabledChanged,
                ),
              ],
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: PopupMenuButton<_RuleAction>(
              tooltip: 'More actions',
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (action) => switch (action) {
                _RuleAction.edit => onEdit?.call(),
                _RuleAction.delete => onDelete?.call(),
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _RuleAction.edit,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: _RuleAction.delete,
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Delete'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}