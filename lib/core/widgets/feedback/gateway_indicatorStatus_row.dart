import 'package:flutter/material.dart';

class GatewayStatusRow extends StatelessWidget {
  const GatewayStatusRow({
    super.key,
    required this.host,
    this.statusText,
    this.isActive,
    this.isLoading = false,
  });

  final String host;
  final String? statusText;
  final bool? isActive;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final Widget indicator;
    if (isLoading) {
      indicator = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 6),
          Text(
            statusText ?? 'Checking...',
            style: textTheme.bodySmall,
          ),
        ],
      );
    } else {
      final active = isActive ?? false;
      final color = active ? scheme.primary : scheme.error;
      indicator = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle_outline : Icons.error_outline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            statusText ?? (active ? 'Active' : 'Unavailable'),
            style: textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(host, style: textTheme.bodyMedium),
        indicator,
      ],
    );
  }
}
