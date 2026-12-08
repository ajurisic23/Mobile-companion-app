import 'dart:async';

import 'package:can_core/can_core.dart';

import '../../can/services/signal_status_policy.dart';
import '../../can/state/live_signal_store.dart';
import '../interfaces/can_signal_source.dart';

class LiveCanSignalSource implements CanSignalSource {
  LiveCanSignalSource(
    this._signalStore, {
    this._statusPolicy = const SignalStatusPolicy(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LiveSignalStore _signalStore;
  final SignalStatusPolicy _statusPolicy;
  final DateTime Function() _now;

  static const _refreshInterval = Duration(seconds: 1);

  List<SignalDisplayData> _mapSignals() {
    final now = _now();

    return _signalStore.entriesByTag.values
        .map((entry) {
          final signal = entry.signal;

          return SignalDisplayData(
            tag: signal.tag,
            name: signal.name,
            value: signal.value.toString(),
            unit: signal.unit,
            lastUpdatedAt: entry.receivedAt,
            status: _statusPolicy.resolve(
              receivedAt: entry.receivedAt,
              now: now,
            ),
          );
        })
        .toList(growable: false);
  }

  @override
  Stream<List<SignalDisplayData>> get signals {
    late final StreamController<List<SignalDisplayData>> controller;
    Timer? refreshTimer;

    void emitSignals() {
      controller.add(_mapSignals());
    }

    controller = StreamController<List<SignalDisplayData>>(
      onListen: () {
        _signalStore.addListener(emitSignals);
        emitSignals();

        refreshTimer = Timer.periodic(_refreshInterval, (_) {
          if (_signalStore.entriesByTag.isNotEmpty) {
            emitSignals();
          }
        });
      },
      onCancel: () {
        refreshTimer?.cancel();
        _signalStore.removeListener(emitSignals);
      },
    );

    return controller.stream;
  }
}
