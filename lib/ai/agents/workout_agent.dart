import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class WorkoutAgent extends SimulatedAgent {
  WorkoutAgent({super.latency});

  @override
  String get id => 'agent.workout';
  @override
  String get name => 'WorkoutAgent';
  @override
  TaskCategory get category => TaskCategory.workout;
  @override
  String get description =>
      'Builds workout session plans with warmup, sets and cooldown. '
      'You still have to lift the weights.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'Physical activity cannot be executed by software — the agent plans '
      'the session and tracks intent.';

  @override
  List<String> get requirements =>
      ['Target muscle group / goal', 'Available time', 'Equipment'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Pick the session focus',
          detail: 'Choose target areas based on the task and recent history.',
          type: PlanStepType.preparation,
          estimatedMinutes: 2,
        ),
        PlanStep(
          order: 0,
          title: 'Compose the session',
          detail: 'Warmup, main sets with reps, cooldown.',
          type: PlanStepType.action,
          estimatedMinutes: 4,
        ),
        PlanStep(
          order: 0,
          title: 'Schedule the nudge',
          detail: 'Remind shortly before the planned slot.',
          type: PlanStepType.reminder,
          estimatedMinutes: 1,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'focus': task.title,
        'exercises': 6,
        'durationMinutes': task.estimatedMinutes,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Session plan: ${outcome.output['exercises']} exercises, '
      '${outcome.output['durationMinutes']} minutes.';
}
