import 'ai_memory.dart';

/// Persistence contract for AI memory (repository pattern — the service
/// never knows where memory lives).
abstract class AiMemoryRepository {
  Future<AiMemorySnapshot> load();
  Future<void> save(AiMemorySnapshot snapshot);
}

/// In-memory implementation for tests and logged-out sessions.
class InMemoryAiMemoryRepository implements AiMemoryRepository {
  AiMemorySnapshot _snapshot = AiMemorySnapshot();

  @override
  Future<AiMemorySnapshot> load() async => _snapshot;

  @override
  Future<void> save(AiMemorySnapshot snapshot) async => _snapshot = snapshot;
}
