import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/alerts/models/alert_event_model.dart';
import 'package:mobile_companion_app/features/alerts/models/alert_rule_model.dart';

void main() {
  const rule = AlertRule(
    id: 'rule-1',
    gatewayId: '192.168.0.100:10000',
    signalName: 'Coolant Temp',
    operator: AlertOperator.greaterThan,
    threshold: 100,
    severity: AlertSeverity.critical,
  );

  final timestamp = DateTime.utc(2026, 12, 14, 12);
  final resolutionTime = timestamp.add(const Duration(seconds: 10));

  AlertEvent createEvent() {
    return AlertEvent.fromRule(
      id: 'event-1',
      rule: rule,
      signalTag: 'coolant_temp',
      canPort: 'can0',
      value: 105,
      unit: '°C',
      timestamp: timestamp,
    );
  }

  group('AlertEvent', () {
    test('creates an event from an existing rule', () {
      final event = createEvent();

      expect(event.id, 'event-1');
      expect(event.ruleId, rule.id);
      expect(event.gatewayId, rule.gatewayId);
      expect(event.signalName, rule.signalName);
      expect(event.signalTag, 'coolant_temp');
      expect(event.canPort, 'can0');
      expect(event.value, 105);
      expect(event.unit, '°C');
      expect(event.operator, rule.operator);
      expect(event.threshold, rule.threshold);
      expect(event.severity, rule.severity);
      expect(event.timestamp, timestamp);
      expect(event.status, AlertEventStatus.active);
      expect(event.isAcknowledged, isFalse);
      expect(event.resolvedAt, isNull);
    });

    test('preserves event data during JSON round trip', () {
      final active = createEvent();

      final resolved = active.copyWith(
        status: AlertEventStatus.resolved,
        isAcknowledged: true,
        resolvedAt: resolutionTime,
      );

      for (final event in [active, resolved]) {
        final restored = AlertEvent.fromJson(event.toJson());

        expect(restored.toJson(), equals(event.toJson()));
      }
    });

    test('acknowledges and resolves an event independently', () {
      final event = createEvent();

      final acknowledged = event.copyWith(isAcknowledged: true);

      expect(acknowledged.status, AlertEventStatus.active);
      expect(acknowledged.isAcknowledged, isTrue);
      expect(acknowledged.resolvedAt, isNull);

      final resolved = acknowledged.copyWith(
        status: AlertEventStatus.resolved,
        resolvedAt: resolutionTime,
      );

      expect(
        resolved.toJson(),
        equals({
          ...event.toJson(),
          'status': AlertEventStatus.resolved.name,
          'isAcknowledged': true,
          'resolvedAt': resolutionTime.toIso8601String(),
        }),
      );

      expect(event.status, AlertEventStatus.active);
      expect(event.isAcknowledged, isFalse);
    });

    test('rejects invalid event data', () {
      final json = createEvent().toJson();

      final invalidChanges = <Map<String, dynamic>>[
        {'id': ''},
        {'value': double.nan},
        {'threshold': double.infinity},
        {'resolvedAt': resolutionTime.toIso8601String()},
        {'status': AlertEventStatus.resolved.name},
        {
          'status': AlertEventStatus.resolved.name,
          'resolvedAt': timestamp
              .subtract(const Duration(seconds: 1))
              .toIso8601String(),
        },
      ];

      for (final changes in invalidChanges) {
        expect(
          () => AlertEvent.fromJson({...json, ...changes}),
          throwsFormatException,
          reason: 'Invalid event data: $changes',
        );
      }
    });
  });
}
