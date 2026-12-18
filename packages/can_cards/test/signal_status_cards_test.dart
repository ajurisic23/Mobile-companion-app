import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';
import 'package:can_cards/can_cards.dart';

void main() {
  Widget wrap(SignalDisplayData signal) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 160,
            height: 220,
            child: CanSignalCard(signal: signal, onFavoriteToggle: () {}),
          ),
        ),
      ),
    );
  }

  group('CanSignalCard status', () {
    testWidgets('displays stale signal with last valid value', (tester) async {
      final signal = SignalDisplayData(
        tag: 'engine_speed',
        name: 'Engine speed',
        value: '1244',
        unit: 'rpm',
        status: SignalStatus.stale,
        lastUpdatedAt: DateTime(2026, 12, 9, 10, 15, 24),
      );

      await tester.pumpWidget(wrap(signal));

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('1244'), findsOneWidget);
      expect(find.text('rpm'), findsOneWidget);
      expect(find.text('Stale'), findsNothing);
      expect(find.textContaining('Updated:'), findsNothing);

      final valueWidget = tester.widget<Text>(find.text('1244'));
      final theme = Theme.of(tester.element(find.byType(CanSignalCard)));

      expect(valueWidget.style?.color, theme.colorScheme.onSurfaceVariant);

      expect(tester.takeException(), isNull);
    });

    testWidgets('does not display measurement when data is missing', (
      tester,
    ) async {
      const signal = SignalDisplayData(
        tag: 'engine_speed',
        name: 'Engine speed',
        value: '0',
        unit: 'rpm',
        status: SignalStatus.noData,
      );

      await tester.pumpWidget(wrap(signal));

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('No data'), findsNothing);
      expect(find.text('—'), findsOneWidget);
      expect(find.textContaining('Updated:'), findsNothing);

      expect(find.text('0'), findsNothing);
      expect(find.text('rpm'), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });
}
