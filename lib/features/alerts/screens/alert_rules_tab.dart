import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_rule_repostitory.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_signal_catalog.dart';
import 'package:mobile_companion_app/features/alerts/services/local_alert_rule_repository.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_card.dart';
import 'package:mobile_companion_app/features/alerts/widgets/alert_rule_dialog.dart';
import 'package:mobile_companion_app/features/can/state/live_signal_store.dart';
import 'package:mobile_companion_app/features/gateway/state/active_gateway_controller.dart';

import '../models/alert_rule_model.dart';

class AlertRulesTab extends StatefulWidget {
  AlertRulesTab({
    super.key,
    this.repository = const LocalAlertRuleRepository(),
    this.signalCatalog = const AlertSignalCatalog(),
    LiveSignalStore? signalStore,
    this.activeGatewayController,
  }) : signalStore = signalStore ?? LiveSignalStore();

  final AlertRuleRepository repository;
  final AlertSignalCatalog signalCatalog;
  final LiveSignalStore signalStore;
  final ActiveGatewayController? activeGatewayController;

  @override
  State<AlertRulesTab> createState() => _AlertRulesTabState();
}

class _AlertRulesTabState extends State<AlertRulesTab> {
  List<AlertRule> _rules = [];
  bool _isLoading = true;
  String _lastGatewayId = '';

  String get _currentGatewayId =>
      widget.activeGatewayController?.gateway?.address ?? '';

  @override
  void initState() {
    super.initState();
    _lastGatewayId = _currentGatewayId;
    widget.activeGatewayController?.addListener(_handleGatewayChanged);
    _loadRules();
  }

  @override
  void didUpdateWidget(covariant AlertRulesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeGatewayController != widget.activeGatewayController) {
      oldWidget.activeGatewayController?.removeListener(_handleGatewayChanged);
      widget.activeGatewayController?.addListener(_handleGatewayChanged);
      _handleGatewayChanged();
    } else if (_lastGatewayId != _currentGatewayId) {
      _handleGatewayChanged();
    }
  }

  @override
  void dispose() {
    widget.activeGatewayController?.removeListener(_handleGatewayChanged);
    super.dispose();
  }

  void _handleGatewayChanged() {
    final nextGatewayId = _currentGatewayId;
    if (_lastGatewayId == nextGatewayId) return;
    _lastGatewayId = nextGatewayId;
    _loadRules();
  }

  Future<void> _loadRules() async {
    final targetGatewayId = _currentGatewayId;
    setState(() => _isLoading = true);

    try {
      final loaded = await widget.repository.getAll();
      if (!mounted || targetGatewayId != _currentGatewayId) return;

      setState(() {
        _rules = loaded
            .where((rule) => rule.gatewayId == targetGatewayId)
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || targetGatewayId != _currentGatewayId) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openRuleDialog({
    AlertRule? rule,
    required List<String> availableSignals,
  }) async {
    final result = await showAlertRuleDialog(
      context,
      initialRule: rule,
      gatewayId: _currentGatewayId,
      availableSignals: availableSignals,
    );
    if (result == null) return;

    await widget.repository.save(result);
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

    return ListenableBuilder(
      listenable: widget.signalStore,
      builder: (context, _) {
        final availableSignals = widget.signalCatalog.availableSignals(
          widget.signalStore,
        );
        final signalUnits = widget.signalCatalog.signalUnits(
          widget.signalStore,
        );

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
                    unit: signalUnits[rule.signalName],
                    onEdit: () => _openRuleDialog(
                      rule: rule,
                      availableSignals: availableSignals,
                    ),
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
                onPressed: () => _openRuleDialog(
                  availableSignals: availableSignals,
                ),
                tooltip: 'Add rule',
                child: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }
}