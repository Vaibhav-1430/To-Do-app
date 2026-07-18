import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../models/daily_plan.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/ai_context.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Reorders the day, suggests breaks, reschedules overdue tasks and balances
/// workload. Unlike content agents, it needs the whole schedule, so it is
/// given a context builder at construction (DI) rather than reaching for
/// global state.
class PlannerExecutionAgent extends ExecutionAgent {
  /// Supplies the live day context (today's tasks, streak, memory).
  final AiContext Function() contextBuilder;

  PlannerExecutionAgent(super.services, {required this.contextBuilder});

  @override
  String get id => 'agent.planner';
  @override
  String get name => 'Planner Agent';
  @override
  TaskCategory get category => TaskCategory.planning;
  @override
  String get description =>
      'Reorders your day, suggests breaks, reschedules overdue tasks and '
      'balances workload.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get capabilities => const [
        "Reorder today's schedule",
        'Suggest breaks',
        'Reschedule overdue tasks',
        'Balance workload',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Build optimized timeline',
            detail: 'Prioritize, insert breaks, balance load.',
            type: PlanStepType.action,
            estimatedMinutes: 3),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    final context = contextBuilder();
    DailyPlan plan;
    try {
      final res = await services.ai.planDay(context: context);
      plan = res.data;
    } catch (_) {
      plan = DailyPlan(
        headline: 'Basic order',
        blocks: const [],
        coachingNote:
            'Connect the AI provider for smart prioritization and breaks.',
      );
    }

    final b = StringBuffer('# ${plan.headline}\n\n');
    for (final block in plan.blocks) {
      final tag = block.isBreak ? '☕ Break' : '📌';
      b.writeln('- **${block.startTime}–${block.endTime}** $tag '
          '${block.title}${block.note != null ? ' — ${block.note}' : ''}');
    }
    if (plan.coachingNote.isNotEmpty) {
      b.writeln('\n> ${plan.coachingNote}');
    }

    final output = ExecutionOutput(
      title: 'Day plan — ${context.now.toIso8601String().substring(0, 10)}',
      format: OutputFormat.markdown,
      content: b.toString(),
      meta: {'blocks': plan.blocks.length},
    );

    return AgentExecutionResult(
      output: output,
      summary: '${plan.headline} — ${plan.blocks.length} block(s) planned.',
    );
  }
}
