import 'package:can_core/can_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorites_filter_mode.dart';
import 'package:mobile_companion_app/features/dashboard/services/favorite_signals_presenter.dart';
import 'package:mobile_companion_app/features/dashboard/state/favorites_controller.dart';

void main() {
  late FavoritesController controller;

  const signals = [
    SignalDisplayData(
      tag: 'engine_speed',
      name: 'Engine speed',
      value: '1244',
      unit: 'rpm',
    ),
    SignalDisplayData(
      tag: 'coolant_temperature',
      name: 'Coolant temperature',
      value: '85',
      unit: '°C',
    ),
    SignalDisplayData(
      tag: 'vehicle_speed',
      name: 'Vehicle speed',
      value: '60',
      unit: 'km/h',
    ),
    SignalDisplayData(
      tag: 'fuel_level',
      name: 'Fuel level',
      value: '75',
      unit: '%',
    ),
  ];

  FavoriteSignalKey key(
    String tag, {
    String host = '192.168.0.100',
    int port = 10000,
    String canPort = 'can0',
  }) {
    return FavoriteSignalKey(
      gatewayHost: host,
      gatewayPort: port,
      canPort: canPort,
      signalTag: tag,
    );
  }

  List<SignalDisplayData> prepare({
    List<SignalDisplayData> input = signals,
    FavoritesFilterMode filter = FavoritesFilterMode.all,
    String host = '192.168.0.100',
    int port = 10000,
    String canPort = 'can0',
  }) {
    return FavoriteSignalsPresenter.prepare(
      signals: input,
      controller: controller,
      gatewayHost: host,
      gatewayPort: port,
      canPort: canPort,
      filter: filter,
    );
  }

  List<String> tags(List<SignalDisplayData> items) {
    return items.map((signal) => signal.tag).toList();
  }

  setUp(() {
    controller = FavoritesController();
  });

  tearDown(() {
    controller.dispose();
  });

  group('FavoriteSignalsPresenter', () {
    test('preserves original order and flags without favorites', () {
      final result = prepare();

      expect(tags(result), tags(signals));
      expect(result.every((signal) => !signal.isFavorite), isTrue);

      expect(prepare(filter: FavoritesFilterMode.favorites), isEmpty);
    });

    test('sorts favorites first while preserving relative order', () {
      controller.addFavorite(key('fuel_level'));
      controller.addFavorite(key('coolant_temperature'));

      final result = prepare();

      expect(tags(result), [
        'coolant_temperature',
        'fuel_level',
        'engine_speed',
        'vehicle_speed',
      ]);

      expect(result.map((signal) => signal.isFavorite).toList(), [
        true,
        true,
        false,
        false,
      ]);

      expect(result.length, signals.length);
      expect(tags(result).toSet().length, signals.length);
    });

    test('favorites filter returns only favorites in original order', () {
      controller.addFavorite(key('fuel_level'));
      controller.addFavorite(key('engine_speed'));

      final result = prepare(filter: FavoritesFilterMode.favorites);

      expect(tags(result), ['engine_speed', 'fuel_level']);

      expect(result.every((signal) => signal.isFavorite), isTrue);
    });

    test('removing favorites restores order and updates filtering', () {
      controller.addFavorite(key('fuel_level'));

      expect(prepare().first.tag, 'fuel_level');

      controller.addFavorite(key('engine_speed'));
      controller.removeFavorite(key('engine_speed'));

      expect(tags(prepare(filter: FavoritesFilterMode.favorites)), [
        'fuel_level',
      ]);

      controller.removeFavorite(key('fuel_level'));

      expect(tags(prepare()), tags(signals));

      expect(prepare(filter: FavoritesFilterMode.favorites), isEmpty);
    });

    test('preserves favorite state and display data during updates', () {
      controller.addFavorite(key('engine_speed'));

      final original = prepare().first;

      expect(original.tag, signals.first.tag);
      expect(original.name, signals.first.name);
      expect(original.value, signals.first.value);
      expect(original.unit, signals.first.unit);
      expect(original.isFavorite, isTrue);

      const updatedSignals = [
        SignalDisplayData(
          tag: 'engine_speed',
          name: 'Engine speed',
          value: '1800',
          unit: 'rpm',
        ),
      ];

      final updated = prepare(input: updatedSignals).single;

      expect(updated.tag, 'engine_speed');
      expect(updated.name, 'Engine speed');
      expect(updated.value, '1800');
      expect(updated.unit, 'rpm');
      expect(updated.isFavorite, isTrue);
    });

    test('does not modify input and uses controller favorite state', () {
      controller.addFavorite(key('fuel_level'));

      final input = [
        signals.first.copyWith(isFavorite: true),
        ...signals.skip(1),
      ];

      final result = prepare(input: input);

      expect(result.first.tag, 'fuel_level');
      expect(result.first.isFavorite, isTrue);

      expect(
        result.firstWhere((signal) => signal.tag == 'engine_speed').isFavorite,
        isFalse,
      );

      expect(tags(input), tags(signals));
      expect(input.first.isFavorite, isTrue);
      expect(input.last.isFavorite, isFalse);
      expect(identical(result, input), isFalse);

      expect(signals.every((signal) => !signal.isFavorite), isTrue);
    });

    test('isolates favorites by source and restores original state', () {
      controller.addFavorite(key('engine_speed'));

      final otherSources = [
        prepare(host: '192.168.0.101'),
        prepare(port: 10001),
        prepare(canPort: 'can1'),
      ];

      for (final result in otherSources) {
        expect(result.every((signal) => !signal.isFavorite), isTrue);

        expect(tags(result), tags(signals));
      }

      expect(prepare().first.isFavorite, isTrue);
    });

    test('ignores favorites absent from incoming signals', () {
      controller.addFavorite(key('unknown_signal'));

      expect(tags(prepare()), tags(signals));

      expect(prepare(filter: FavoritesFilterMode.favorites), isEmpty);
    });

    test('handles empty incoming signals in both filter modes', () {
      controller.addFavorite(key('engine_speed'));

      for (final filter in FavoritesFilterMode.values) {
        expect(prepare(input: [], filter: filter), isEmpty);
      }
    });

    test('handles all signals being favorites in both filter modes', () {
      for (final signal in signals) {
        controller.addFavorite(key(signal.tag));
      }

      for (final filter in FavoritesFilterMode.values) {
        final result = prepare(filter: filter);

        expect(tags(result), tags(signals));

        expect(result.every((signal) => signal.isFavorite), isTrue);
      }
    });
  });
}
