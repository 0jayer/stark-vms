import 'dart:js_interop';

import 'session_storage.dart';

@JS('window.sessionStorage')
external _BrowserStorage get _sessionStorage;

extension type _BrowserStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

class _WebSessionStorage implements KeyValueStorage {
  @override
  String? read(String key) => _sessionStorage.getItem(key);

  @override
  void write(String key, String value) => _sessionStorage.setItem(key, value);

  @override
  void remove(String key) => _sessionStorage.removeItem(key);
}

KeyValueStorage createSessionStorage() => _WebSessionStorage();

