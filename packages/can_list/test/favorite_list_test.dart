import 'package:can_list/can_list.dart';
import 'package:can_core/can_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const signals = [
    SignalDisplayData(
      tag: 'engine_speed',
      name: 'Engine speed',
      value: '1244',
      unit: 'rpm',
      isFavorite: true,
    ),
    SignalDisplayData(
      tag: 'vehicle_speed',
      name: 'Vehicle speed',
      value: '60',
      unit: 'km/h',
    ),
  ];

  Future<void> pumpList(
    WidgetTester tester, {
    List<SignalDisplayData> data = signals,
    ValueChanged<String>? onFavoriteToggle,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CanListView().buildView(
            data,
            onFavoriteToggle: onFavoriteToggle,
          ),
        ),
      ),
    );
  }

  group('List favorites', () {
    testWidgets('displays signal data and correct favorite buttons', (
      tester,
    ) async {
      await pumpList(tester, onFavoriteToggle: (_) {});

      expect(find.byType(FavoriteToggleButton), findsNWidgets(2));

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('1244 rpm'), findsOneWidget);
      expect(find.text('Vehicle speed'), findsOneWidget);
      expect(find.text('60 km/h'), findsOneWidget);
    });

    testWidgets('passes correct signal tags when toggling favorites', (
      tester,
    ) async {
      final receivedTags = <String>[];

      await pumpList(tester, onFavoriteToggle: receivedTags.add);

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pump();

      expect(receivedTags, ['vehicle_speed']);

      await tester.tap(find.byTooltip('Remove from favorites'));
      await tester.pump();

      expect(receivedTags, ['vehicle_speed', 'engine_speed']);
    });

    testWidgets('supports disabled favorites and empty signal lists', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.byType(FavoriteToggleButton), findsNothing);

      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('Vehicle speed'), findsOneWidget);

      await pumpList(tester, data: [], onFavoriteToggle: (_) {});

      expect(find.byType(FavoriteToggleButton), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('updates favorite state and preserves incoming order', (
      tester,
    ) async {
      await pumpList(tester, onFavoriteToggle: (_) {});

      await pumpList(
        tester,
        data: [
          signals.first.copyWith(isFavorite: false),
          signals.last.copyWith(isFavorite: true),
        ],
        onFavoriteToggle: (_) {},
      );

      final buttons = tester
          .widgetList<FavoriteToggleButton>(find.byType(FavoriteToggleButton))
          .toList();

      expect(buttons.first.isFavorite, isFalse);
      expect(buttons.last.isFavorite, isTrue);

      await pumpList(
        tester,
        data: signals.reversed.toList(),
        onFavoriteToggle: (_) {},
      );

      final vehiclePosition = tester.getTopLeft(find.text('Vehicle speed'));

      final enginePosition = tester.getTopLeft(find.text('Engine speed'));

      expect(vehiclePosition.dy, lessThan(enginePosition.dy));
    });

    testWidgets('handles long signal name on narrow screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
      });

      const longName = 'Driver’s demand engine – percent torque';

      await pumpList(
        tester,
        data: const [
          SignalDisplayData(
            tag: 'driver_demand_torque',
            name: longName,
            value: '12',
            unit: '%',
            isFavorite: true,
          ),
        ],
        onFavoriteToggle: (_) {},
      );

      expect(find.text(longName), findsOneWidget);
      expect(find.text('12 %'), findsOneWidget);

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
