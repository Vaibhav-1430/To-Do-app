import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class ResearchAgent extends SimulatedAgent {
  ResearchAgent({super.latency});

  @override
  String get id => 'agent.research';
  @override
  String get name => 'ResearchAgent';
  @override
  TaskCategory get category => TaskCategory.research;
  @override
  String get description =>
      'Structures research questions, collects angles to investigate and '
      'produces summaries.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements =>
      ['Research subject', 'Depth required', 'Output format'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => [
        PlanStep(
          order: 0,
          title: 'Frame the question',
          detail: 'Turn "${task.title}" into 2–3 answerable questions.',
          type: PlanStepType.preparation,
          estimatedMinutes: 3,
        ),
        const PlanStep(
          order: 0,
          title: 'Gather angles',
          detail: 'List the key dimensions: background, current state, '
              'comparisons, open questions.',
          type: PlanStepType.action,
          estimatedMinutes: 10,
        ),
        const PlanStep(
          order: 0,
          title: 'Summarize findings',
          detail: 'Produce a structured summary with next actions.',
          type: PlanStepType.action,
          estimatedMinutes: 7,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'subject': task.entities.isNotEmpty ? task.entities.first : task.title,
        'questions': 3,
        'summary': 'Research brief prepared: framing, key angles and a '
            'starting reading list.',
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Research brief on ${outcome.output['subject']} prepared.';
}
