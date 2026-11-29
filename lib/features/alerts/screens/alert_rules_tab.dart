import 'package:flutter/material.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_card.dart';

import '../alert_mock_data.dart';

class AlertRulesTab extends StatelessWidget {
  const AlertRulesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final rules = mockAlertRules;

    if (rules.isEmpty) {
      return Center(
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
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      itemCount: rules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final rule = rules[index];
        return AlertRuleCard(
          rule: rule,
          onEdit: () {},
          onDelete: () {},
        );
      },
    );
  }
}