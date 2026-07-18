/// Encrypted key/value storage for secrets: API keys, OAuth tokens, sensitive
/// preferences. Business code depends only on this interface — never on the
/// platform keystore directly — so storage is swappable and tests use an
/// in-memory fake. Values are namespaced by [key]; callers never log them.
abstract class SecureStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
  Future<bool> contains(String key);

  /// Wipe everything (used by "Delete account" / sign-out).
  Future<void> clear();
}

/// In-memory implementation for tests and headless runs. NOT encrypted — only
/// for non-production contexts.
class InMemorySecureStore implements SecureStore {
  final Map<String, String> _data = {};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<bool> contains(String key) async => _data.containsKey(key);
  @override
  Future<void> clear() async => _data.clear();
}

/// Well-known secure keys, centralized so nothing is stored under an ad-hoc
/// string. Integration tokens use `token.<provider>`.
class SecureKeys {
  SecureKeys._();
  static const groqApiKey = 'ai.groq_key';
  static String integrationToken(String provider) => 'token.$provider';
  static String integrationRefresh(String provider) => 'refresh.$provider';
}
