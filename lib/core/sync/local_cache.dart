/// A cached record with a version + timestamp for conflict resolution.
class CachedRecord {
  final String id;
  final Map<String, dynamic> data;
  final int version;
  final DateTime updatedAt;

  /// True when the record was changed locally and not yet pushed.
  final bool dirty;

  const CachedRecord({
    required this.id,
    required this.data,
    required this.version,
    required this.updatedAt,
    this.dirty = false,
  });

  CachedRecord copyWith({
    Map<String, dynamic>? data,
    int? version,
    DateTime? updatedAt,
    bool? dirty,
  }) =>
      CachedRecord(
        id: id,
        data: data ?? this.data,
        version: version ?? this.version,
        updatedAt: updatedAt ?? this.updatedAt,
        dirty: dirty ?? this.dirty,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'data': data,
        'version': version,
        'updatedAt': updatedAt.toIso8601String(),
        'dirty': dirty,
      };

  factory CachedRecord.fromMap(Map<String, dynamic> m) => CachedRecord(
        id: m['id']?.toString() ?? '',
        data: Map<String, dynamic>.from(m['data'] ?? const {}),
        version: (m['version'] as num?)?.toInt() ?? 1,
        updatedAt:
            DateTime.tryParse(m['updatedAt']?.toString() ?? '') ??
                DateTime.now(),
        dirty: m['dirty'] == true,
      );
}

/// Offline-first cache for one collection of records (tasks, analytics, …).
/// Business code reads/writes here first; the [SyncManager] reconciles with
/// the cloud. Implementations may be Hive-backed (persistent) or in-memory.
abstract class LocalCache {
  String get name;

  Future<void> init();

  Future<List<CachedRecord>> getAll();
  Future<CachedRecord?> get(String id);

  /// Upsert a record. Marks it dirty unless [dirty] is false (e.g. when the
  /// write came *from* the cloud during a pull).
  Future<void> put(CachedRecord record);

  Future<void> delete(String id);

  /// Records changed locally and awaiting push.
  Future<List<CachedRecord>> dirtyRecords();

  Future<void> clear();
}

/// In-memory cache used by tests and for data types not yet persisted.
class InMemoryCache implements LocalCache {
  @override
  final String name;
  final Map<String, CachedRecord> _store = {};

  InMemoryCache(this.name);

  @override
  Future<void> init() async {}
  @override
  Future<List<CachedRecord>> getAll() async => _store.values.toList();
  @override
  Future<CachedRecord?> get(String id) async => _store[id];
  @override
  Future<void> put(CachedRecord record) async => _store[record.id] = record;
  @override
  Future<void> delete(String id) async => _store.remove(id);
  @override
  Future<List<CachedRecord>> dirtyRecords() async =>
      _store.values.where((r) => r.dirty).toList();
  @override
  Future<void> clear() async => _store.clear();
}
