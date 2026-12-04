import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorites_filter_mode.dart';
import 'package:mobile_companion_app/features/dashboard/widgets/favorites_filter.dart';

void main() {
  Future<void> pumpFilter(
    WidgetTester tester, {
    FavoritesFilterMode selected = FavoritesFilterMode.all,
    ValueChanged<FavoritesFilterMode>? onChanged,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FavoritesFilter(
            selected: selected,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );
  }

  group('FavoritesFilter', () {
    testWidgets('displays both filter options and star icon', (tester) async {
      await pumpFilter(tester);

      expect(find.text('All signals'), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);

      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);
    });

    testWidgets('applies correct styling in both selection modes', (
      tester,
    ) async {
      for (final selected in FavoritesFilterMode.values) {
        await pumpFilter(tester, selected: selected);

        final allFinder = find.text('All signals');
        final favoritesFinder = find.text('Favorites');

        final allText = tester.widget<Text>(allFinder);
        final favoritesText = tester.widget<Text>(favoritesFinder);

        final theme = Theme.of(tester.element(allFinder));
        final allSelected = selected == FavoritesFilterMode.all;

        expect(
          allText.style?.fontWeight,
          allSelected ? FontWeight.w600 : FontWeight.normal,
        );

        expect(
          favoritesText.style?.fontWeight,
          allSelected ? FontWeight.normal : FontWeight.w600,
        );

        expect(
          allText.style?.color,
          allSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        );

        expect(
          favoritesText.style?.color,
          allSelected
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.primary,
        );
      }
    });

    testWidgets('invokes correct callback for both filter options', (
      tester,
    ) async {
      final receivedModes = <FavoritesFilterMode>[];

      await pumpFilter(tester, onChanged: receivedModes.add);

      await tester.tap(find.text('Favorites'));
      await tester.pump();

      expect(receivedModes, [FavoritesFilterMode.favorites]);

      await pumpFilter(
        tester,
        selected: FavoritesFilterMode.favorites,
        onChanged: receivedModes.add,
      );

      await tester.tap(find.text('All signals'));
      await tester.pump();

      expect(receivedModes, [
        FavoritesFilterMode.favorites,
        FavoritesFilterMode.all,
      ]);
    });

    testWidgets('updates selected appearance when state changes', (
      tester,
    ) async {
      var selected = FavoritesFilterMode.all;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return FavoritesFilter(
                  selected: selected,
                  onChanged: (mode) {
                    setState(() {
                      selected = mode;
                    });
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      expect(selected, FavoritesFilterMode.favorites);

      expect(
        tester.widget<Text>(find.text('Favorites')).style?.fontWeight,
        FontWeight.w600,
      );

      await tester.tap(find.text('All signals'));
      await tester.pumpAndSettle();

      expect(selected, FavoritesFilterMode.all);

      expect(
        tester.widget<Text>(find.text('All signals')).style?.fontWeight,
        FontWeight.w600,
      );
    });

    testWidgets('does not overflow on a narrow screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
      });

      await pumpFilter(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('All signals'), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);
    });
  });
}
