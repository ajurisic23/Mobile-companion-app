import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/alert_event_model.dart';
import 'alert_event_repository.dart';

class LocalAlertEventRepository implements AlertEventRepository {
  LocalAlertEventRepository({required this._preferences});

  static const String storageKey = 'saved_alert_events';

  final SharedPreferencesAsync _preferences;

  Future<void> _pendingSave = Future<void>.value();

  @override
  Future<List<AlertEvent>> getAll() async {
    await _pendingSave;
    return _readEvents();
  }

  Future<List<AlertEvent>> _readEvents() async {
    final storedEvents = await _preferences.getStringList(storageKey);
    final events = <String, AlertEvent>{};

    for (final item in storedEvents ?? <String>[]) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map<String, dynamic>) {
          final event = AlertEvent.fromJson(decoded);
          events[event.id] = event;
        }
      } on FormatException {
        // Ignore malformed stored entries.
      } on TypeError {
        // Ignore entries with invalid field types.
      } on ArgumentError {
        // Ignore entries with invalid enum values.
      }
    }

    return events.values.toList();
  }

  @override
  Future<void> save(AlertEvent event) {
    final operation = _pendingSave.then<void>((_) => _saveEvent(event));

    _pendingSave = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return operation;
  }

  Future<void> _saveEvent(AlertEvent event) async {
    event.validate();

    final storedEvents = await _readEvents();

    final events = <String, AlertEvent>{
      for (final storedEvent in storedEvents) storedEvent.id: storedEvent,
    };

    events[event.id] = event;

    final encodedEvents = events.values
        .map((event) => jsonEncode(event.toJson()))
        .toList();

    await _preferences.setStringList(storageKey, encodedEvents);
  }
}
