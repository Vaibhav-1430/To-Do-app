import '../../services/llm/llm_client.dart';
import '../models/ai_response.dart';
import '../models/chat_message.dart';
import '../models/daily_plan.dart';
import '../models/llm_task_analysis.dart';
import '../models/parsed_task.dart';
import '../models/task_summary.dart';
import '../prompts/ai_context.dart';
import 'ai_repository.dart';

/// Groq-primary, fallback-on-failure repository.
///
/// Tries [primary] (the live LLM) first; on any [Exception] — missing key,
/// rate limit, timeout, bad JSON — it transparently returns the offline
/// [fallback] result instead of throwing. This is what guarantees the app
/// never breaks because of the AI layer, while still using the real model
/// whenever possible. The [AIResponse.source] tells callers which path ran.
class CompositeRepository implements AIRepository {
  final AIRepository primary;
  final AIRepository fallback;

  /// Optional hook so the app can surface "AI degraded to offline" once,
  /// without spamming. Receives the error.
  final void Function(Object error)? onFallback;

  CompositeRepository({
    required this.primary,
    required this.fallback,
    this.onFallback,
  });

  @override
  bool get isLive => primary.isLive;

  @override
  String get providerName => primary.isLive ? primary.providerName : fallback.providerName;

  Future<AIResponse<T>> _guard<T>(
    Future<AIResponse<T>> Function(AIRepository repo) op,
  ) async {
    if (!primary.isLive) return op(fallback);
    try {
      return await op(primary);
    } catch (e) {
      onFallback?.call(e);
      return op(fallback);
    }
  }

  @override
  Future<AIResponse<LlmTaskAnalysis>> analyzeTask({
    required String title,
    required String description,
    required DateTime now,
  }) =>
      _guard((r) => r.analyzeTask(
          title: title, description: description, now: now));

  @override
  Future<AIResponse<ParsedTask>> parseNaturalTask({
    required String input,
    required DateTime now,
  }) =>
      _guard((r) => r.parseNaturalTask(input: input, now: now));

  @override
  Future<AIResponse<TaskSummary>> summarizeTask({
    required String title,
    required String description,
    required String status,
    required AiContext context,
  }) =>
      _guard((r) => r.summarizeTask(
          title: title,
          description: description,
          status: status,
          context: context));

  @override
  Future<AIResponse<DailyPlan>> planDay({required AiContext context}) =>
      _guard((r) => r.planDay(context: context));

  @override
  Future<AIResponse<String>> smartReminder({
    required String title,
    required int stage,
    required DateTime due,
    required AiContext context,
  }) =>
      _guard((r) => r.smartReminder(
          title: title, stage: stage, due: due, context: context));

  @override
  Future<AIResponse<String>> chat({
    required AiContext context,
    required List<ChatMessage> history,
    required String userMessage,
  }) =>
      _guard((r) =>
          r.chat(context: context, history: history, userMessage: userMessage));

  @override
  Future<AIResponse<String>> generate(
    List<LlmMessage> messages, {
    bool jsonMode = false,
    double temperature = 0.4,
    int maxTokens = 1400,
  }) =>
      _guard((r) => r.generate(messages,
          jsonMode: jsonMode,
          temperature: temperature,
          maxTokens: maxTokens));
}
