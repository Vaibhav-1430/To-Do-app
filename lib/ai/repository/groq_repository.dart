import '../../models/task.dart';
import '../../services/llm/llm_client.dart';
import '../ai_engine/ai_types.dart';
import '../models/ai_response.dart';
import '../models/chat_message.dart';
import '../models/daily_plan.dart';
import '../models/llm_task_analysis.dart';
import '../models/parsed_task.dart';
import '../models/task_summary.dart';
import '../parsing/response_cache.dart';
import '../parsing/response_parser.dart';
import '../prompts/ai_context.dart';
import '../prompts/chat_prompt.dart';
import '../prompts/classification_prompt.dart';
import '../prompts/daily_planning_prompt.dart';
import '../prompts/nl_task_prompt.dart';
import '../prompts/reminder_prompt.dart';
import '../prompts/summary_prompt.dart';
import 'ai_repository.dart';

/// LLM-backed [AIRepository]. Provider-agnostic: it depends on [LlmClient],
/// so the same class works with Groq, OpenAI, Claude or Gemini — only the
/// injected client changes.
///
/// Structured methods use JSON mode + [ResponseParser]; text methods return
/// prose. Structured results are cached to dedupe identical requests.
class GroqRepository implements AIRepository {
  final LlmClient _client;
  final ResponseCache<Map<String, dynamic>> _jsonCache;

  GroqRepository(
    this._client, {
    ResponseCache<Map<String, dynamic>>? cache,
  }) : _jsonCache = cache ?? ResponseCache<Map<String, dynamic>>();

  @override
  bool get isLive => _client.isConfigured;

  @override
  String get providerName => _client.providerName;

  AiSource _sourceFor(bool cached) => cached ? AiSource.cache : AiSource.groq;

  String _iso(DateTime d) => d.toIso8601String();

  /// Run a JSON-returning prompt with caching keyed by [cacheKey].
  Future<(Map<String, dynamic>, bool)> _json(
    String cacheKey,
    List<LlmMessage> messages, {
    double temperature = 0.3,
    int maxTokens = 1024,
  }) async {
    final cached = _jsonCache.get(cacheKey);
    if (cached != null) return (cached, true);

    final response = await _client.complete(LlmRequest(
      messages: messages,
      temperature: temperature,
      maxTokens: maxTokens,
      jsonMode: true,
    ));

    final parsed = ResponseParser.tryParseObject(response.content);
    if (parsed == null) {
      throw const LlmException(
          LlmErrorKind.badResponse, 'Model did not return valid JSON.');
    }
    _jsonCache.put(cacheKey, parsed);
    return (parsed, false);
  }

  // ---- task understanding ---------------------------------------------

  @override
  Future<AIResponse<LlmTaskAnalysis>> analyzeTask({
    required String title,
    required String description,
    required DateTime now,
  }) async {
    final (map, cached) = await _json(
      'analyze::$title::$description',
      ClassificationPrompt.build(
        title: title,
        description: description,
        nowIso: _iso(now),
      ),
    );

    final offset =
        ResponseParser.intOr(map, 'suggestedReminderOffsetMinutes', -1);
    DateTime? reminderAt;
    // If the model gave an offset, we can't know due yet here; leave the
    // absolute time null and let callers derive it. Keep the text hint.

    final analysis = LlmTaskAnalysis(
      category: TaskCategoryX.fromKey(ResponseParser.str(map, 'category')),
      intent: TaskIntentX.fromKey(ResponseParser.str(map, 'intent')),
      priority: TaskPriorityX.fromKey(ResponseParser.str(map, 'priority')),
      estimatedDurationText:
          ResponseParser.str(map, 'estimatedDurationText', 'unknown'),
      estimatedMinutes: ResponseParser.intOr(map, 'estimatedMinutes', 30),
      difficulty: ResponseParser.str(map, 'difficulty', 'medium'),
      suggestedReminderText:
          ResponseParser.str(map, 'suggestedReminderText', 'None'),
      suggestedReminderAt: reminderAt,
      suggestedAgentId:
          ResponseParser.str(map, 'suggestedAgentId', 'agent.planner'),
      reasoning: ResponseParser.str(map, 'reasoning'),
      tags: ResponseParser.stringList(map, 'tags'),
    );
    // offset intentionally unused for absolute time here; retained for future
    // due-relative reminder derivation by the caller.
    assert(offset == offset);

    return AIResponse(
      data: analysis,
      source: _sourceFor(cached),
      model: _client.providerName,
    );
  }

