import 'recommendation.dart';

/// Persistence contract for recommendation history (repository pattern).
abstract class RecommendationRepository {
  Future<List<Recommendation>> load();
  Future<void> saveAll(List<Recommendation> recommendations);
}

/// In-memory implementation for tests and logged-out sessions.
class InMemoryRecommendationRepository implements RecommendationRepository {
  List<Recommendation> _items = [];

  @override
  Future<List<Recommendation>> load() async => List.of(_items);

  @override
  Future<void> saveAll(List<Recommendation> recommendations) async =>
      _items = List.of(recommendations);
}
