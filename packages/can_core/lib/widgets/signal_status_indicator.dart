import 'package:flutter/material.dart';

import '../models/signal_status.dart';

class SignalStatusIndicator extends StatelessWidget {
  const SignalStatusIndicator({
    super.key,
    required this.status,
    required this.lastUpdatedAt,
  });

  final SignalStatus status;
  final DateTime? lastUpdatedAt;

  String _formatTime(DateTime? timestamp) {
    if (timestamp == null) {
      return '—';
    }

    final local = timestamp.toLocal();

    final hours = local.hour.toString().padLeft(2, '0');
    final minutes = local.minute.toString().padLeft(2, '0');
    final seconds = local.second.toString().padLeft(2, '0');

    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, color, icon) = switch (status) {
      SignalStatus.live => (
        'Live',
        theme.colorScheme.primary,
        Icons.check_circle_outline,
      ),
      SignalStatus.stale => (
        'Stale',
        theme.colorScheme.tertiary,
        Icons.access_time,
      ),
      SignalStatus.noData => (
        'No data',
        theme.colorScheme.onSurfaceVariant,
        Icons.remove_circle_outline,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Updated: ${_formatTime(lastUpdatedAt)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
