import '../../models/task.dart';
import '../agent_router/agent_router.dart';
import '../agents/base_agent.dart';
import '../classifiers/intent_detector.dart';
import '../classifiers/task_classifier.dart';
import '../planner/execution_planner.dart';
import 'ai_task_metadata.dart';
import 'ai_types.dart';
import 'task_analyzer.dart';

/// Mutable context threaded through the pipeline stages.
class TaskUnderstandingContext {
  final Task task;
  AgentTaskInput? input;
  TaskAnalysis? analysis;
  TaskIntent? intent;
  ClassificationResult? classification;
  RoutingDecision? routing;
  dynamic plan; // ExecutionPlan — typed loosely to avoid stage coupling
  String? degradedReason;

  TaskUnderstandingContext(this.task);
}

/// One modular stage of the understanding flow. Stages are composed in a
/// list — adding/removing/reordering stages never touches other stages.
abstract class PipelineStage {
  String get name;
  Future<void> run(TaskUnderstandingContext ctx);
}

class AnalysisStage implements PipelineStage {
  final TaskAnalyzer _analyzer;
  AnalysisStage(this._analyzer);

  @override
  String get name => 'analysis';

  @override
  Future<void> run(TaskUnderstandingContext ctx) async {
    ctx.analysis = _analyzer.analyze(ctx.task.title, ctx.task.description);
    ctx.input = AgentTaskInput.fromTask(ctx.task, analysis: ctx.analysis);
  }
}

class ClassificationStage implements PipelineStage {
  final TaskClassifier _classifier;
  ClassificationStage(this._classifier);

  @override
  String get name => 'classification';

  @override
  Future<void> run(TaskUnderstandingContext ctx) async {
    ctx.classification = await _classifier.classify(ctx.analysis!);
  }
}

class IntentStage implements PipelineStage {
  final IntentDetector _detector;
  IntentStage(this._detector);

  @override
  String get name => 'intent';

  @override
  Future<void> run(TaskUnderstandingContext ctx) async {
    ctx.intent =
        await _detector.detect(ctx.analysis!, ctx.classification!.category);
  }
}

class RoutingStage implements PipelineStage {
  final AgentRouter _router;
  RoutingStage(this._router);

  @override
  String get name => 'routing';

  @override
  Future<void> run(TaskUnderstandingContext ctx) async {
    ctx.routing = await _router.route(ctx.input!, ctx.classification!);
  }
}

class PlanningStage implements PipelineStage {
  final ExecutionPlanner _planner;
  PlanningStage(this._planner);

  @override
  String get name => 'planning';

  @override
  Future<void> run(TaskUnderstandingContext ctx) async {
    ctx.plan = await _planner.plan(ctx.input!, ctx.routing!);
  }
}

/// Orchestrates: Analyze → Classify → Intent → Route → Plan → Metadata.
/// Never throws — a failed stage produces degraded-but-valid metadata so
/// task creation is never blocked by the AI layer.
class TaskUnderstandingPipeline {
  final List<PipelineStage> stages;
  final String version;

  TaskUnderstandingPipeline({required this.stages, this.version = 'pipeline.v1'});

  Future<AiTaskMetadata> process(Task task) async {
    final ctx = TaskUnderstandingContext(task);

    for (final stage in stages) {
      try {
        await stage.run(ctx);
      } catch (e) {
        ctx.degradedReason = 'Stage "${stage.name}" failed: $e';
        break;
      }
    }

    return _finalize(ctx);
  }

  AiTaskMetadata _finalize(TaskUnderstandingContext ctx) {
    final routing = ctx.routing;
    return AiTaskMetadata(
      category: ctx.classification?.category ?? TaskCategory.general,
      intent: ctx.intent ?? TaskIntent.unknown,
      confidence: ctx.classification?.confidence ?? 0,
      agentId: routing?.agent.id ?? 'agent.planner',
      agentName: routing?.agent.name ?? 'PlannerAgent',
      status: AiTaskStatus.ready,
      plan: ctx.plan,
      pipelineVersion: version,
      note: ctx.degradedReason,
    );
  }
}
