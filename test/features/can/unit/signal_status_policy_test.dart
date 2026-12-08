import 'package:can_core/can_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/can/services/signal_status_policy.dart';

void main() {
  group('SignalStatusPolicy', () {
    const policy = SignalStatusPolicy();
    final now = DateTime.utc(2026, 12, 8, 20);

    test('returns noData when no measurement has been received', () {
      expect(policy.resolve(receivedAt: null, now: now), SignalStatus.noData);
    });

    test('returns live before the stale threshold', () {
      expect(
        policy.resolve(
          receivedAt: now.subtract(const Duration(seconds: 4)),
          now: now,
        ),
        SignalStatus.live,
      );
    });

    test('returns stale at and after the threshold', () {
      for (final seconds in [5, 10]) {
        expect(
          policy.resolve(
            receivedAt: now.subtract(Duration(seconds: seconds)),
            now: now,
          ),
          SignalStatus.stale,
        );
      }
    });

    test('supports a custom stale threshold', () {
      const customPolicy = SignalStatusPolicy(
        staleThreshold: Duration(seconds: 10),
      );

      expect(
        customPolicy.resolve(
          receivedAt: now.subtract(const Duration(seconds: 6)),
          now: now,
        ),
        SignalStatus.live,
      );
    });
  });
}
