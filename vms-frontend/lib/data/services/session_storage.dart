import 'session_storage_io.dart'
    if (dart.library.js_interop) 'session_storage_web.dart'
    as impl;

/// Minimal synchronous key-value store used by [AuthSession].
///
/// On Web, this is backed by browser `sessionStorage` so a page refresh keeps
/// the session alive, while closing the tab or browser clears it.
abstract interface class KeyValueStorage {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
}

/// Creates the platform-appropriate [KeyValueStorage] implementation.
KeyValueStorage createDefaultSessionStorage() => impl.createSessionStorage();

