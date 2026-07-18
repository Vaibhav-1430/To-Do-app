/// A tiny TTL + LRU cache for AI responses.
///
/// Deduplicates identical requests (same task analyzed twice, the same
/// "plan my day" tapped repeatedly) so we don't burn tokens or hit rate
/// limits. Keyed by a caller-supplied signature.
class ResponseCache<T> {
  final int maxEntries;
  final Duration ttl;
  final _entries = <String, _CacheEntry<T>>{};

  ResponseCache({
    this.maxEntries = 64,
    this.ttl = const Duration(minutes: 10),
  });

  T? get(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) {
      _entries.remove(key);
      return null;
    }
    // Mark as recently used.
    _entries.remove(key);
    _entries[key] = entry;
    return entry.value;
  }

  void put(String key, T value) {
    _entries.remove(key);
    _entries[key] = _CacheEntry(value, DateTime.now().add(ttl));
    if (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first); // evict oldest
    }
  }

  void clear() => _entries.clear();
}

class _CacheEntry<T> {
  final T value;
  final DateTime expiresAt;
  _CacheEntry(this.value, this.expiresAt);
}
