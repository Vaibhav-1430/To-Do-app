import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class HealthAgent extends SimulatedAgent {
  HealthAgent({super.latency});

  @override
  String get id => 'agent.health';
  @override
  String get name => 'HealthAgent';
  @override
  TaskCategory get category => TaskCategory.health;
  @override
  String get description =>
      'Prepares health routines and appointment checklists. Never acts '
      'autonomously — health actions are always the user\'s.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'Health tasks are intentionally human-only; the agent prepares '
      'checklists and reminders.';

  @override
  List<String> get requirements =>
      ['Health goal', 'Constraints', 'Schedule'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Clarify the health goal',
          detail: 'Identify what outcome the task supports.',
          type: PlanStepType.preparation,
          estimatedMinutes: 2,
        ),
        PlanStep(
          order: 0,
          title: 'Prepare checklist',
          detail: 'List what to bring / ask / track for this task.',
          type: PlanStepType.action,
          estimatedMinutes: 4,
        ),
        PlanStep(
          order: 0,
          title: 'Schedule reminders',
          detail: 'Set escalating nudges so it does not slip.',
          type: PlanStepType.reminder,
          estimatedMinutes: 1,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'goal': task.title,
        'checklistItems': 4,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Checklist with ${outcome.output['checklistItems']} items prepared.';
}
