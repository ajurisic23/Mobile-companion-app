import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/can/models/can_message.dart';
import 'package:mobile_companion_app/features/can/models/can_signal.dart';
import 'package:mobile_companion_app/features/can/state/live_signal_store.dart';

CanMessage _message({
  String tag = 'engine_speed',
  num value = 1200,
  int timestamp = 1795472174565,
}) {
  return CanMessage(
    id: 1,
    category: 'known',
    timestamp: timestamp,
    variables: [CanSignal(name: tag, tag: tag, type: 'WORD', value: value)],
  );
}

void main() {
  group('LiveSignalStore timestamps', () {
    late DateTime now;
    late LiveSignalStore store;

    setUp(() {
      now = DateTime.utc(2026, 12, 8, 20);
      store = LiveSignalStore(now: () => now);
    });

    tearDown(() {
      store.dispose();
    });

    test('stores message timestamp and local reception time', () {
      store.applyMessages([_message()]);

      final entry = store.getEntry('engine_speed')!;

      expect(entry.timestamp, 1795472174565);
      expect(entry.receivedAt, now);
      expect(entry.value, 1200);
    });

    test('updates reception time even when value stays the same', () {
      store.applyMessages([_message()]);

      final firstReceivedAt = store.getEntry('engine_speed')!.receivedAt;

      now = now.add(const Duration(seconds: 2));

      store.applyMessages([_message()]);

      final entry = store.getEntry('engine_speed')!;

      expect(entry.value, 1200);
      expect(entry.receivedAt, now);
      expect(entry.receivedAt, isNot(firstReceivedAt));
    });

    test('tracks reception time independently for each signal', () {
      store.applyMessages([_message()]);

      final firstReceivedAt = now;

      now = now.add(const Duration(seconds: 3));

      store.applyMessages([_message(tag: 'fuel_level', value: 65)]);

      expect(store.getEntry('engine_speed')!.receivedAt, firstReceivedAt);

      expect(store.getEntry('fuel_level')!.receivedAt, now);
    });

    test('invalid values do not overwrite the last valid measurement', () {
      store.applyMessages([_message()]);

      final firstReceivedAt = now;

      now = now.add(const Duration(seconds: 5));

      for (final invalidValue in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        store.applyMessages([_message(value: invalidValue)]);

        final entry = store.getEntry('engine_speed')!;

        expect(entry.value, 1200);
        expect(entry.receivedAt, firstReceivedAt);
      }
    });
  });
}
