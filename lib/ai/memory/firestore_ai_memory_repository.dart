import 'package:cloud_firestore/cloud_firestore.dart';

import 'ai_memory.dart';
import 'ai_memory_repository.dart';

/// Firestore-backed memory at users/{uid}/ai_state/memory.
/// All operations are best-effort: persistence failures never surface
/// into the AI flow.
class FirestoreAiMemoryRepository implements AiMemoryRepository {
  final String? Function() uid;

  FirestoreAiMemoryRepository({required this.uid});

  DocumentReference<Map<String, dynamic>>? get _doc {
    final id = uid();
    if (id == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(id)
        .collection('ai_state')
        .doc('memory');
  }

  @override
  Future<AiMemorySnapshot> load() async {
    try {
      final doc = _doc;
      if (doc == null) return AiMemorySnapshot();
      final snap = await doc.get();
      final data = snap.data();
      return data == null
          ? AiMemorySnapshot()
          : AiMemorySnapshot.fromMap(data);
    } catch (_) {
      return AiMemorySnapshot();
    }
  }

  @override
  Future<void> save(AiMemorySnapshot snapshot) async {
    try {
      await _doc?.set(snapshot.toMap(), SetOptions(merge: true));
    } catch (_) {
      // Best-effort persistence.
    }
  }
}
