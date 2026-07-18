import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class StudyAgent extends SimulatedAgent {
  StudyAgent({super.latency});

  @override
  String get id => 'agent.study';
  @override
  String get name => 'StudyAgent';
  @override
  TaskCategory get category => TaskCategory.study;
  @override
  String get description =>
      'Builds revision plans, spaced-repetition schedules and topic '
      'checklists.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements =>
      ['Subject / syllabus', 'Exam date if any', 'Weak areas'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Break down the topic',
          detail: 'Split the subject into concrete revisable units.',
          type: PlanStepType.preparation,
          estimatedMinutes: 5,
        ),
        PlanStep(
          order: 0,
          title: 'Build a revision sequence',
          detail: 'Order units by dependency and weakness; add breaks.',
          type: PlanStepType.action,
          estimatedMinutes: 5,
        ),
        PlanStep(
          order: 0,
          title: 'Create recall checkpoints',
          detail: 'Prepare self-test questions per unit.',
          type: PlanStepType.action,
          estimatedMinutes: 8,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'topic': task.title,
        'units': 4,
        'checkpoints': 8,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Revision plan: ${outcome.output['units']} units, '
      '${outcome.output['checkpoints']} recall checkpoints.';
}
