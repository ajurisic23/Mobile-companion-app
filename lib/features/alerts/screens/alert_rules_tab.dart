import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_rule_repostitory.dart';
import 'package:mobile_companion_app/features/alerts/services/local_alert_rule_repository.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_card.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_dialog.dart';

import '../models/alert_rule_model.dart';

class AlertRulesTab extends StatefulWidget {
  const AlertRulesTab({
    super.key,
    this.repository = const LocalAlertRuleRepository(),
  });

  final AlertRuleRepository repository;

  @override
  State<AlertRulesTab> createState() => _AlertRulesTabState();
}

class _AlertRulesTabState extends State<AlertRulesTab> {
  List<AlertRule> _rules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    final loaded = await widget.repository.getAll();
    if (!mounted) return;
    setState(() {
      _rules = loaded;
      _isLoading = false;
    });
  }

  Future<void> _openRuleDialog({AlertRule? rule}) async {
    final result = await showAlertRuleDialog(context, initialRule: rule);
    if (result == null) return;

    if (rule == null) {
      await widget.repository.save(result);
    } else {
      await widget.repository.update(rule, result);
    }

    await _loadRules();
  }

  Future<void> _confirmDelete(AlertRule rule) async {
    final confirmed = await showConfirmationDialog(
      context,
      type: DialogType.warning,
      title: 'Delete alert rule?',
      description:
      'Are you sure you want to delete the rule for ${rule.signalName}?',
    );

    if (confirmed != true) return;

    await widget.repository.delete(rule);
    await _loadRules();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        if (_rules.isEmpty)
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
            itemCount: _rules.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final rule = _rules[index];
              return AlertRuleCard(
                rule: rule,
                onEdit: () => _openRuleDialog(rule: rule),
                onDelete: () => _confirmDelete(rule),
              );
            },
          ),
        Positioned(
          right: 5,
          bottom: 10,
          child: FloatingActionButton(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            onPressed: () => _openRuleDialog(),
            tooltip: 'Add rule',
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}