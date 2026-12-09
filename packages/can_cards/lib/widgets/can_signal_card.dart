import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

class CanSignalCard extends StatelessWidget {
  const CanSignalCard({super.key, required this.signal, this.onFavoriteToggle});

  final SignalDisplayData signal;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final hasData = signal.status != SignalStatus.noData;
    final hasUnit =
        hasData && signal.unit != null && signal.unit!.trim().isNotEmpty;

    final valueColor = signal.status == SignalStatus.live
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            if (onFavoriteToggle != null)
              Align(
                alignment: Alignment.topRight,
                child: FavoriteToggleButton(
                  isFavorite: signal.isFavorite,
                  onPressed: onFavoriteToggle,
                ),
              ),

            SizedBox(
              width: double.infinity,
              child: Tooltip(
                message: signal.name,
                child: Text(
                  signal.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),

            const SizedBox(height: 8),

            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hasData ? signal.value : '—',
                    maxLines: 1,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: valueColor,
                    ),
                  ),
                ),
                if (hasUnit)
                  Text(
                    signal.unit!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: valueColor,
                    ),
                  ),
              ],
            ),

            const Spacer(),

            SignalStatusIndicator(
              status: signal.status,
              lastUpdatedAt: signal.lastUpdatedAt,
            ),
          ],
        ),
      ),
    );
  }
}
