import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../parsing/response_parser.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Researches a topic via the AI provider, produces a structured summary and
/// key points, and saves notes to HoneyDo.
class ResearchExecutionAgent extends ExecutionAgent {
  ResearchExecutionAgent(super.services);

  @override
  String get id => 'agent.research';
  @override
  String get name => 'Research Agent';
  @override
  TaskCategory get category => TaskCategory.research;
  @override
  String get description =>
      'Researches a topic, extracts key points and saves structured notes.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get capabilities => const [
        'Research topic using the configured AI provider',
        'Generate structured summary',
        'Extract key points',
        'Save notes to HoneyDo',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Research topic',
            detail: 'Summary + key points + notes.',
            type: PlanStepType.action,
            estimatedMinutes: 6),
        PlanStep(
            order: 0,
            title: 'Save notes',
            detail: 'Store the research notes.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    final topic = task.entities.isNotEmpty ? task.entities.first : task.title;
    String summary;
    List<String> keyPoints = const [];
    String notes;
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.research(topic), jsonMode: true);
      final map = ResponseParser.tryParseObject(res.data) ?? {};
      summary = ResponseParser.str(map, 'summary');
      keyPoints = ResponseParser.stringList(map, 'keyPoints');
      notes = ResponseParser.str(map, 'notes');
    } catch (_) {
      summary = 'Connect the AI provider to research "$topic".';
      notes = '';
    }

    final b = StringBuffer('# Research: $topic\n\n')
      ..writeln('## Summary\n$summary\n');
    if (keyPoints.isNotEmpty) {
      b.writeln('## Key points');
      for (final k in keyPoints) {
        b.writeln('- $k');
      }
      b.writeln();
    }
    if (notes.isNotEmpty) b.writeln('## Notes\n$notes');

    final output = ExecutionOutput(
      title: 'Research — $topic',
      format: OutputFormat.markdown,
      content: b.toString(),
      meta: {'keyPoints': keyPoints},
    );
    await services.exporter.saveToFile(output);

    return AgentExecutionResult(
      output: output,
      summary: 'Research summary for "$topic" generated'
          '${keyPoints.isEmpty ? '' : ' (${keyPoints.length} key points)'} '
          'and saved to notes.',
    );
  }
}
