import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

class CanSignalList extends StatelessWidget {
  const CanSignalList({
    super.key,
    required this.signals,
    this.onFavoriteToggle,
  });

  final List<SignalDisplayData> signals;
  final ValueChanged<String>? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: signals.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final signal = signals[index];

        final hasData = signal.status != SignalStatus.noData;

        final hasUnit =
            hasData && signal.unit != null && signal.unit!.trim().isNotEmpty;

        final valueColor = signal.status == SignalStatus.live
            ? theme.colorScheme.onSurface
            : theme.colorScheme.onSurfaceVariant;

        final valueText = Text(
          !hasData
              ? '—'
              : hasUnit
              ? '${signal.value} ${signal.unit}'
              : signal.value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        );

        return Card(
          key: ValueKey(signal.tag),
          child: ListTile(
            title: Text(
              signal.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onFavoriteToggle != null) ...[
                    valueText,
                    const SizedBox(height: 4),
                  ],
                  SignalStatusIndicator(
                    status: signal.status,
                    lastUpdatedAt: signal.lastUpdatedAt,
                  ),
                ],
              ),
            ),
            trailing: onFavoriteToggle != null
                ? FavoriteToggleButton(
                    isFavorite: signal.isFavorite,
                    onPressed: () => onFavoriteToggle!(signal.tag),
                  )
                : valueText,
          ),
        );
      },
    );
  }
}
