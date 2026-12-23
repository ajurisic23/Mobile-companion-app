import 'package:flutter/material.dart';
import 'package:mobile_companion_app/features/simulator/state/simulator_controller.dart';
import 'package:provider/provider.dart';

class SimulatedDataBanner extends StatelessWidget {
  const SimulatedDataBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isRunning = context.watch<SimulatorController?>()?.isRunning ?? false;
    if (!isRunning) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.science_outlined,
            size: 20,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 8),
          Text(
            'Simulated data',
            style: TextStyle(
              color: scheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}