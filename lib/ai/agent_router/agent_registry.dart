import '../agents/base_agent.dart';
import '../ai_engine/ai_types.dart';

/// Central registry of available agents. New agents plug in here and are
/// immediately routable — nothing else needs to change.
class AgentRegistry {
  final Map<TaskCategory, BaseAgent> _byCategory = {};
  final Map<String, BaseAgent> _byId = {};

  void register(BaseAgent agent) {
    _byCategory[agent.category] = agent;
    _byId[agent.id] = agent;
  }

  void registerAll(Iterable<BaseAgent> agents) => agents.forEach(register);

  BaseAgent? forCategory(TaskCategory category) => _byCategory[category];

  BaseAgent? byId(String id) => _byId[id];

  List<BaseAgent> get all => List.unmodifiable(_byId.values);

  bool get isEmpty => _byId.isEmpty;
}
