import 'package:cloud_firestore/cloud_firestore.dart';

import 'recommendation.dart';
import 'recommendation_repository.dart';

/// Firestore-backed recommendation history at
/// users/{uid}/ai_state/recommendations. Best-effort: failures never break
/// the autonomous flow.
class FirestoreRecommendationRepository implements RecommendationRepository {
  final String? Function() uid;
  FirestoreRecommendationRepository({required this.uid});

  DocumentReference<Map<String, dynamic>>? get _doc {
    final id = uid();
    if (id == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(id)
        .collection('ai_state')
        .doc('recommendations');
  }

  @override
  Future<List<Recommendation>> load() async {
    try {
      final snap = await _doc?.get();
      final items = snap?.data()?['items'] as List?;
      return items
              ?.map((e) =>
                  Recommendation.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          [];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> saveAll(List<Recommendation> recommendations) async {
    try {
      await _doc?.set({
        'items': recommendations.map((r) => r.toMap()).toList(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Best-effort.
    }
  }
}
