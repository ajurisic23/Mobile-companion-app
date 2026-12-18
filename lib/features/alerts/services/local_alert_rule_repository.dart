import 'dart:async';
import 'dart:convert';

import 'package:mobile_companion_app/features/alerts/models/alert_rule_model.dart';
import 'package:mobile_companion_app/features/alerts/services/alert_rule_repostitory.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalAlertRuleRepository implements AlertRuleRepository{
  const LocalAlertRuleRepository();

  static const storageKey = "saved_alert_rules";

  static final StreamController<void> _changes =
  StreamController<void>.broadcast();

  static Stream<void> get changes => _changes.stream;

  @override
  Future<void> delete(AlertRule rule) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final rules = _decode(_readRaw(sharedPreferences));

    rules.removeWhere((item) => item.id == rule.id);

    await _write(sharedPreferences, rules);
    _changes.add(null);
  }

  @override
  Future<List<AlertRule>> getAll() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    return _decode(_readRaw(sharedPreferences));
  }

  @override
  Future<void> save(AlertRule rule) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final rules = _decode(_readRaw(sharedPreferences));

    final index = rules.indexWhere((item) => item.id == rule.id);
    if(index == -1){
      rules.add(rule);
    }else{
      rules[index] = rule;
    }
    await _write(sharedPreferences, rules);
    _changes.add(null);
  }

  List<AlertRule> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return [];
    }
    if (decoded is! List) return [];

    final rules = <AlertRule>[];
    for (final item in decoded) {
      final rule = _tryParse(item);
      if (rule != null && !rules.any((existing) => existing.id == rule.id)) {
        rules.add(rule);
      }
    }
    return rules;
  }

  AlertRule? _tryParse(Object? item) {
    if (item is! Map<String, dynamic>) return null;
    try {
      return AlertRule.fromJson(item);
    } catch (_) {
      return null;
    }
  }

  String? _readRaw(SharedPreferences prefs) {
    try {
      return prefs.getString(storageKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(
      SharedPreferences prefs,
      List<AlertRule> rules,
      ) async {
    final raw = jsonEncode(rules.map((r) => r.toJson()).toList());
    await prefs.setString(storageKey, raw);
  }
}