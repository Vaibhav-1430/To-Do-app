import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class ShoppingAgent extends SimulatedAgent {
  ShoppingAgent({super.latency});

  @override
  String get id => 'agent.shopping';
  @override
  String get name => 'ShoppingAgent';
  @override
  TaskCategory get category => TaskCategory.shopping;
  @override
  String get description =>
      'Builds shopping lists, compares options and prepares orders. '
      'Purchasing requires a connected commerce integration.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'No commerce integration is connected; the agent prepares lists '
      'but never spends money autonomously.';

  @override
  List<String> get requirements =>
      ['Item list', 'Budget', 'Preferred store'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Build the list',
          detail: 'Extract items and quantities from the task.',
          type: PlanStepType.preparation,
          estimatedMinutes: 2,
        ),
        PlanStep(
          order: 0,
          title: 'Compare options',
          detail: 'Note price ranges and the best purchase channel.',
          type: PlanStepType.action,
          estimatedMinutes: 5,
        ),
        PlanStep(
          order: 0,
          title: 'Prepare order (needs approval)',
          detail: 'Stage the cart for one-tap confirmation.',
          type: PlanStepType.action,
          estimatedMinutes: 2,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'items': task.analysis?.keywords.take(3).toList() ?? [task.title],
        'channelSuggestion': 'local store / delivery app',
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Shopping list staged with channel suggestion.';
}
