import 'package:flutter/material.dart';

class FavoritesEmptyState extends StatelessWidget {
  const FavoritesEmptyState({
    super.key,
    required this.onShowAllSignals,
    this.hasFavorites = false,
  });

  final VoidCallback onShowAllSignals;
  final bool hasFavorites;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_border_rounded,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),

            const SizedBox(height: 20),

            Text(
              hasFavorites
                  ? 'Waiting for favorite signals...'
                  : 'No favorite signals',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              hasFavorites
                  ? 'Your favorite signals have not been received yet.'
                  : 'Tap the star next to a CAN signal to add it to your favorites.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            FilledButton.tonal(
              onPressed: onShowAllSignals,
              child: const Text('Show all signals'),
            ),
          ],
        ),
      ),
    );
  }
}
