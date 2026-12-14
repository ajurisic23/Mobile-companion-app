import 'alert_rule_model.dart';

enum AlertEventStatus { active, resolved }

class AlertEvent {
  final String id;
  final String ruleId;
  final String gatewayId;
  final String signalName;
  final String signalTag;
  final String canPort;
  final double value;
  final String? unit;
  final AlertOperator operator;
  final double threshold;
  final AlertSeverity severity;
  final DateTime timestamp;
  final AlertEventStatus status;
  final bool isAcknowledged;
  final DateTime? resolvedAt;

  const AlertEvent({
    required this.id,
    required this.ruleId,
    required this.gatewayId,
    required this.signalName,
    required this.signalTag,
    required this.canPort,
    required this.value,
    this.unit,
    required this.operator,
    required this.threshold,
    required this.severity,
    required this.timestamp,
    this.status = AlertEventStatus.active,
    this.isAcknowledged = false,
    this.resolvedAt,
  });

  factory AlertEvent.fromRule({
    required String id,
    required AlertRule rule,
    required String signalTag,
    required String canPort,
    required double value,
    String? unit,
    required DateTime timestamp,
  }) {
    return AlertEvent(
      id: id,
      ruleId: rule.id,
      gatewayId: rule.gatewayId,
      signalName: rule.signalName,
      signalTag: signalTag,
      canPort: canPort,
      value: value,
      unit: unit,
      operator: rule.operator,
      threshold: rule.threshold,
      severity: rule.severity,
      timestamp: timestamp,
    );
  }

  AlertEvent copyWith({
    AlertEventStatus? status,
    bool? isAcknowledged,
    DateTime? resolvedAt,
  }) {
    return AlertEvent(
      id: id,
      ruleId: ruleId,
      gatewayId: gatewayId,
      signalName: signalName,
      signalTag: signalTag,
      canPort: canPort,
      value: value,
      unit: unit,
      operator: operator,
      threshold: threshold,
      severity: severity,
      timestamp: timestamp,
      status: status ?? this.status,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ruleId': ruleId,
      'gatewayId': gatewayId,
      'signalName': signalName,
      'signalTag': signalTag,
      'canPort': canPort,
      'value': value,
      'unit': unit,
      'operator': operator.name,
      'threshold': threshold,
      'severity': severity.name,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'status': status.name,
      'isAcknowledged': isAcknowledged,
      'resolvedAt': resolvedAt?.toUtc().toIso8601String(),
    };
  }

  factory AlertEvent.fromJson(Map<String, dynamic> json) {
    final event = AlertEvent(
      id: json['id'] as String,
      ruleId: json['ruleId'] as String,
      gatewayId: json['gatewayId'] as String,
      signalName: json['signalName'] as String,
      signalTag: json['signalTag'] as String,
      canPort: json['canPort'] as String,
      value: (json['value'] as num).toDouble(),
      unit: json['unit'] as String?,
      operator: AlertOperator.values.byName(json['operator'] as String),
      threshold: (json['threshold'] as num).toDouble(),
      severity: AlertSeverity.values.byName(json['severity'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String),
      status: AlertEventStatus.values.byName(json['status'] as String),
      isAcknowledged: json['isAcknowledged'] as bool,
      resolvedAt: json['resolvedAt'] == null
          ? null
          : DateTime.parse(json['resolvedAt'] as String),
    );

    event.validate();

    return event;
  }

  void validate() {
    if (id.trim().isEmpty ||
        ruleId.trim().isEmpty ||
        gatewayId.trim().isEmpty ||
        signalName.trim().isEmpty ||
        signalTag.trim().isEmpty ||
        canPort.trim().isEmpty) {
      throw const FormatException('Alert event identifiers must not be empty.');
    }

    if (!value.isFinite || !threshold.isFinite) {
      throw const FormatException('Alert event values must be finite.');
    }

    if (status == AlertEventStatus.active && resolvedAt != null) {
      throw const FormatException(
        'An active alert event cannot have a resolution time.',
      );
    }

    if (status == AlertEventStatus.resolved && resolvedAt == null) {
      throw const FormatException(
        'A resolved alert event must have a resolution time.',
      );
    }

    final resolutionTime = resolvedAt;

    if (resolutionTime != null && resolutionTime.isBefore(timestamp)) {
      throw const FormatException(
        'Resolution time cannot precede activation time.',
      );
    }
  }
}
