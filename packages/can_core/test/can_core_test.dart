import 'package:flutter_test/flutter_test.dart';
import 'package:can_core/can_core.dart';

void main() {
  group('SignalDisplayData', () {
    test('stores all signal properties correctly', () {
      const signal = SignalDisplayData(
        tag: 'engine_speed',
        name: 'Engine speed',
        value: '1244.125',
        unit: 'rpm',
      );

      expect(signal.tag, 'engine_speed');
      expect(signal.name, 'Engine speed');
      expect(signal.value, '1244.125');
      expect(signal.unit, 'rpm');
    });

    test('supports signals without a measurement unit', () {
      const signal = SignalDisplayData(
        tag: 'current_gear',
        name: 'Current gear',
        value: '3',
      );

      expect(signal.value, '3');
      expect(signal.unit, isNull);
    });

    test('preserves negative signal values', () {
      const signal = SignalDisplayData(
        tag: 'temperature',
        name: 'Temperature',
        value: '-15.5',
        unit: 'degC',
      );

      expect(signal.value, '-15.5');
    });

    test('preserves zero signal values', () {
      const signal = SignalDisplayData(
        tag: 'vehicle_speed',
        name: 'Vehicle speed',
        value: '0',
        unit: 'km/h',
      );

      expect(signal.value, '0');
    });

    test('preserves decimal precision', () {
      const signal = SignalDisplayData(
        tag: 'fuel_pressure',
        name: 'Fuel pressure',
        value: '564.3000000000001',
        unit: 'kPa',
      );

      expect(signal.value, '564.3000000000001');
    });
    test('preserves timestamp and status when toggling favorite', () {
      final updatedAt = DateTime.utc(2026, 12, 8, 20);

      final signal = SignalDisplayData(
        tag: 'engine_speed',
        name: 'Engine speed',
        value: '1200',
        unit: 'rpm',
        lastUpdatedAt: updatedAt,
        status: SignalStatus.stale,
      );

      final favorite = signal.copyWith(isFavorite: true);

      expect(favorite.isFavorite, isTrue);
      expect(favorite.lastUpdatedAt, updatedAt);
      expect(favorite.status, SignalStatus.stale);
      expect(favorite.tag, signal.tag);
      expect(favorite.name, signal.name);
      expect(favorite.value, signal.value);
      expect(favorite.unit, signal.unit);

      final unfavorite = favorite.copyWith(isFavorite: false);

      expect(unfavorite.isFavorite, isFalse);
      expect(unfavorite.lastUpdatedAt, updatedAt);
      expect(unfavorite.status, SignalStatus.stale);
    });
  });
}
