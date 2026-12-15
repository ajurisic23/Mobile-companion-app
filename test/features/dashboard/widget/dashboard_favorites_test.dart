import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';

import 'package:mobile_companion_app/features/dashboard/generated/can_module_registry.g.dart';
import 'package:mobile_companion_app/features/dashboard/interfaces/can_signal_source.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/screens/dashboard_preview_screen.dart';
import 'package:mobile_companion_app/features/dashboard/state/favorites_controller.dart';
import 'package:mobile_companion_app/features/dashboard/initialization/favorites_initializer.dart';
import 'package:mobile_companion_app/features/dashboard/services/favorites_storage_service.dart';
import '../../../mocks/fake_shared_preferences_async.dart';

class _TestCanSignalSource implements CanSignalSource {
  final _controller = StreamController<List<SignalDisplayData>>();

  @override
  Stream<List<SignalDisplayData>> get signals => _controller.stream;

  void emit(List<SignalDisplayData> signals) {
    _controller.add(signals);
  }

  Future<void> dispose() => _controller.close();
}

const _testSignals = [
  SignalDisplayData(
    tag: 'engine_speed',
    name: 'Engine speed',
    value: '1200',
    unit: 'rpm',
  ),
  SignalDisplayData(
    tag: 'fuel_level',
    name: 'Fuel level',
    value: '65',
    unit: '%',
  ),
];

const _fuelKey = FavoriteSignalKey(
  gatewayHost: '192.168.0.100',
  gatewayPort: 10000,
  canPort: 'can0',
  signalTag: 'fuel_level',
);

Widget _wrap(CanSignalSource source, FavoritesController favorites) {
  return MaterialApp(
    home: Scaffold(
      body: DashboardPreviewScreen(
        signalSource: source,
        views: registeredCanViews,
        favoritesController: favorites,
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can0',
      ),
    ),
  );
}

Finder _favoriteButtonFor(String signalTag) {
  return find.descendant(
    of: find.byKey(ValueKey(signalTag)),
    matching: find.byType(FavoriteToggleButton),
  );
}

Future<void> _toggleFavorite(WidgetTester tester, String signalTag) async {
  await tester.tap(_favoriteButtonFor(signalTag));
  await tester.pumpAndSettle();
}

void main() {
  group('Dashboard favorites integration', () {
    late _TestCanSignalSource source;
    late FavoritesController favorites;

    setUp(() {
      source = _TestCanSignalSource();
      favorites = FavoritesController();
    });

    tearDown(() async {
      await source.dispose();
      favorites.dispose();
    });

    Future<void> startDashboard(WidgetTester tester) async {
      await tester.pumpWidget(_wrap(source, favorites));

      source.emit(_testSignals);
      await tester.pumpAndSettle();
    }

    testWidgets('marks a signal as favorite and moves it to the beginning', (
      tester,
    ) async {
      await startDashboard(tester);

      expect(
        tester.getTopLeft(find.text('Engine speed')).dx,
        lessThan(tester.getTopLeft(find.text('Fuel level')).dx),
      );

      await _toggleFavorite(tester, 'fuel_level');

      expect(favorites.isFavorite(_fuelKey), isTrue);

      expect(
        tester
            .widget<FavoriteToggleButton>(_favoriteButtonFor('fuel_level'))
            .isFavorite,
        isTrue,
      );

      expect(
        tester.getTopLeft(find.text('Fuel level')).dx,
        lessThan(tester.getTopLeft(find.text('Engine speed')).dx),
      );
    });

    testWidgets('displays only favorite signals when the filter is selected', (
      tester,
    ) async {
      await startDashboard(tester);

      await _toggleFavorite(tester, 'fuel_level');

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      expect(find.text('Fuel level'), findsOneWidget);
      expect(find.text('Engine speed'), findsNothing);

      await tester.tap(find.text('All signals'));
      await tester.pumpAndSettle();

      expect(find.text('Fuel level'), findsOneWidget);
      expect(find.text('Engine speed'), findsOneWidget);
    });

    testWidgets('shows the empty state after removing the last favorite', (
      tester,
    ) async {
      await startDashboard(tester);

      await _toggleFavorite(tester, 'fuel_level');

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      await _toggleFavorite(tester, 'fuel_level');

      expect(favorites.favorites, isEmpty);
      expect(find.text('No favorite signals'), findsOneWidget);
      expect(find.text('Fuel level'), findsNothing);
      expect(find.text('Engine speed'), findsNothing);

      await tester.tap(find.text('Show all signals'));
      await tester.pumpAndSettle();

      expect(find.text('Fuel level'), findsOneWidget);
      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('No favorite signals'), findsNothing);

      expect(
        tester
            .widget<FavoriteToggleButton>(_favoriteButtonFor('fuel_level'))
            .isFavorite,
        isFalse,
      );
    });

    testWidgets(
      'preserves favorites and the filter across visualization modules',
      (tester) async {
        await startDashboard(tester);

        await _toggleFavorite(tester, 'fuel_level');

        await tester.tap(find.text('Favorites'));
        await tester.pumpAndSettle();

        for (final view in registeredCanViews) {
          await tester.tap(find.byIcon(view.icon));
          await tester.pumpAndSettle();

          final selector = tester.widget<SegmentedButton<String>>(
            find.byType(SegmentedButton<String>),
          );

          expect(selector.selected, {view.id});

          expect(find.text('Fuel level'), findsOneWidget);
          expect(find.text('Engine speed'), findsNothing);

          expect(
            tester
                .widget<FavoriteToggleButton>(_favoriteButtonFor('fuel_level'))
                .isFavorite,
            isTrue,
          );

          expect(favorites.isFavorite(_fuelKey), isTrue);
        }
      },
    );

    testWidgets('preserves favorites when new CAN values arrive', (
      tester,
    ) async {
      await startDashboard(tester);

      await _toggleFavorite(tester, 'fuel_level');

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      source.emit(const [
        SignalDisplayData(
          tag: 'engine_speed',
          name: 'Engine speed',
          value: '1800',
          unit: 'rpm',
        ),
        SignalDisplayData(
          tag: 'fuel_level',
          name: 'Fuel level',
          value: '72',
          unit: '%',
        ),
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Fuel level'), findsOneWidget);
      expect(find.textContaining('72'), findsOneWidget);
      expect(find.textContaining('65'), findsNothing);
      expect(find.text('Engine speed'), findsNothing);

      expect(favorites.isFavorite(_fuelKey), isTrue);

      expect(
        tester
            .widget<FavoriteToggleButton>(_favoriteButtonFor('fuel_level'))
            .isFavorite,
        isTrue,
      );
    });

    testWidgets('displays previously stored favorite signals', (tester) async {
      final preferences = FakeSharedPreferencesAsync();

      final storageService = FavoritesStorageService(preferences: preferences);

      await storageService.saveFavorites({_fuelKey});

      final initialized = await FavoritesInitializer.initialize(
        storageService: storageService,
      );

      favorites.dispose();

      favorites = FavoritesController(
        storageService: initialized.storage,
        initialFavorites: initialized.favorites,
      );

      await startDashboard(tester);

      expect(favorites.isFavorite(_fuelKey), isTrue);

      expect(
        tester
            .widget<FavoriteToggleButton>(_favoriteButtonFor('fuel_level'))
            .isFavorite,
        isTrue,
      );

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      expect(find.text('Fuel level'), findsOneWidget);
      expect(find.text('Engine speed'), findsNothing);
    });
  });
}
