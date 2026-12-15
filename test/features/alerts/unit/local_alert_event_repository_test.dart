import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/alerts/models/alert_event_model.dart';
import 'package:mobile_companion_app/features/alerts/models/alert_rule_model.dart';
import 'package:mobile_companion_app/features/alerts/services/local_alert_event_repository.dart';

import '../../../mocks/fake_shared_preferences_async.dart';

void main() {
  late FakeSharedPreferencesAsync preferences;
  late LocalAlertEventRepository repository;

  const storageKey = LocalAlertEventRepository.storageKey;

  const rule = AlertRule(
    id: 'rule-1',
    gatewayId: '192.168.0.100:10000',
    signalName: 'Coolant Temp',
    operator: AlertOperator.greaterThan,
    threshold: 100,
    severity: AlertSeverity.critical,
  );

  final timestamp = DateTime.utc(2026, 12, 14, 12);

  AlertEvent createEvent(String id) {
    return AlertEvent.fromRule(
      id: id,
      rule: rule,
      signalTag: 'coolant_temp',
      canPort: 'can0',
      value: 105,
      unit: '°C',
      timestamp: timestamp,
    );
  }

  setUp(() {
    preferences = FakeSharedPreferencesAsync();

    repository = LocalAlertEventRepository(preferences: preferences);
  });

  group('LocalAlertEventRepository', () {
    test('returns empty list when no events are stored', () async {
      final events = await repository.getAll();

      expect(events, isEmpty);
    });

    test('restores saved events through a new repository instance', () async {
      final event = createEvent('event-1');

      await repository.save(event);

      final newRepository = LocalAlertEventRepository(preferences: preferences);

      final restored = await newRepository.getAll();

      expect(restored, hasLength(1));
      expect(restored.single.toJson(), event.toJson());
    });

    test('updates an existing event without creating duplicates', () async {
      final event = createEvent('event-1');
      final otherEvent = createEvent('event-2');

      await repository.save(event);
      await repository.save(otherEvent);
      await repository.save(event);

      final updatedEvent = event.copyWith(
        status: AlertEventStatus.resolved,
        isAcknowledged: true,
        resolvedAt: timestamp.add(const Duration(seconds: 10)),
      );

      await repository.save(updatedEvent);

      final restored = await repository.getAll();

      expect(restored, hasLength(2));
      expect(
        restored.map((event) => event.toJson()),
        unorderedEquals([updatedEvent.toJson(), otherEvent.toJson()]),
      );
    });

    test('preserves all events during concurrent saves', () async {
      final events = [
        createEvent('event-1'),
        createEvent('event-2'),
        createEvent('event-3'),
      ];

      final pendingSaves = Future.wait(events.map(repository.save));

      final restored = await repository.getAll();

      await pendingSaves;

      expect(restored, hasLength(3));
      expect(
        restored.map((event) => event.toJson()),
        unorderedEquals(events.map((event) => event.toJson())),
      );
    });

    test('preserves valid events among invalid stored entries', () async {
      final firstEvent = createEvent('event-1');
      final secondEvent = createEvent('event-2');

      await preferences.setStringList(storageKey, [
        'invalid json',
        jsonEncode(firstEvent.toJson()),
        jsonEncode(null),
        jsonEncode([1, 2, 3]),
        jsonEncode({...firstEvent.toJson(), 'id': ''}),
        jsonEncode({...firstEvent.toJson(), 'value': 'invalid'}),
        jsonEncode({...firstEvent.toJson(), 'severity': 'unknown'}),
        jsonEncode(secondEvent.toJson()),
      ]);

      final restored = await repository.getAll();

      expect(restored, hasLength(2));
      expect(
        restored.map((event) => event.toJson()),
        unorderedEquals([firstEvent.toJson(), secondEvent.toJson()]),
      );
    });
    test('recovers after a failed save without losing stored events', () async {
      final firstEvent = createEvent('event-1');
      final secondEvent = createEvent('event-2');

      await repository.save(firstEvent);

      preferences.failOnWrite = true;

      await expectLater(repository.save(secondEvent), throwsStateError);

      preferences.failOnWrite = false;

      final restored = await repository.getAll();

      expect(restored, hasLength(1));
      expect(restored.single.toJson(), firstEvent.toJson());

      await repository.save(secondEvent);

      final events = await repository.getAll();

      expect(events, hasLength(2));
      expect(
        events.map((event) => event.toJson()),
        unorderedEquals([firstEvent.toJson(), secondEvent.toJson()]),
      );
    });
  });
}
