import 'package:hive/hive.dart';

import 'local_cache.dart';

/// A real, persistent [LocalCache] backed by Hive. Survives app restarts, so
/// tasks (and other collections) are available offline immediately on launch.
///
/// This is the concrete offline-first store the SyncManager reconciles against.
/// Each collection gets its own Hive box, keyed by record id, storing the
/// record map. Robust to schema drift (unknown fields are preserved as-is).
class HiveCache implements LocalCache {
  @override
  final String name;
  final String boxName;
  Box<Map>? _box;

  HiveCache(this.name) : boxName = 'cache_$name';

  @override
  Future<void> init() async {
    if (_box != null && _box!.isOpen) return;
    _box = await Hive.openBox<Map>(boxName);
  }

  Box<Map> get _b {
    final b = _box;
    if (b == null || !b.isOpen) {
      throw StateError('HiveCache "$name" not initialized. Call init().');
    }
    return b;
  }

  @override
  Future<List<CachedRecord>> getAll() async => _b.values
      .map((m) => CachedRecord.fromMap(Map<String, dynamic>.from(m)))
      .toList();

  @override
  Future<CachedRecord?> get(String id) async {
    final m = _b.get(id);
    return m == null
        ? null
        : CachedRecord.fromMap(Map<String, dynamic>.from(m));
  }

  @override
  Future<void> put(CachedRecord record) async =>
      _b.put(record.id, record.toMap());

  @override
  Future<void> delete(String id) async => _b.delete(id);

  @override
  Future<List<CachedRecord>> dirtyRecords() async {
    final all = await getAll();
    return all.where((r) => r.dirty).toList();
  }

  @override
  Future<void> clear() async => _b.clear();
}
