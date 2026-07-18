import '../agents/base_agent.dart';
import '../classifiers/task_classifier.dart';
import 'agent_registry.dart';

/// The router's decision: which agent will own the task, and why.
class RoutingDecision {
  final BaseAgent agent;
  final String rationale;
  final double confidence;

  const RoutingDecision({
    required this.agent,
    required this.rationale,
    required this.confidence,
  });
}

/// Contract: given a task view + its classification, choose an agent.
/// The router knows nothing about agent implementations — it only sees
/// the [BaseAgent] interface through the registry.
abstract class AgentRouter {
  Future<RoutingDecision> route(
      AgentTaskInput input, ClassificationResult classification);
}

class DefaultAgentRouter implements AgentRouter {
  final AgentRegistry _registry;
  final String fallbackAgentId;

  DefaultAgentRouter(this._registry, {this.fallbackAgentId = 'agent.planner'});

  @override
  Future<RoutingDecision> route(
      AgentTaskInput input, ClassificationResult classification) async {
    final direct = _registry.forCategory(classification.category);
    if (direct != null) {
      return RoutingDecision(
        agent: direct,
        rationale:
            'Classified as ${classification.category.name} '
            '(signals: ${classification.signals.join(', ')}).',
        confidence: classification.confidence,
      );
    }

    final fallback = _registry.byId(fallbackAgentId) ??
        (_registry.all.isNotEmpty
            ? _registry.all.first
            : (throw StateError('AgentRegistry is empty')));

    return RoutingDecision(
      agent: fallback,
      rationale:
          'No specialist for ${classification.category.name}; routed to '
          '${fallback.name} as the generalist.',
      confidence: classification.confidence * 0.6,
    );
  }
}
