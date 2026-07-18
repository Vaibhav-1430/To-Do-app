import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../parsing/response_parser.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../execution_agent.dart';
import '../execution_output.dart';

/// Understands a coding task, generates an explanation + optimized solution,
/// and saves it locally. Never submits to online judges (per the brief).
class CodingExecutionAgent extends ExecutionAgent {
  CodingExecutionAgent(super.services);

  @override
  String get id => 'agent.coding';
  @override
  String get name => 'Coding Agent';
  @override
  TaskCategory get category => TaskCategory.coding;
  @override
  String get description =>
      'Explains the approach, generates an optimized solution and saves it as '
      'a code file for your review.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get capabilities => const [
        'Understand coding task',
        'Generate explanation',
        'Generate optimized code',
        'Save code locally / export to file',
        'Mark completed after your review',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Generate solution',
            detail: 'Explanation + optimized code.',
            type: PlanStepType.action,
            estimatedMinutes: 5),
        PlanStep(
            order: 0,
            title: 'Save code file',
            detail: 'Export the solution to a local file.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    String language = 'text';
    String explanation;
    String code;
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.code(task.title), jsonMode: true);
      final map = ResponseParser.tryParseObject(res.data) ?? {};
      language = ResponseParser.str(map, 'language', 'text');
      explanation = ResponseParser.str(map, 'explanation',
          'Approach outline for ${task.title}.');
      code = ResponseParser.str(map, 'code', '// solution pending');
    } catch (_) {
      explanation =
          'Offline: break "${task.title}" into inputs, approach, edge cases '
          'and complexity, then implement and test.';
      code = '// Connect the AI provider to generate a full solution.';
    }

    final codeOutput = ExecutionOutput(
      title: 'Solution — ${task.title}',
      format: OutputFormat.code,
      content: code,
      language: language,
      meta: {'explanation': explanation},
    );

    // Persist the code file locally (real file write).
    final export = await services.exporter.saveToFile(codeOutput);

    // The artifact returned to the report bundles explanation + code.
    final output = ExecutionOutput(
      title: codeOutput.title,
      format: OutputFormat.markdown,
      content: '# ${task.title}\n\n## Explanation\n$explanation\n\n'
          '## Solution (`$language`)\n```$language\n$code\n```',
      language: language,
      meta: {'savedPath': export.path ?? '', 'explanation': explanation},
    );

    return AgentExecutionResult(
      output: output,
      needsUserConfirmation: true, // user reviews before marking done
      summary: export.success
          ? 'Solution generated and saved (${export.path}). Review, then '
              'mark complete.'
          : 'Solution generated. ${export.detail}',
      deviceNotes: [export.detail],
    );
  }
}
