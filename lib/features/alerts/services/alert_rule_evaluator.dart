import '../models/alert_rule_model.dart';

class AlertRuleEvaluator {
  const AlertRuleEvaluator();

  bool isConditionMet({
    required AlertOperator operator,
    required double value,
    required double threshold,
  }) {
    if (!value.isFinite || !threshold.isFinite) return false;

    return switch (operator) {
      AlertOperator.greaterThan => value > threshold,
      AlertOperator.greaterThanOrEqual => value >= threshold,
      AlertOperator.lessThan => value < threshold,
      AlertOperator.lessThanOrEqual => value <= threshold,
      AlertOperator.equal => value == threshold,
      AlertOperator.notEqual => value != threshold,
    };
  }

  bool evaluate(AlertRule rule, num value) {
    return isConditionMet(
      operator: rule.operator,
      value: value.toDouble(),
      threshold: rule.threshold,
    );
  }
}