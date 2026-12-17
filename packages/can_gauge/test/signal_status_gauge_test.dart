import 'package:can_gauge/widgets/can_signal_gauge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';

void main() {
  Widget wrap(SignalDisplayData signal) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 160,
            height: 250,
            child: CanSignalGauge(signal: signal, onFavoriteToggle: () {}),
          ),
        ),
      ),
    );
  }

  group('CanSignalGauge status', () {
    testWidgets('displays stale signal with muted gauge and value', (
      tester,
    ) async {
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

      final theme = Theme.of(tester.element(find.byType(CanSignalGauge)));

      final valueWidget = tester.widget<Text>(find.text('1244'));

      expect(valueWidget.style?.color, theme.colorScheme.onSurfaceVariant);

      final indicators = tester
          .widgetList<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .toList();

      expect(indicators, hasLength(2));

      final progressIndicator = indicators.singleWhere(
        (indicator) => indicator.value != 1.0,
      );

      expect(progressIndicator.value, closeTo(1244 / 3000, 0.0001));

      expect(progressIndicator.color, theme.colorScheme.onSurfaceVariant);

      expect(tester.takeException(), isNull);
    });

    testWidgets('does not display gauge measurement when data is missing', (
      tester,
    ) async {
      const signal = SignalDisplayData(
        tag: 'engine_speed',
        name: 'Engine speed',
        value: '4000',
        unit: 'rpm',
        status: SignalStatus.noData,
      );

      await tester.pumpWidget(wrap(signal));

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('No data'), findsNothing);
      expect(find.text('—'), findsOneWidget);
      expect(find.textContaining('Updated:'), findsNothing);

      expect(find.text('4000'), findsNothing);
      expect(find.textContaining('rpm'), findsNothing);

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.text('Outside display range'), findsNothing);

      expect(find.byIcon(Icons.numbers), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });
}
