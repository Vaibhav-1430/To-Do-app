import 'package:cloud_firestore/cloud_firestore.dart';

import 'execution_history.dart';

/// Firestore-backed execution history at users/{uid}/execution_history.
/// Best-effort; never throws into the orchestration flow.
class FirestoreExecutionHistoryRepository
    implements ExecutionHistoryRepository {
  final String? Function() uid;
  FirestoreExecutionHistoryRepository({required this.uid});

  CollectionReference<Map<String, dynamic>>? get _col {
    final id = uid();
    if (id == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(id)
        .collection('execution_history');
  }

  @override
  Future<void> append(ExecutionHistoryEntry entry) async {
    try {
      await _col?.doc(entry.id).set(entry.toMap());
    } catch (_) {}
  }

  @override
  Future<List<ExecutionHistoryEntry>> recent({int limit = 100}) async {
    try {
      final snap = await _col
          ?.orderBy('timestamp', descending: true)
          .limit(limit)
          .get();
      return snap?.docs
              .map((d) => ExecutionHistoryEntry.fromMap(d.data()))
              .toList() ??
          [];
    } catch (_) {
      return [];
    }
  }
}
