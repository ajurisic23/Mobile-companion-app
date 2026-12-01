import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

import 'can_signal_gauge.dart';

class CanSignalGaugeGrid extends StatelessWidget {
  const CanSignalGaugeGrid({
    super.key,
    required this.signals,
    this.onFavoriteToggle,
  });

  final List<SignalDisplayData> signals;
  final ValueChanged<String>? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: onFavoriteToggle != null ? 280 : 260,
      ),
      itemCount: signals.length,
      itemBuilder: (context, index) {
        final signal = signals[index];

        return CanSignalGauge(
          key: ValueKey(signal.tag),
          signal: signal,
          onFavoriteToggle: onFavoriteToggle == null
              ? null
              : () => onFavoriteToggle!(signal.tag),
        );
      },
    );
  }
}
