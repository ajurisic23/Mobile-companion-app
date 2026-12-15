import 'package:shared_preferences/shared_preferences.dart';

class _FakePreferencesState {
  final Map<String, List<String>> storage = {};

  bool failOnRead = false;
  bool failOnWrite = false;

  int readCount = 0;
  int writeCount = 0;
}

class FakeSharedPreferencesAsync implements SharedPreferencesAsync {
  final _FakePreferencesState _state = _FakePreferencesState();

  bool get failOnRead => _state.failOnRead;

  set failOnRead(bool value) {
    _state.failOnRead = value;
  }

  bool get failOnWrite => _state.failOnWrite;

  set failOnWrite(bool value) {
    _state.failOnWrite = value;
  }

  int get readCount => _state.readCount;
  int get writeCount => _state.writeCount;

  @override
  Future<List<String>?> getStringList(String key) async {
    _state.readCount++;

    if (_state.failOnRead) {
      throw StateError('Simulated storage read failure');
    }

    final value = _state.storage[key];

    return value == null ? null : List<String>.of(value);
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    _state.writeCount++;

    if (_state.failOnWrite) {
      throw StateError('Simulated storage write failure');
    }

    _state.storage[key] = List<String>.of(value);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}
