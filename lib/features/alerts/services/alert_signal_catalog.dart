import '../../can/models/can_signal.dart';
import '../../can/state/live_signal_store.dart';

class AlertSignalCatalog {
  const AlertSignalCatalog();

  static String labelOf(CanSignal signal) =>
      signal.name.isNotEmpty ? signal.name : signal.tag;

  List<String> availableSignals(LiveSignalStore signalStore) {
    final names = <String>{};
    for (final signal in signalStore.signals) {
      final label = labelOf(signal);
      if (label.isNotEmpty) {
        names.add(label);
      }
    }
    return names.toList();
  }

  Map<String, String> signalUnits(LiveSignalStore signalStore) {
    final units = <String, String>{};
    for (final signal in signalStore.signals) {
      final label = labelOf(signal);
      final unit = signal.unit?.trim();
      if (label.isNotEmpty && unit != null && unit.isNotEmpty) {
        units[label] = unit;
      }
    }
    return units;
  }
}