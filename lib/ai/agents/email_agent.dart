import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class EmailAgent extends SimulatedAgent {
  EmailAgent({super.latency});

  @override
  String get id => 'agent.email';
  @override
  String get name => 'EmailAgent';
  @override
  TaskCategory get category => TaskCategory.email;
  @override
  String get description =>
      'Drafts structured emails with subject lines and tone control. '
      'Sending requires a connected mail account.';
  @override
  bool get supportsAutoExecution => false;
  @override
  String get autoExecutionBlockReason =>
      'No mail account is connected; the agent can draft but not send.';

  @override
  List<String> get requirements =>
      ['Recipient address', 'Subject intent', 'Formality level'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Determine recipient & tone',
          detail: 'Infer addressee and required formality from the task.',
          type: PlanStepType.preparation,
          estimatedMinutes: 2,
        ),
        PlanStep(
          order: 0,
          title: 'Draft subject + body',
          detail: 'Compose a clear subject line and a concise body.',
          type: PlanStepType.action,
          estimatedMinutes: 5,
        ),
        PlanStep(
          order: 0,
          title: 'Send (needs approval)',
          detail: 'Dispatch once a mail integration is connected.',
          type: PlanStepType.action,
          estimatedMinutes: 1,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'subject': 'Re: ${task.title}',
        'bodyPreview':
            'Dear ${task.entities.isNotEmpty ? task.entities.first : 'recipient'}, '
                'regarding ${task.title.toLowerCase()}…',
        'tone': 'professional',
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Email drafted with subject "${outcome.output['subject']}".';
}