  @override
  Future<AIResponse<ParsedTask>> parseNaturalTask({
    required String input,
    required DateTime now,
  }) async {
    final (map, cached) = await _json(
      'nl::$input',
      NlTaskPrompt.build(input: input, nowIso: _iso(now)),
    );

    final parsed = ParsedTask(
      title: ResponseParser.str(map, 'title', input),
      description: ResponseParser.str(map, 'description'),
      category: TaskCategoryX.fromKey(ResponseParser.str(map, 'category')),
      priority: TaskPriorityX.fromKey(ResponseParser.str(map, 'priority')),
      dueDate: ResponseParser.dateOrNull(map, 'dueDateIso'),
      reminder: ResponseParser.dateOrNull(map, 'reminderIso'),
      estimatedMinutes: ResponseParser.intOr(map, 'estimatedMinutes', 30),
      aiNotes: ResponseParser.str(map, 'aiNotes'),
      tags: ResponseParser.stringList(map, 'tags'),
      isRecurring: ResponseParser.boolOr(map, 'isRecurring', false),
      recurrenceNote: ResponseParser.str(map, 'recurrenceNote').isEmpty
          ? null
          : ResponseParser.str(map, 'recurrenceNote'),
    );

    return AIResponse(
      data: parsed,
      source: _sourceFor(cached),
      model: _client.providerName,
    );
  }

  @override
  Future<AIResponse<TaskSummary>> summarizeTask({
    required String title,
    required String description,
    required String status,
    required AiContext context,
  }) async {
    final (map, cached) = await _json(
      'summary::$title::$status',
      SummaryPrompt.build(
        title: title,
        description: description,
        status: status,
        contextBlock: context.render(),
      ),
    );
    return AIResponse(
      data: TaskSummary.fromMap(map),
      source: _sourceFor(cached),
      model: _client.providerName,
    );
  }

  @override
  Future<AIResponse<DailyPlan>> planDay({required AiContext context}) async {
    // Cache key includes the task-id set + hour so re-taps dedupe but the
    // plan refreshes as tasks change or time advances.
    final ids = context.todayTasks.map((t) => t.id).join(',');
    final (map, cached) = await _json(
      'plan::${context.now.hour}::$ids',
      DailyPlanningPrompt.build(contextBlock: context.render()),
      maxTokens: 1600,
    );
    return AIResponse(
      data: DailyPlan.fromMap(map),
      source: _sourceFor(cached),
      model: _client.providerName,
    );
  }

  // ---- prose methods ---------------------------------------------------

  @override
  Future<AIResponse<String>> smartReminder({
    required String title,
    required int stage,
    required DateTime due,
    required AiContext context,
  }) async {
    final response = await _client.complete(LlmRequest(
      messages: ReminderPrompt.build(
        title: title,
        stage: stage,
        dueIso: _iso(due),
        contextBlock: context.render(),
      ),
      temperature: 0.6,
      maxTokens: 160,
    ));
    return AIResponse(
      data: response.content,
      source: AiSource.groq,
      model: response.model,
    );
  }

  @override
  Future<AIResponse<String>> chat({
    required AiContext context,
    required List<ChatMessage> history,
    required String userMessage,
  }) async {
    final response = await _client.complete(LlmRequest(
      messages: ChatPrompt.build(
        contextBlock: context.render(),
        history: history,
        userMessage: userMessage,
      ),
      temperature: 0.7,
      maxTokens: 1400,
    ));
    return AIResponse(
      data: response.content,
      source: AiSource.groq,
      model: response.model,
    );
  }

  @override
  Future<AIResponse<String>> generate(
    List<LlmMessage> messages, {
    bool jsonMode = false,
    double temperature = 0.4,
    int maxTokens = 1400,
  }) async {
    final response = await _client.complete(LlmRequest(
      messages: messages,
      temperature: temperature,
      maxTokens: maxTokens,
      jsonMode: jsonMode,
    ));
    return AIResponse(
      data: response.content,
      source: AiSource.groq,
      model: response.model,
    );
  }
}
