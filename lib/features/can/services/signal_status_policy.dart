import 'package:can_core/can_core.dart';

class SignalStatusPolicy {
  const SignalStatusPolicy({this.staleThreshold = const Duration(seconds: 5)});

  final Duration staleThreshold;

  SignalStatus resolve({required DateTime? receivedAt, required DateTime now}) {
    if (receivedAt == null) {
      return SignalStatus.noData;
    }

    final elapsed = now.difference(receivedAt);

    if (elapsed >= staleThreshold) {
      return SignalStatus.stale;
    }

    return SignalStatus.live;
  }
}
