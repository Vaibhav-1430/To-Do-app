import '../ai_engine/task_analyzer.dart';
import '../repository/ai_repository.dart';
import 'keyword_task_classifier.dart';
import 'task_classifier.dart';

/// LLM-backed classifier that fulfils the Phase-2 [TaskClassifier] contract.
///
/// It delegates to the [AIRepository] (Groq-primary + offline fallback), so
/// the understanding pipeline transparently gains real intelligence. If the
/// repository is not live, it short-circuits to the keyword classifier to
/// avoid a pointless async hop.
///
/// This is exactly the swap Phase 2 promised: implement the existing
/// interface, wire it at the composition root, change nothing else.
class LlmTaskClassifier implements TaskClassifier {
  final AIRepository _repository;
  final KeywordTaskClassifier _fallback;

  LlmTaskClassifier(this._repository, {KeywordTaskClassifier? fallback})
      : _fallback = fallback ?? KeywordTaskClassifier();

  @override
  Future<ClassificationResult> classify(TaskAnalysis analysis) async {
    if (!_repository.isLive) return _fallback.classify(analysis);

    try {
      // The repository already handles fallback internally, but we guard
      // anyway so a classification never throws into the pipeline.
      final response = await _repository.analyzeTask(
        title: analysis.normalizedText,
        description: '',
        now: DateTime.now(),
      );
      final a = response.data;
      return ClassificationResult(
        category: a.category,
        // Real model → high confidence; treat as authoritative.
        confidence: response.isReal ? 0.9 : 0.4,
        signals: response.isReal
            ? ['groq', a.difficulty]
            : ['offline'],
      );
    } catch (_) {
      return _fallback.classify(analysis);
    }
  }
}
