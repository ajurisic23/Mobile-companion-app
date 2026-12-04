import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_card.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_dialog.dart';

import '../alert_mock_data.dart';
import '../models/alert_rule_model.dart';

class AlertRulesTab extends StatelessWidget {
  const AlertRulesTab({super.key});

  Future<void> _openRuleDialog(BuildContext context, {AlertRule? rule}) async {
   await showAlertRuleDialog(context, initialRule: rule);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final rules = mockAlertRules;

    return Stack(
      children: [
        if (rules.isEmpty)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  size: 48,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  'No alert rules defined',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Create a rule to get notified when a signal crosses a threshold.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            padding: const EdgeInsets.only(top: 12, bottom: 88),
            itemCount: rules.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final rule = rules[index];
              return AlertRuleCard(
                rule: rule,
                onEdit: () => _openRuleDialog(context, rule: rule),
                onDelete: () => showConfirmationDialog(context, type: DialogType.warning, title: "Delete alert rule?", description: "Are you sure you want to delete the rule for ${rule.signalName}"),
              );
            },
          ),
        Positioned(
          right: 5,
          bottom: 10,
          child: FloatingActionButton(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            onPressed: () => _openRuleDialog(context),
            tooltip: 'Add rule',
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}