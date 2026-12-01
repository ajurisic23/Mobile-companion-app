import 'package:flutter/material.dart';

import '../models/favorites_filter_mode.dart';

class FavoritesFilter extends StatelessWidget {
  const FavoritesFilter({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final FavoritesFilterMode selected;
  final ValueChanged<FavoritesFilterMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: _buildOption(
            theme: theme,
            label: 'All signals',
            mode: FavoritesFilterMode.all,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: _buildOption(
            theme: theme,
            label: 'Favorites',
            mode: FavoritesFilterMode.favorites,
            icon: Icons.star_border_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildOption({
    required ThemeData theme,
    required String label,
    required FavoritesFilterMode mode,
    IconData? icon,
  }) {
    final isSelected = selected == mode;

    final color = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: () => onChanged(mode),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
