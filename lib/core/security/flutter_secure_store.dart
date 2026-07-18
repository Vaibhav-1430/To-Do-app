import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_store.dart';

/// Production [SecureStore] backed by the platform keystore
/// (Android EncryptedSharedPreferences / iOS Keychain) via
/// flutter_secure_storage. Secrets never touch plaintext prefs, logs, or
/// Firestore. All operations are best-effort: a keystore failure degrades to
/// null rather than crashing a flow.
class FlutterSecureStore implements SecureStore {
  final FlutterSecureStorage _storage;

  FlutterSecureStore()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
        );

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {}
  }

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }

  @override
  Future<bool> contains(String key) async {
    try {
      return await _storage.containsKey(key: key);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.deleteAll();
    } catch (_) {}
  }
}
