import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';

void main() {
  Widget wrap({required SignalStatus status, DateTime? lastUpdatedAt}) {
    return MaterialApp(
      home: Scaffold(
        body: SignalStatusIndicator(
          status: status,
          lastUpdatedAt: lastUpdatedAt,
        ),
      ),
    );
  }

  group('SignalStatusIndicator', () {
    testWidgets('displays live status and last update time', (tester) async {
      await tester.pumpWidget(
        wrap(
          status: SignalStatus.live,
          lastUpdatedAt: DateTime(2026, 12, 9, 9, 5, 3),
        ),
      );

      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Updated: 09:05:03'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('displays stale status and last valid update time', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          status: SignalStatus.stale,
          lastUpdatedAt: DateTime(2026, 12, 9, 10, 15, 24),
        ),
      );

      expect(find.text('Stale'), findsOneWidget);
      expect(find.text('Updated: 10:15:24'), findsOneWidget);
      expect(find.byIcon(Icons.access_time), findsOneWidget);
    });

    testWidgets('displays no data without an update time', (tester) async {
      await tester.pumpWidget(wrap(status: SignalStatus.noData));

      expect(find.text('No data'), findsOneWidget);
      expect(find.text('Updated: —'), findsOneWidget);
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    });
  });
}
