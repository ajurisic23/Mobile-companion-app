import 'dart:async';

import 'package:can_core/can_core.dart';
import 'package:flutter/foundation.dart';

import '../../can/services/signal_status_policy.dart';
import '../../can/state/live_signal_store.dart';
import '../../gateway/state/active_gateway_controller.dart';
import '../models/alert_event_model.dart';
import '../models/alert_rule_model.dart';
import 'alert_event_repository.dart';
import 'alert_rule_repostitory.dart';
import 'alert_signal_catalog.dart';
import 'alert_rule_evaluator.dart';

class AlertEngine extends ChangeNotifier {
  AlertEngine({
    required this._signalStore,
    required this._gatewayController,
    required this._ruleRepository,
    required this._eventRepository,
    this._ruleChanges,
    this._evaluator = const AlertRuleEvaluator(),
    this._statusPolicy = const SignalStatusPolicy(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LiveSignalStore _signalStore;
  final ActiveGatewayController _gatewayController;
  final AlertRuleRepository _ruleRepository;
  final AlertEventRepository _eventRepository;
  final Stream<void>? _ruleChanges;
  final AlertRuleEvaluator _evaluator;
  final SignalStatusPolicy _statusPolicy;
  final DateTime Function() _now;

  final StreamController<AlertEvent> _events =
  StreamController<AlertEvent>.broadcast();

  final Map<String, LiveSignalEntry> _evaluatedEntries = {};

  final Map<String, AlertEvent> _activeEventsByRule = {};

  List<AlertRule> _rules = const [];
  StreamSubscription<void>? _ruleChangesSubscription;
  Future<void> _pendingWrites = Future<void>.value();
  int _reloadGeneration = 0;
  int _eventCounter = 0;
  bool _isStarted = false;
  bool _isDisposed = false;

  Stream<AlertEvent> get events => _events.stream;

  List<AlertEvent> get activeEvents =>
      List.unmodifiable(_activeEventsByRule.values);

  List<AlertRule> get rules => List.unmodifiable(_rules);

  bool get isStarted => _isStarted;

  @visibleForTesting
  Future<void> get pendingWrites => _pendingWrites;

  Future<void> start() async {
    if (_isStarted || _isDisposed) return;
    _isStarted = true;

    await _restoreActiveEvents();
    if (_isDisposed) return;

    _signalStore.addListener(_handleSignalsChanged);
    _ruleChangesSubscription = _ruleChanges?.listen((_) => reloadRules());

    await reloadRules();
  }

  Future<void> reloadRules() async {
    if (_isDisposed) return;
    final generation = ++_reloadGeneration;

    final List<AlertRule> loaded;
    try {
      loaded = await _ruleRepository.getAll();
    } catch (error) {
      debugPrint('AlertEngine: failed to load alert rules: $error');
      return;
    }

    if (_isDisposed || generation != _reloadGeneration) return;

    _rules = List.unmodifiable(loaded);
    _resolveEventsOfChangedRules();

    _evaluate(_signalStore.entriesByTag.values);
  }

  Future<void> _restoreActiveEvents() async {
    try {
      final stored = await _eventRepository.getAll();
      for (final event in stored) {
        if (event.status != AlertEventStatus.active) continue;
        final current = _activeEventsByRule[event.ruleId];
        if (current == null || event.timestamp.isAfter(current.timestamp)) {
          _activeEventsByRule[event.ruleId] = event;
        }
      }
    } catch (error) {
      debugPrint('AlertEngine: failed to restore alert events: $error');
    }
  }

  void _handleSignalsChanged() {
    if (_isDisposed) return;

    final entries = _signalStore.entriesByTag;
    final received = <LiveSignalEntry>[];

    for (final MapEntry(key: tag, value: entry) in entries.entries) {
      if (!identical(_evaluatedEntries[tag], entry)) {
        received.add(entry);
      }
    }

    _evaluatedEntries
      ..removeWhere((tag, _) => !entries.containsKey(tag))
      ..addAll(entries);

    _evaluate(received);
  }

  void _evaluate(Iterable<LiveSignalEntry> entries) {
    final gatewayId = _gatewayController.gateway?.address;
    final canPort = _gatewayController.port?.name;
    if (gatewayId == null || canPort == null || canPort.trim().isEmpty) return;

    final rulesBySignal = <String, List<AlertRule>>{};
    for (final rule in _rules) {
      if (!rule.isEnabled || rule.gatewayId != gatewayId) continue;
      rulesBySignal.putIfAbsent(rule.signalName, () => []).add(rule);
    }
    if (rulesBySignal.isEmpty) return;

    final now = _now();
    var hasChanges = false;

    for (final entry in entries) {
      final rules = rulesBySignal[AlertSignalCatalog.labelOf(entry.signal)];
      if (rules == null || !_isLive(entry, now)) continue;

      for (final rule in rules) {
        hasChanges |= _evaluateRule(rule, entry, canPort, now);
      }
    }

    if (hasChanges) _safeNotifyListeners();
  }

  bool _isLive(LiveSignalEntry entry, DateTime now) {
    final status = _statusPolicy.resolve(
      receivedAt: entry.receivedAt,
      now: now,
    );
    return status == SignalStatus.live && entry.value.isFinite;
  }

  bool _evaluateRule(
      AlertRule rule,
      LiveSignalEntry entry,
      String canPort,
      DateTime now,
      ) {
    final isMet = _evaluator.evaluate(rule, entry.value);
    final active = _activeEventsByRule[rule.id];

    if (isMet && active == null) {
      final event = AlertEvent.fromRule(
        id: _nextEventId(rule, now),
        rule: rule,
        signalTag: entry.tag,
        canPort: canPort,
        value: entry.value.toDouble(),
        unit: entry.unit,
        timestamp: entry.receivedAt ?? now,
      );
      _activeEventsByRule[rule.id] = event;
      _persist(event);
      if (!_events.isClosed) _events.add(event);
      return true;
    }

    if (!isMet && active != null) {
      _resolve(active, now);
      return true;
    }

    return false;
  }

  void _resolveEventsOfChangedRules() {
    final rulesById = {for (final rule in _rules) rule.id: rule};
    final now = _now();
    var hasChanges = false;

    for (final event in _activeEventsByRule.values.toList()) {
      final rule = rulesById[event.ruleId];
      final isUnchanged =
          rule != null &&
              rule.isEnabled &&
              rule.gatewayId == event.gatewayId &&
              rule.signalName == event.signalName &&
              rule.operator == event.operator &&
              rule.threshold == event.threshold;

      if (!isUnchanged) {
        _resolve(event, now);
        hasChanges = true;
      }
    }

    if (hasChanges) _safeNotifyListeners();
  }

  void _resolve(AlertEvent event, DateTime now) {
    _activeEventsByRule.remove(event.ruleId);
    final resolvedAt = now.isBefore(event.timestamp) ? event.timestamp : now;
    _persist(
      event.copyWith(status: AlertEventStatus.resolved, resolvedAt: resolvedAt),
    );
  }

  void _persist(AlertEvent event) {
    _pendingWrites = _pendingWrites.then((_) async {
      try {
        await _eventRepository.save(event);
      } catch (error) {
        debugPrint('AlertEngine: failed to save alert event: $error');
      }
    });
  }

  String _nextEventId(AlertRule rule, DateTime now) =>
      '${rule.id}-${now.microsecondsSinceEpoch}-${_eventCounter++}';

  void _safeNotifyListeners() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _signalStore.removeListener(_handleSignalsChanged);
    _ruleChangesSubscription?.cancel();
    _events.close();
    super.dispose();
  }
}