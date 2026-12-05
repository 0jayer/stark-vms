import 'session_storage.dart';

/// In-memory [KeyValueStorage] used on non-web platforms and in unit tests.
class InMemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, String> _store = {};

  @override
  String? read(String key) => _store[key];

  @override
  void write(String key, String value) => _store[key] = value;

  @override
  void remove(String key) => _store.remove(key);
}

KeyValueStorage createSessionStorage() => InMemoryKeyValueStorage();

