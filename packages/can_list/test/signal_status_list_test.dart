import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';
import 'package:can_list/can_list.dart';

void main() {
  Widget wrap(SignalDisplayData signal) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            height: 480,
            child: CanSignalList(signals: [signal], onFavoriteToggle: (_) {}),
          ),
        ),
      ),
    );
  }

  group('CanSignalList status', () {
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
      expect(find.text('1244 rpm'), findsOneWidget);
      expect(find.text('Stale'), findsNothing);
      expect(find.textContaining('Updated:'), findsNothing);

      final valueWidget = tester.widget<Text>(find.text('1244 rpm'));

      final theme = Theme.of(tester.element(find.byType(CanSignalList)));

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

      expect(find.text('0 rpm'), findsNothing);
      expect(find.text('0'), findsNothing);
      expect(find.textContaining('rpm'), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });
}
