import 'dart:async';
import 'package:can_core/can_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/can/models/can_message.dart';
import 'package:mobile_companion_app/features/can/models/can_signal.dart';
import 'package:mobile_companion_app/features/can/services/signal_status_policy.dart';
import 'package:mobile_companion_app/features/can/state/live_signal_store.dart';
import 'package:mobile_companion_app/features/dashboard/services/live_can_signal_source.dart';

CanMessage _message({num value = 1200}) {
  return CanMessage(
    id: 1,
    category: 'known',
    timestamp: 1795472174565,
    variables: [
      CanSignal(
        name: 'Engine speed',
        tag: 'engine_speed',
        type: 'WORD',
        value: value,
        unit: 'rpm',
      ),
    ],
  );
}

void main() {
  test(
    'updates signal status over time and after new measurements',
        () async {
      var now = DateTime.utc(2026, 12, 8, 20);

      final store = LiveSignalStore(now: () => now);
      final source = LiveCanSignalSource(
        store,
        now: () => now,
        statusPolicy: const SignalStatusPolicy(),
      );

      final iterator = StreamIterator<List<SignalDisplayData>>(
        source.signals,
      );

      try {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);

        store.applyMessages([_message()]);

        expect(await iterator.moveNext(), isTrue);

        final firstUpdatedAt = now;

        expect(iterator.current.single.status, SignalStatus.live);
        expect(iterator.current.single.value, '1200');
        expect(
          iterator.current.single.lastUpdatedAt,
          firstUpdatedAt,
        );

        now = now.add(const Duration(seconds: 5));

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current.single.status, SignalStatus.stale);
        expect(iterator.current.single.value, '1200');
        expect(
          iterator.current.single.lastUpdatedAt,
          firstUpdatedAt,
        );

        store.applyMessages([_message(value: 1300)]);

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current.single.status, SignalStatus.live);
        expect(iterator.current.single.value, '1300');
        expect(iterator.current.single.lastUpdatedAt, now);

        store.clear();

        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current, isEmpty);
      } finally {
        await iterator.cancel();
        store.dispose();
      }
    },
    timeout: const Timeout(Duration(seconds: 10)),
  );

  test('stops updates after subscription cancellation', () async {
    final store = LiveSignalStore();
    final source = LiveCanSignalSource(store);

    store.applyMessages([_message()]);

    final emissions = <List<SignalDisplayData>>[];
    final subscription = source.signals.listen(emissions.add);

    try {
      await Future<void>.delayed(Duration.zero);

      expect(emissions, isNotEmpty);

      await subscription.cancel();

      final emissionCount = emissions.length;

      store.applyMessages([_message(value: 1300)]);

      await Future<void>.delayed(
        const Duration(milliseconds: 1100),
      );

      expect(emissions.length, emissionCount);
    } finally {
      await subscription.cancel();
      store.dispose();
    }
  });
}
