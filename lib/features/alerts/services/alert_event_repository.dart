import '../models/alert_event_model.dart';

abstract class AlertEventRepository {
  /// Returns all locally stored alert events.
  Future<List<AlertEvent>> getAll();

  /// Inserts a new event or updates an existing event with the same ID.
  Future<void> save(AlertEvent event);
}
