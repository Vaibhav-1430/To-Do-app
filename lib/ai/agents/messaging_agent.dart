import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class MessagingAgent extends SimulatedAgent {
  MessagingAgent({super.latency});

  @override
  String get id => 'agent.messaging';
  @override
  String get name => 'MessagingAgent';
  @override
  TaskCategory get category => TaskCategory.messaging;
  @override
  String get description =>
      'Drafts messages and prepares conversations. Sending requires a '
      'connected messaging integration.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'No messaging provider is connected; the agent can draft but not send.';

  @override
  List<String> get requirements =>
      ['Recipient identity', 'Message intent', 'Preferred channel'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => [
        PlanStep(
          order: 0,
          title: 'Identify recipient',
          detail: 'Resolve who to contact'
              '${task.entities.isNotEmpty ? ' (likely: ${task.entities.first})' : ''}.',
          type: PlanStepType.preparation,
          estimatedMinutes: 1,
        ),
        const PlanStep(
          order: 0,
          title: 'Draft message',
          detail: 'Compose a message matching the task intent and tone.',
          type: PlanStepType.action,
          estimatedMinutes: 3,
        ),
        const PlanStep(
          order: 0,
          title: 'Send (needs approval)',
          detail: 'Deliver via the connected channel once available.',
          type: PlanStepType.action,
          estimatedMinutes: 1,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'recipient': task.entities.isNotEmpty ? task.entities.first : 'unknown',
        'draft': 'Hey${task.entities.isNotEmpty ? ' ${task.entities.first}' : ''}! '
            'Quick note about: ${task.title}.',
        'channel': 'unconnected',
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Draft prepared for ${outcome.output['recipient']}.';
}
