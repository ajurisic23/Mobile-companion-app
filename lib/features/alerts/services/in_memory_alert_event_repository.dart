import '../models/alert_event_model.dart';
import 'alert_event_repository.dart';

class InMemoryAlertEventRepository implements AlertEventRepository {
  final Map<String, AlertEvent> _events = {};

  @override
  Future<List<AlertEvent>> getAll() async => _events.values.toList();

  @override
  Future<void> save(AlertEvent event) async {
    event.validate();
    _events[event.id] = event;
  }
}