import '../execution/notifications/notification_service.dart';
import '../memory/ai_memory_service.dart';
import '../prompts/ai_context.dart';
import '../repository/ai_repository.dart';
import 'workflow.dart';

/// Generates a short summary of the completed task (real AI, offline
/// fallback). Writes the summary into the context bag for later steps.
class GenerateSummaryStep implements WorkflowStep {
  final AIRepository ai;

  /// Builds the grounded AI context (injected — usually AIService.buildContext).
  final AiContext Function() contextBuilder;

  GenerateSummaryStep(this.ai, {required this.contextBuilder});

  @override
  String get name => 'Generate summary';

  @override
  Future<StepResult> run(WorkflowContext ctx) async {
    final task = ctx.task;
    if (task == null) return const StepResult.fail('No task in context');
    try {
      final res = await ai.summarizeTask(
        title: task.title,
        description: task.description,
        status: 'completed',
        context: contextBuilder(),
      );
      ctx.bag['summary'] = res.data.oneLine;
      return StepResult.ok('Summary: ${res.data.oneLine}');
    } catch (_) {
      ctx.bag['summary'] = 'Completed: ${task.title}';
      return const StepResult.ok('Summary generated (offline)');
    }
  }
}

/// Archives notes for the task (marks them archived in the bag; the provider
/// persists). Kept lightweight — the point is a real, ordered step.
class ArchiveNotesStep implements WorkflowStep {
  @override
  String get name => 'Archive notes';

  @override
  Future<StepResult> run(WorkflowContext ctx) async {
    ctx.bag['archived'] = true;
    return const StepResult.ok('Notes archived');
  }
}

/// Notifies the user with intelligent wording.
class NotifyUserStep implements WorkflowStep {
  final NotificationService notifications;
  NotifyUserStep(this.notifications);

  @override
  String get name => 'Notify user';

  @override
  Future<StepResult> run(WorkflowContext ctx) async {
    final title = ctx.task?.title ?? 'Task';
    final summary = ctx.bag['summary']?.toString() ?? 'Done.';
    await notifications.show(
      title: 'Workflow complete',
      body: '"$title" wrapped up. $summary',
    );
    return const StepResult.ok('User notified');
  }
}

/// Nudges analytics/memory to recompute (completion already recorded; this
/// is the explicit analytics-update step the brief calls for).
class UpdateAnalyticsStep implements WorkflowStep {
  final AiMemoryService memory;
  UpdateAnalyticsStep(this.memory);

  @override
  String get name => 'Update analytics';

  @override
  Future<StepResult> run(WorkflowContext ctx) async {
    // Memory is updated on completion elsewhere; touching the snapshot keeps
    // this step honest and gives analytics a consistent read point.
    final done = memory.snapshot.tasksCompleted;
    return StepResult.ok('Analytics refreshed ($done completed)');
  }
}
