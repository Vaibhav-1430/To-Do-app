import '../ai_engine/ai_types.dart';
import '../planner/execution_plan.dart';
import 'base_agent.dart';
import 'simulated_agent.dart';

class DocumentAgent extends SimulatedAgent {
  DocumentAgent({super.latency});

  @override
  String get id => 'agent.document';
  @override
  String get name => 'DocumentAgent';
  @override
  TaskCategory get category => TaskCategory.document;
  @override
  String get description =>
      'Outlines and drafts documents: resumes, reports, letters, decks.';
  @override
  bool get supportsAutoExecution => true;

  @override
  List<String> get requirements =>
      ['Document type', 'Audience', 'Key content points'];

  @override
  List<PlanStep> domainSteps(AgentTaskInput task) => const [
        PlanStep(
          order: 0,
          title: 'Define structure',
          detail: 'Choose sections appropriate to the document type.',
          type: PlanStepType.preparation,
          estimatedMinutes: 4,
        ),
        PlanStep(
          order: 0,
          title: 'Draft section outlines',
          detail: 'Write bullet-level content for every section.',
          type: PlanStepType.action,
          estimatedMinutes: 12,
        ),
        PlanStep(
          order: 0,
          title: 'Polish checklist',
          detail: 'Note formatting, tone and review items.',
          type: PlanStepType.action,
          estimatedMinutes: 4,
        ),
      ];

  @override
  Map<String, dynamic> simulateOutput(AgentTaskInput task) => {
        'documentType': task.title,
        'sections': 5,
        'outlineReady': true,
      };

  @override
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Outline drafted with ${outcome.output['sections']} sections.';
}
