import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class TravelAgent extends SimulatedAgent {
  TravelAgent({super.latency});

  @override
  String get id => 'agent.travel';
  @override
  String get name => 'TravelAgent';
  @override
  TaskCategory get category => TaskCategory.travel;
  @override
  String get description =>
      'Prepares travel plans: route options, timing and booking checklists. '
      'Booking requires a connected travel integration.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'No booking integration is connected; the agent prepares itineraries '
      'but never books or pays autonomously.';

  @override
  List<String> get requirements =>
      ['Origin & destination', 'Dates', 'Budget class'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Extract trip parameters',
          detail: 'Identify destination, dates and flexibility.',
          type: PlanStepType.preparation,
          estimatedMinutes: 3,
        ),
        PlanStep(
          order: 0,
          title: 'Compare route options',
          detail: 'Outline 2–3 viable options with rough cost and duration.',
          type: PlanStepType.action,
          estimatedMinutes: 8,
        ),
        PlanStep(
          order: 0,
          title: 'Stage booking (needs approval)',
          detail: 'Prepare the booking checklist for user confirmation.',
          type: PlanStepType.action,
          estimatedMinutes: 3,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'destination':
            task.entities.isNotEmpty ? task.entities.last : 'unspecified',
        'options': 3,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      '${outcome.output['options']} route options prepared for '
      '${outcome.output['destination']}.';
}
