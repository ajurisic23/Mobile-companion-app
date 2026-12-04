import '../models/alert_rule_model.dart';

abstract class AlertRuleRepository {
  Future<List<AlertRule>> getAll();

  Future<void> save(AlertRule rule);

  Future<void> update(AlertRule original, AlertRule updated);

  Future<void> delete(AlertRule rule);
}