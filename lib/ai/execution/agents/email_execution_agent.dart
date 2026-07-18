import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../parsing/response_parser.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../device/device_actions.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Generates a professional email (subject + body) and opens the default mail
/// client with it drafted. Sending is the user's action.
class EmailExecutionAgent extends ExecutionAgent {
  EmailExecutionAgent(super.services);

  @override
  String get id => 'agent.email';
  @override
  String get name => 'Email Agent';
  @override
  TaskCategory get category => TaskCategory.email;
  @override
  String get description =>
      'Generates a professional email with a subject line and opens your mail '
      'client with the draft ready.';
  @override
  bool get supportsAutoExecution => false;

  @override
  List<String> get capabilities => const [
        'Generate professional email',
        'Subject generation',
        'Open default email client with draft',
        'Track completion after you send',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Draft email',
            detail: 'Generate subject and body.',
            type: PlanStepType.action,
            estimatedMinutes: 2),
        PlanStep(
            order: 0,
            title: 'Open mail client',
            detail: 'Open the default email client with the draft.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    final recipient = task.entities.isNotEmpty ? task.entities.first : null;

    String subject;
    String body;
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.email(task.title), jsonMode: true);
      final map = ResponseParser.tryParseObject(res.data) ?? {};
      subject = ResponseParser.str(map, 'subject', 'Re: ${task.title}');
      body = ResponseParser.str(map, 'body', _templateBody(task.title));
    } catch (_) {
      subject = 'Re: ${task.title}';
      body = _templateBody(task.title);
    }

    final LaunchResult launch =
        await services.device.openEmail(subject: subject, body: body);

    final output = ExecutionOutput(
      title: 'Email — $subject',
      format: OutputFormat.text,
      content: 'Subject: $subject\n\n$body',
      meta: {'subject': subject, 'recipient': recipient ?? ''},
    );

    return AgentExecutionResult(
      output: output,
      needsUserConfirmation: true,
      summary: launch.launched
          ? 'Email drafted (subject "$subject") and your mail client opened.'
          : 'Email drafted. ${launch.detail}',
      deviceNotes: [launch.detail],
    );
  }

  String _templateBody(String task) =>
      'Hello,\n\nI\'m writing regarding ${task.toLowerCase()}.\n\n'
      'Best regards,';
}
