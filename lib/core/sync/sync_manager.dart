import 'dart:async';

import '../observability/observability.dart';
import 'local_cache.dart';

/// The cloud side of a sync: fetch changes since a cursor, push local ones.
/// Abstracted so the SyncManager doesn't depend on Firestore directly (and so
/// tests can use a fake remote).
abstract class SyncRemote {
  String get collection;

  /// Records changed on the server since [since] (null = full pull).
  Future<List<CachedRecord>> pull({DateTime? since});

  /// Push a locally-changed record; returns the authoritative version.
  Future<CachedRecord> push(CachedRecord record);
}

/// How to resolve a conflict when both sides changed a record.
enum ConflictStrategy {
  /// Most recently updated wins (default).
  lastWriteWins,

  /// Keep the local copy.
  preferLocal,

  /// Keep the remote copy.
  preferRemote,
}

class SyncResult {
  final int pulled;
  final int pushed;
  final int conflicts;
  final int failures;
  const SyncResult(this.pulled, this.pushed, this.conflicts, this.failures);

  bool get clean => failures == 0;
}

/// Offline-first sync engine.
///
/// - **Offline first:** all reads/writes go to the [LocalCache]; sync is a
///   background reconciliation.
/// - **Incremental:** pulls only changes since the last cursor.
/// - **Conflict resolution:** [ConflictStrategy], default last-write-wins by
///   version + timestamp.
/// - **Retry queue:** failed pushes stay dirty and are retried next pass;
///   a bounded [_retryQueue] tracks recent failures for observability.
/// - **Version tracking:** every record carries a version, bumped on push.
class SyncManager {
  final LocalCache cache;
  final SyncRemote remote;
  final Observability obs;
  final ConflictStrategy strategy;

  DateTime? _cursor;
  bool _syncing = false;
  final List<String> _retryQueue = [];

  SyncManager({
    required this.cache,
    required this.remote,
    required this.obs,
    this.strategy = ConflictStrategy.lastWriteWins,
  });

  List<String> get retryQueue => List.unmodifiable(_retryQueue);
  bool get isSyncing => _syncing;

  /// Run one full reconciliation pass: pull remote → merge → push dirty.
  Future<SyncResult> sync() async {
    if (_syncing) return const SyncResult(0, 0, 0, 0);
    _syncing = true;
    final trace = obs.performance.start('sync.pass.${remote.collection}');
    var pulled = 0, pushed = 0, conflicts = 0, failures = 0;

    try {
      // 1. Pull incremental remote changes and merge them in.
      final remoteChanges = await remote.pull(since: _cursor);
      for (final r in remoteChanges) {
        final local = await cache.get(r.id);
        if (local == null) {
          await cache.put(r.copyWith(dirty: false));
          pulled++;
        } else if (local.dirty) {
          // Both changed → conflict.
          conflicts++;
          final winner = _resolve(local, r);
          await cache.put(winner.copyWith(dirty: winner == local));
        } else {
          await cache.put(r.copyWith(dirty: false));
          pulled++;
        }
      }

      // 2. Push locally-dirty records.
      for (final local in await cache.dirtyRecords()) {
        try {
          final authoritative = await remote.push(local);
          await cache.put(authoritative.copyWith(dirty: false));
          _retryQueue.remove(local.id);
          pushed++;
        } catch (e) {
          failures++;
          _enqueueRetry(local.id);
          obs.metrics.increment('sync.push.failure');
          obs.logger.warn('Sync push failed',
              context: {'id': local.id, 'err': e.runtimeType.toString()});
        }
      }

      _cursor = DateTime.now();
      obs.metrics.increment('sync.pass.ok');
    } catch (e, s) {
      failures++;
      obs.crash.recordError(e, s, reason: 'sync.pass');
    } finally {
      trace.stop();
      _syncing = false;
    }

    return SyncResult(pulled, pushed, conflicts, failures);
  }

  CachedRecord _resolve(CachedRecord local, CachedRecord remoteRec) {
    switch (strategy) {
      case ConflictStrategy.preferLocal:
        return local;
      case ConflictStrategy.preferRemote:
        return remoteRec;
      case ConflictStrategy.lastWriteWins:
        if (remoteRec.version != local.version) {
          return remoteRec.version > local.version ? remoteRec : local;
        }
        return remoteRec.updatedAt.isAfter(local.updatedAt)
            ? remoteRec
            : local;
    }
  }

  void _enqueueRetry(String id) {
    if (!_retryQueue.contains(id)) _retryQueue.add(id);
    if (_retryQueue.length > 100) _retryQueue.removeAt(0);
  }
}
