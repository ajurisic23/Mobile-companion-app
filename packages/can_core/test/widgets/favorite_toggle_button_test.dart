import 'package:can_core/can_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpButton(
    WidgetTester tester, {
    required bool isFavorite,
    VoidCallback? onPressed,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FavoriteToggleButton(
            isFavorite: isFavorite,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }

  group('FavoriteToggleButton', () {
    testWidgets('displays correct appearance for non-favorite signal', (
      tester,
    ) async {
      await pumpButton(tester, isFavorite: false, onPressed: () {});

      final finder = find.byIcon(Icons.star_border_rounded);
      final icon = tester.widget<Icon>(finder);
      final context = tester.element(finder);

      expect(finder, findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);

      expect(icon.color, Theme.of(context).colorScheme.onSurfaceVariant);

      expect(find.byTooltip('Add to favorites'), findsOneWidget);
    });

    testWidgets('displays correct appearance for favorite signal', (
      tester,
    ) async {
      await pumpButton(tester, isFavorite: true, onPressed: () {});

      final finder = find.byIcon(Icons.star_rounded);
      final icon = tester.widget<Icon>(finder);

      expect(finder, findsOneWidget);
      expect(find.byIcon(Icons.star_border_rounded), findsNothing);
      expect(icon.color, Colors.amber);

      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    });

    testWidgets('invokes callback once in both favorite states', (
      tester,
    ) async {
      for (final isFavorite in [false, true]) {
        var calls = 0;

        await pumpButton(
          tester,
          isFavorite: isFavorite,
          onPressed: () => calls++,
        );

        await tester.tap(find.byType(IconButton));
        await tester.pump();

        expect(calls, 1);
      }
    });

    testWidgets('is disabled when callback is not provided', (tester) async {
      await pumpButton(tester, isFavorite: false);

      final button = tester.widget<IconButton>(find.byType(IconButton));

      expect(button.onPressed, isNull);
    });

    testWidgets('updates icon and tooltip when state changes', (tester) async {
      var isFavorite = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return FavoriteToggleButton(
                  isFavorite: isFavorite,
                  onPressed: () {
                    setState(() {
                      isFavorite = !isFavorite;
                    });
                  },
                );
              },
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      expect(isFavorite, isTrue);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      expect(find.byTooltip('Remove from favorites'), findsOneWidget);

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      expect(isFavorite, isFalse);

      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);

      expect(find.byTooltip('Add to favorites'), findsOneWidget);
    });
  });
}
