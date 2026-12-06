import '../../can/state/live_signal_store.dart';

class AlertSignalCatalog {
  const AlertSignalCatalog();

  List<String> availableSignals(LiveSignalStore signalStore) {
    final names = <String>{};
    for (final signal in signalStore.signals) {
      final label = signal.name.isNotEmpty ? signal.name : signal.tag;
      if (label.isNotEmpty) {
        names.add(label);
      }
    }
    return names.toList();
  }

  Map<String, String> signalUnits(LiveSignalStore signalStore) {
    final units = <String, String>{};
    for (final signal in signalStore.signals) {
      final label = signal.name.isNotEmpty ? signal.name : signal.tag;
      final unit = signal.unit?.trim();
      if (label.isNotEmpty && unit != null && unit.isNotEmpty) {
        units[label] = unit;
      }
    }
    return units;
  }
}