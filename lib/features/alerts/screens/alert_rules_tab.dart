import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_rule_repostitory.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_signal_catalog.dart';
import 'package:mobile_companion_app/features/alerts/services/local_alert_rule_repository.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_card.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_dialog.dart';
import 'package:mobile_companion_app/features/can/state/live_signal_store.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';
import 'package:provider/provider.dart';

import '../models/alert_rule_model.dart';

class AlertRulesTab extends StatefulWidget {
  const AlertRulesTab({
    super.key,
    this.repository = const LocalAlertRuleRepository(),
    this.signalCatalog = const AlertSignalCatalog(),
  });

  final AlertRuleRepository repository;
  final AlertSignalCatalog signalCatalog;

  @override
  State<AlertRulesTab> createState() => _AlertRulesTabState();
}

class _AlertRulesTabState extends State<AlertRulesTab> {
  List<AlertRule> _rules = [];
  bool _isLoading = true;
  String _lastGatewayId = '';
  ActiveGatewayController? _observedGatewayController;

  String _currentGatewayId(BuildContext context) {
    final gateway = context.read<ActiveGatewayController?>()?.gateway;
    return gateway?.address ?? '';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final controller = context.read<ActiveGatewayController?>();
    if (_observedGatewayController != controller) {
      _observedGatewayController?.removeListener(_handleGatewayChanged);
      _observedGatewayController = controller;
      _observedGatewayController?.addListener(_handleGatewayChanged);
    }

    final nextGatewayId = _currentGatewayId(context);
    if (_lastGatewayId != nextGatewayId || _isLoading) {
      _lastGatewayId = nextGatewayId;
      _loadRules();
    }
  }

  @override
  void dispose() {
    _observedGatewayController?.removeListener(_handleGatewayChanged);
    super.dispose();
  }

  void _handleGatewayChanged() {
    if (!mounted) return;
    final nextGatewayId = _currentGatewayId(context);
    if (_lastGatewayId == nextGatewayId) return;
    _lastGatewayId = nextGatewayId;
    _loadRules();
  }

  Future<void> _loadRules() async {
    if (!mounted) return;
    final targetGatewayId = _currentGatewayId(context);
    setState(() => _isLoading = true);

    try {
      final loaded = await widget.repository.getAll();
      if (!mounted || targetGatewayId != _currentGatewayId(context)) return;

      setState(() {
        _rules = loaded
            .where((rule) => rule.gatewayId == targetGatewayId)
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || targetGatewayId != _currentGatewayId(context)) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openRuleDialog({
    AlertRule? rule,
    required String gatewayId,
    required List<String> availableSignals,
  }) async {
    if (rule == null && (gatewayId.isEmpty || availableSignals.isEmpty)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Connect a gateway and wait for CAN signals before adding a rule.',
          ),
        ),
      );
      return;
    }

    final result = await showAlertRuleDialog(
      context,
      initialRule: rule,
      gatewayId: gatewayId,
      availableSignals: availableSignals,
    );
    if (result == null) return;

    await widget.repository.save(result);
    await _loadRules();
  }

  Future<void> _setRuleEnabled(AlertRule rule, bool isEnabled) async {
    final updated = rule.copyWith(isEnabled: isEnabled);
    _replaceRule(updated);

    try {
      await widget.repository.save(updated);
    } catch (_) {
      if (!mounted) return;
      _replaceRule(rule);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update the alert rule.')),
      );
    }
  }

  void _replaceRule(AlertRule rule) {
    if (!mounted) return;
    setState(() {
      _rules = [
        for (final item in _rules) item.id == rule.id ? rule : item,
      ];
    });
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
    final activeGateway = context.watch<ActiveGatewayController?>();
    final signalStore = context.watch<LiveSignalStore>();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final gatewayId = activeGateway?.gateway?.address ?? '';
    final availableSignals = widget.signalCatalog.availableSignals(signalStore);
    final signalUnits = widget.signalCatalog.signalUnits(signalStore);
    final canAddRule = gatewayId.isNotEmpty && availableSignals.isNotEmpty;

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
                  canAddRule
                      ? 'Create a rule to get notified when a signal crosses a threshold.'
                      : 'Connect a gateway and CAN port with live signals to add rules.',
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
                unit: signalUnits[rule.signalName],
                onEdit: () => _openRuleDialog(
                  rule: rule,
                  gatewayId: rule.gatewayId.isNotEmpty
                      ? rule.gatewayId
                      : gatewayId,
                  availableSignals: availableSignals,
                ),
                onDelete: () => _confirmDelete(rule),
                onEnabledChanged: (isEnabled) =>
                    _setRuleEnabled(rule, isEnabled),
              );
            },
          ),
        Positioned(
          right: 5,
          bottom: 10,
          child: FloatingActionButton(
            backgroundColor: canAddRule
                ? scheme.primary
                : scheme.surfaceContainerHighest,
            foregroundColor: canAddRule
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
            onPressed: canAddRule
                ? () => _openRuleDialog(
              gatewayId: gatewayId,
              availableSignals: availableSignals,
            )
                : null,
            tooltip: canAddRule
                ? 'Add rule'
                : 'Connect gateway and wait for CAN signals',
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}