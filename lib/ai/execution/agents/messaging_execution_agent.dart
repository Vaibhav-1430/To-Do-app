import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../device/device_actions.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Prepares a message (AI-worded), then opens WhatsApp with it prefilled.
/// Sending is the user's action — we open the app, they confirm.
class MessagingExecutionAgent extends ExecutionAgent {
  MessagingExecutionAgent(super.services);

  @override
  String get id => 'agent.messaging';
  @override
  String get name => 'Messaging Agent';
  @override
  TaskCategory get category => TaskCategory.messaging;
  @override
  String get description =>
      'Drafts a better-worded message and opens your messaging app with it '
      'ready to send.';
  @override
  bool get supportsAutoExecution => false;

  @override
  List<String> get capabilities => const [
        'Understand recipient and message',
        'Generate better wording',
        'Open the messaging app with the message prepared',
        'Mark completed after you confirm sending',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Draft message',
            detail: 'Generate a natural message for the task.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
        PlanStep(
            order: 0,
            title: 'Open messaging app',
            detail: 'Open WhatsApp with the message prefilled.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    final recipient = task.entities.isNotEmpty ? task.entities.first : null;

    // Real wording via the AI brain; template fallback if unavailable.
    String message;
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.message(task.title, recipient),
              temperature: 0.7, maxTokens: 200);
      message = res.data.trim();
    } catch (_) {
      message = _template(task.title, recipient);
    }
    if (message.isEmpty) message = _template(task.title, recipient);

    // Open the real app with the message prepared.
    final LaunchResult launch =
        await services.device.openMessaging(message: message);

    final output = ExecutionOutput(
      title: 'Message — ${task.title}',
      format: OutputFormat.text,
      content: message,
      meta: {'recipient': recipient ?? 'unspecified'},
    );

    return AgentExecutionResult(
      output: output,
      needsUserConfirmation: true,
      summary: launch.launched
          ? 'Message drafted and your messaging app was opened. '
              'Confirm once sent.'
          : 'Message drafted. ${launch.detail}',
      deviceNotes: [launch.detail],
    );
  }

  String _template(String task, String? recipient) =>
      'Hey${recipient != null ? ' $recipient' : ''}! Quick note about: $task.';
}
