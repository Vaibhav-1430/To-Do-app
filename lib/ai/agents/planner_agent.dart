import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

/// The generalist — also the routing fallback for unclassified tasks.
class PlannerAgent extends SimulatedAgent {
  PlannerAgent({super.latency});

  @override
  String get id => 'agent.planner';
  @override
  String get name => 'PlannerAgent';
  @override
  TaskCategory get category => TaskCategory.planning;
  @override
  String get description =>
      'Decomposes any task into an actionable sequence with time blocks. '
      'Fallback owner for tasks no specialist claims.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements => ['Goal', 'Deadline', 'Available time'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => [
        PlanStep(
          order: 0,
          title: 'Clarify the outcome',
          detail: 'Define what "done" means for "${task.title}".',
          type: PlanStepType.preparation,
          estimatedMinutes: 3,
        ),
        const PlanStep(
          order: 0,
          title: 'Decompose into steps',
          detail: 'Break the goal into 15–30 minute actionable chunks.',
          type: PlanStepType.action,
          estimatedMinutes: 5,
        ),
        const PlanStep(
          order: 0,
          title: 'Slot into the day',
          detail: 'Propose time blocks around the due date and energy levels.',
          type: PlanStepType.action,
          estimatedMinutes: 4,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'goal': task.title,
        'chunks': 3,
        'proposedBlocks': 2,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Broke the goal into ${outcome.output['chunks']} chunks across '
      '${outcome.output['proposedBlocks']} time blocks.';
}
