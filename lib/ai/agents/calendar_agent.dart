import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class CalendarAgent extends SimulatedAgent {
  CalendarAgent({super.latency});

  @override
  String get id => 'agent.calendar';
  @override
  String get name => 'CalendarAgent';
  @override
  TaskCategory get category => TaskCategory.calendar;
  @override
  String get description =>
      'Prepares scheduling decisions: finds slots, drafts invites, '
      'resolves conflicts.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements =>
      ['Participants', 'Duration', 'Time constraints'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Collect constraints',
          detail: 'Determine participants, duration and hard limits.',
          type: PlanStepType.preparation,
          estimatedMinutes: 2,
        ),
        PlanStep(
          order: 0,
          title: 'Propose slots',
          detail: 'Pick 2–3 candidate slots that fit the constraints.',
          type: PlanStepType.action,
          estimatedMinutes: 3,
        ),
        PlanStep(
          order: 0,
          title: 'Draft the invite',
          detail: 'Prepare title, agenda and attendee list.',
          type: PlanStepType.action,
          estimatedMinutes: 3,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'event': task.title,
        'proposedSlots': 3,
        'inviteDrafted': true,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      '${outcome.output['proposedSlots']} slots proposed, invite drafted.';
}
