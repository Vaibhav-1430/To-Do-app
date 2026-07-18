import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../parsing/response_parser.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Generates a study roadmap, breaks the topic into subtasks, builds a
/// revision plan and quiz, and saves the package as notes.
class StudyExecutionAgent extends ExecutionAgent {
  StudyExecutionAgent(super.services);

  @override
  String get id => 'agent.study';
  @override
  String get name => 'Study Agent';
  @override
  TaskCategory get category => TaskCategory.study;
  @override
  String get description =>
      'Builds a study roadmap, revision plan and quiz, and saves it as notes.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get capabilities => const [
        'Generate study roadmap',
        'Break chapter into subtasks',
        'Generate revision plan',
        'Generate quiz questions',
        'Track study progress',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Generate roadmap + quiz',
            detail: 'Roadmap, subtasks, revision plan, quiz.',
            type: PlanStepType.action,
            estimatedMinutes: 5),
        PlanStep(
            order: 0,
            title: 'Save study notes',
            detail: 'Export the package to notes.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    final subject = task.title;
    String markdown;
    List<String> subtasks = const [];
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.study(subject), jsonMode: true);
      final map = ResponseParser.tryParseObject(res.data) ?? {};
      final roadmap = ResponseParser.stringList(map, 'roadmap');
      subtasks = ResponseParser.stringList(map, 'subtasks');
      final revision = ResponseParser.str(map, 'revisionPlan');
      final quiz = (map['quiz'] as List?) ?? const [];
      markdown = _render(subject, roadmap, subtasks, revision, quiz);
    } catch (_) {
      markdown = '# Study plan: $subject\n\n'
          'Connect the AI provider to generate a full roadmap, revision plan '
          'and quiz.';
    }

    final output = ExecutionOutput(
      title: 'Study plan — $subject',
      format: OutputFormat.markdown,
      content: markdown,
      meta: {'subtasks': subtasks},
    );
    await services.exporter.saveToFile(output);

    return AgentExecutionResult(
      output: output,
      summary: 'Study plan for "$subject" generated'
          '${subtasks.isEmpty ? '' : ' (${subtasks.length} units)'} and saved '
          'to notes.',
    );
  }

  String _render(String subject, List<String> roadmap, List<String> subtasks,
      String revision, List quiz) {
    final b = StringBuffer('# Study plan: $subject\n\n');
    if (roadmap.isNotEmpty) {
      b.writeln('## Roadmap');
      for (final r in roadmap) {
        b.writeln('- $r');
      }
      b.writeln();
    }
    if (subtasks.isNotEmpty) {
      b.writeln('## Units');
      for (final s in subtasks) {
        b.writeln('- [ ] $s');
      }
      b.writeln();
    }
    if (revision.isNotEmpty) b.writeln('## Revision plan\n$revision\n');
    if (quiz.isNotEmpty) {
      b.writeln('## Quiz');
      for (final q in quiz) {
        if (q is Map) {
          b.writeln('- **Q:** ${q['q']}\n  **A:** ${q['a']}');
        }
      }
    }
    return b.toString();
  }
}
