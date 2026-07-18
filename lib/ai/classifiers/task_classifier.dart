import '../ai_engine/ai_types.dart';
import '../ai_engine/task_analyzer.dart';

/// Result of classifying a task into a [TaskCategory].
class ClassificationResult {
  final TaskCategory category;

  /// 0..1 — how sure the classifier is.
  final double confidence;

  /// Which signals produced the decision (for explainability / debugging).
  final List<String> signals;

  const ClassificationResult({
    required this.category,
    required this.confidence,
    required this.signals,
  });
}

/// Contract for any classifier implementation.
///
/// The shipped implementation is keyword-based ([KeywordTaskClassifier] in
/// keyword_task_classifier.dart). To upgrade to an LLM, implement this same
/// interface (e.g. `LlmTaskClassifier`) and swap it in at the [AiCore]
/// composition root — nothing else in the system changes.
abstract class TaskClassifier {
  Future<ClassificationResult> classify(TaskAnalysis analysis);
}
