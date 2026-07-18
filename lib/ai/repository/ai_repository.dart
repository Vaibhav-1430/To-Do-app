import '../../services/llm/llm_client.dart';
import '../models/ai_response.dart';
import '../models/chat_message.dart';
import '../models/daily_plan.dart';
import '../models/llm_task_analysis.dart';
import '../models/parsed_task.dart';
import '../models/task_summary.dart';
import '../prompts/ai_context.dart';

/// The AI capability surface the app depends on.
///
/// Repository pattern: everything above this line (services, providers,
/// widgets) talks only to [AIRepository]. Everything below (Groq client,
/// prompts, parsing) is an implementation detail. Swapping providers or
/// going fully offline means providing a different [AIRepository] — callers
/// never change.
///
/// Every method returns an [AIResponse] whose `source` tells callers whether
/// the result came from the real model, the cache, or a fallback.
abstract class AIRepository {
  /// Whether a real model is reachable (key present). UI can badge accordingly.
  bool get isLive;

  /// The provider name for display ("Groq", "Offline").
  String get providerName;

  /// Rich task understanding (category/intent/priority/duration/agent/…).
  Future<AIResponse<LlmTaskAnalysis>> analyzeTask({
    required String title,
    required String description,
    required DateTime now,
  });

  /// Natural-language → structured task.
  Future<AIResponse<ParsedTask>> parseNaturalTask({
    required String input,
    required DateTime now,
  });

  /// The five-part task summary.
  Future<AIResponse<TaskSummary>> summarizeTask({
    required String title,
    required String description,
    required String status,
    required AiContext context,
  });

  /// "Plan my day" → structured timeline.
  Future<AIResponse<DailyPlan>> planDay({required AiContext context});

  /// An intelligent, motivating reminder line for a task.
  Future<AIResponse<String>> smartReminder({
    required String title,
    required int stage,
    required DateTime due,
    required AiContext context,
  });

  /// A grounded chat turn. History is prior conversation; [userMessage] is
  /// the new turn.
  Future<AIResponse<String>> chat({
    required AiContext context,
    required List<ChatMessage> history,
    required String userMessage,
  });

  /// Low-level generation used by executor agents to produce output content
  /// (code, emails, study plans, …). Returns the raw model text. Callers do
  /// their own parsing. Throws if the provider is unavailable/failing — the
  /// executor agents catch and fall back to templates.
  Future<AIResponse<String>> generate(
    List<LlmMessage> messages, {
    bool jsonMode = false,
    double temperature = 0.4,
    int maxTokens = 1400,
  });
}
