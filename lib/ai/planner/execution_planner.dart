import '../agent_router/agent_router.dart';
import '../agents/base_agent.dart';
import 'execution_plan.dart';

/// Contract for building an execution plan once an agent is chosen.
/// An LLM-backed planner can replace this at the composition root.
abstract class ExecutionPlanner {
  Future<ExecutionPlan> plan(AgentTaskInput input, RoutingDecision routing);
}

/// Default planner: delegates domain planning to the routed agent
/// (analysis first, then the agent's own plan).
class DefaultExecutionPlanner implements ExecutionPlanner {
  const DefaultExecutionPlanner();

  @override
  Future<ExecutionPlan> plan(
      AgentTaskInput input, RoutingDecision routing) async {
    final analysis = await routing.agent.analyzeTask(input);
    return routing.agent.createExecutionPlan(input, analysis);
  }
}
