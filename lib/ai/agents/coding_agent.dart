import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class CodingAgent extends SimulatedAgent {
  CodingAgent({super.latency});

  @override
  String get id => 'agent.coding';
  @override
  String get name => 'CodingAgent';
  @override
  TaskCategory get category => TaskCategory.coding;
  @override
  String get description =>
      'Breaks down coding problems, prepares approach outlines and '
      'complexity notes.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements =>
      ['Problem statement', 'Language preference', 'Constraints'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Understand the problem',
          detail: 'Restate the problem, identify inputs/outputs and edge cases.',
          type: PlanStepType.preparation,
          estimatedMinutes: 5,
        ),
        PlanStep(
          order: 0,
          title: 'Outline the approach',
          detail: 'Choose a strategy, note the data structures and complexity.',
          type: PlanStepType.action,
          estimatedMinutes: 10,
        ),
        PlanStep(
          order: 0,
          title: 'Prepare test cases',
          detail: 'List normal, boundary and failure cases to check against.',
          type: PlanStepType.action,
          estimatedMinutes: 5,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'problem': task.title,
        'approach': 'Outlined a step-by-step strategy with edge cases '
            'and target complexity.',
        'testCases': 3,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Approach outline and ${outcome.output['testCases']} test cases prepared.';
}
