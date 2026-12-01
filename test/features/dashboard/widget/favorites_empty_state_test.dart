import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/widgets/favorites_empty_state.dart';

void main() {
  Future<void> pumpEmptyState(
    WidgetTester tester, {
    bool hasFavorites = false,
    VoidCallback? onShowAllSignals,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FavoritesEmptyState(
            hasFavorites: hasFavorites,
            onShowAllSignals: onShowAllSignals ?? () {},
          ),
        ),
      ),
    );
  }

  group('FavoritesEmptyState', () {
    testWidgets('displays correct content when no favorites exist', (
      tester,
    ) async {
      await pumpEmptyState(tester);

      expect(find.text('No favorite signals'), findsOneWidget);

      expect(
        find.text(
          'Tap the star next to a CAN signal to add it to your favorites.',
        ),
        findsOneWidget,
      );

      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);

      expect(
        find.widgetWithText(FilledButton, 'Show all signals'),
        findsOneWidget,
      );

      expect(find.text('Waiting for favorite signals...'), findsNothing);
    });

    testWidgets('updates content when waiting for existing favorites', (
      tester,
    ) async {
      await pumpEmptyState(tester, hasFavorites: false);

      expect(find.text('No favorite signals'), findsOneWidget);

      await pumpEmptyState(tester, hasFavorites: true);

      expect(find.text('Waiting for favorite signals...'), findsOneWidget);

      expect(
        find.text('Your favorite signals have not been received yet.'),
        findsOneWidget,
      );

      expect(find.text('No favorite signals'), findsNothing);

      expect(
        find.text(
          'Tap the star next to a CAN signal to add it to your favorites.',
        ),
        findsNothing,
      );
    });

    testWidgets('show all signals invokes callback in both states', (
      tester,
    ) async {
      for (final hasFavorites in [false, true]) {
        var calls = 0;

        await pumpEmptyState(
          tester,
          hasFavorites: hasFavorites,
          onShowAllSignals: () => calls++,
        );

        await tester.tap(find.text('Show all signals'));
        await tester.pump();

        expect(calls, 1);
      }
    });

    testWidgets('does not overflow in a small available area', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 240));

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
      });

      await pumpEmptyState(tester);

      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Show all signals'));
      await tester.pumpAndSettle();

      expect(find.text('Show all signals').hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
