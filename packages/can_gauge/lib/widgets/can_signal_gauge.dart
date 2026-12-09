import 'package:flutter/material.dart';
import 'package:can_core/can_core.dart';

import '../utils/gauge_range_resolver.dart';

class CanSignalGauge extends StatelessWidget {
  const CanSignalGauge({
    super.key,
    required this.signal,
    this.onFavoriteToggle,
  });

  final SignalDisplayData signal;
  final VoidCallback? onFavoriteToggle;

  String _formatValue(String rawValue) {
    final value = double.tryParse(rawValue);

    if (value == null || !value.isFinite) {
      return rawValue;
    }

    return _formatNumber(value);
  }

  String _formatNumber(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _fallbackLabel() {
    final unit = signal.unit?.trim().toLowerCase();

    switch (unit) {
      case 'h':
      case 'm':
      case 'km':
      case 'l':
        return 'Numeric value';

      default:
        if (unit == null || unit.isEmpty) {
          return 'Unitless value';
        }

        return 'Numeric value';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final hasData = signal.status != SignalStatus.noData;
    final isLive = signal.status == SignalStatus.live;

    final valueColor = isLive
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;

    final indicatorColor = isLive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    final range = hasData ? GaugeRangeResolver.resolve(signal) : null;

    final value = hasData ? double.tryParse(signal.value) : null;

    final formattedValue = hasData ? _formatValue(signal.value) : '—';

    final hasUnit = hasData && (signal.unit?.trim().isNotEmpty ?? false);

    final progress = range != null && value != null && value.isFinite
        ? range.normalize(value)
        : null;

    final outsideRange =
        range != null &&
        value != null &&
        value.isFinite &&
        (value < range.min || value > range.max);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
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
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),

            const SizedBox(height: 8),

            Flexible(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 110,
                  height: 110,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (progress != null) ...[
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: 1,
                            strokeWidth: 8,
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 8,
                            strokeCap: StrokeCap.round,
                            color: indicatorColor,
                          ),
                        ),
                      ],
                      Padding(
                        padding: EdgeInsets.all(progress != null ? 14 : 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasData && progress == null) ...[
                              Icon(
                                Icons.numbers,
                                color: indicatorColor,
                                size: 24,
                              ),
                              const SizedBox(height: 8),
                            ],
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formattedValue,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: valueColor,
                                ),
                              ),
                            ),
                            if (hasUnit)
                              Text(
                                signal.unit!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: valueColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            if (hasData)
              Text(
                progress != null && range != null
                    ? '${_formatNumber(range.min)} – '
                          '${_formatNumber(range.max)}'
                          '${hasUnit ? ' ${signal.unit}' : ''}'
                    : _fallbackLabel(),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),

            if (outsideRange)
              Text(
                'Outside display range',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),

            const Spacer(),

            Align(
              alignment: Alignment.centerLeft,
              child: SignalStatusIndicator(
                status: signal.status,
                lastUpdatedAt: signal.lastUpdatedAt,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
