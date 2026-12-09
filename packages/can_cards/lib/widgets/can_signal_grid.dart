import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

import 'can_signal_card.dart';

class CanSignalGrid extends StatelessWidget {
  const CanSignalGrid({
    super.key,
    required this.signals,
    this.onFavoriteToggle,
  });

  final List<SignalDisplayData> signals;
  final ValueChanged<String>? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: signals.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: onFavoriteToggle != null ? 270 : 220,
      ),
      itemBuilder: (context, index) {
        final signal = signals[index];

        return CanSignalCard(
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
