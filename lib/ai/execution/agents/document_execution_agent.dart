import '../../ai_engine/ai_types.dart';
import '../../agents/base_agent.dart';
import '../../planner/execution_plan.dart';
import '../../prompts/execution_prompts.dart';
import '../execution_agent.dart';
import '../execution_output.dart';
import '../output/output_exporter.dart';

/// Drafts a document (resume, application, meeting notes) as markdown and
/// exports it to a PDF-ready file.
class DocumentExecutionAgent extends ExecutionAgent {
  DocumentExecutionAgent(super.services);

  @override
  String get id => 'agent.document';
  @override
  String get name => 'Document Agent';
  @override
  TaskCategory get category => TaskCategory.document;
  @override
  String get description =>
      'Drafts documents as markdown and exports PDF-ready content.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get capabilities => const [
        'Generate resume',
        'Draft application',
        'Draft meeting notes',
        'Generate markdown',
        'Export PDF-ready content',
      ];

  @override
  List<PlanStep> planSteps(AgentTaskInput task) => const [
        PlanStep(
            order: 0,
            title: 'Draft document',
            detail: 'Generate structured markdown.',
            type: PlanStepType.action,
            estimatedMinutes: 6),
        PlanStep(
            order: 0,
            title: 'Export PDF',
            detail: 'Render a PDF-ready file.',
            type: PlanStepType.action,
            estimatedMinutes: 1),
      ];

  @override
  Future<AgentExecutionResult> produce(AgentTaskInput task) async {
    String markdown;
    try {
      final res = await services.ai
          .generate(ExecutionPrompts.document(task.title), maxTokens: 1800);
      markdown = res.data.trim();
    } catch (_) {
      markdown = '# ${task.title}\n\n'
          'Connect the AI provider to generate the full document.';
    }
    if (markdown.isEmpty) markdown = '# ${task.title}\n';

    final output = ExecutionOutput(
      title: task.title,
      format: OutputFormat.pdfReady,
      content: markdown,
    );

    // Save markdown and a PDF-ready export (real file writes).
    await services.exporter.saveToFile(output);
    final ExportResult pdf = await services.exporter.saveAsPdf(output);

    return AgentExecutionResult(
      output: output,
      needsUserConfirmation: true,
      summary: pdf.success
          ? 'Document drafted and exported (${pdf.path}). Review before use.'
          : 'Document drafted. ${pdf.detail}',
      deviceNotes: [pdf.detail],
    );
  }
}
