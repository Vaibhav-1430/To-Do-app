import '../../models/task.dart';
import '../../services/llm/llm_client.dart';
import '../ai_engine/task_analyzer.dart';
import '../classifiers/intent_detector.dart';
import '../classifiers/keyword_task_classifier.dart';
import '../models/ai_response.dart';
import '../models/chat_message.dart';
import '../models/daily_plan.dart';
import '../models/llm_task_analysis.dart';
import '../models/parsed_task.dart';
import '../models/task_summary.dart';
import '../prompts/ai_context.dart';
import 'ai_repository.dart';

/// Fully-offline [AIRepository]. Reuses the Phase-2 heuristic pipeline
/// (keyword classifier + intent detector) so the app is useful with no API
/// key and never crashes when the network is down. Every result is tagged
/// [AiSource.fallback] so the UI can be honest about it.
class FallbackRepository implements AIRepository {
  final TaskAnalyzer _analyzer;
  final KeywordTaskClassifier _classifier;
  final HeuristicIntentDetector _intent;

  FallbackRepository({
    TaskAnalyzer? analyzer,
    KeywordTaskClassifier? classifier,
    HeuristicIntentDetector? intent,
  })  : _analyzer = analyzer ?? TaskAnalyzer(),
        _classifier = classifier ?? KeywordTaskClassifier(),
        _intent = intent ?? HeuristicIntentDetector();

  @override
  bool get isLive => false;

  @override
  String get providerName => 'Offline';

  @override
  Future<AIResponse<LlmTaskAnalysis>> analyzeTask({
    required String title,
    required String description,
    required DateTime now,
  }) async {
    final analysis = _analyzer.analyze(title, description);
    final classification = await _classifier.classify(analysis);
    final intent = await _intent.detect(analysis, classification.category);

    return AIResponse(
      data: LlmTaskAnalysis(
        category: classification.category,
        intent: intent,
        priority: analysis.soundsUrgent
            ? TaskPriority.high
            : TaskPriority.medium,
        estimatedDurationText: '~${analysis.complexity * 15} min',
        estimatedMinutes: analysis.complexity * 15,
        difficulty: analysis.complexity >= 4
            ? 'hard'
            : (analysis.complexity >= 2 ? 'medium' : 'easy'),
        suggestedReminderText:
            analysis.mentionsDeadline ? 'Before the due date' : 'None',
        suggestedAgentId: 'agent.${classification.category.name}',
        reasoning:
            'Offline heuristic: matched "${classification.signals.join(', ')}".',
        tags: analysis.keywords.take(3).toList(),
      ),
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<ParsedTask>> parseNaturalTask({
    required String input,
    required DateTime now,
  }) async {
    final analysis = _analyzer.analyze(input, '');
    final classification = await _classifier.classify(analysis);
    return AIResponse(
      data: ParsedTask(
        title: input,
        category: classification.category,
        priority:
            analysis.soundsUrgent ? TaskPriority.high : TaskPriority.medium,
        estimatedMinutes: analysis.complexity * 15,
        aiNotes: 'Created offline — open to review and set a due date.',
        tags: analysis.keywords.take(3).toList(),
      ),
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<TaskSummary>> summarizeTask({
    required String title,
    required String description,
    required String status,
    required AiContext context,
  }) async {
    return AIResponse(
      data: TaskSummary(
        oneLine: title,
        detailed: description.isEmpty ? title : description,
        executionRecommendation:
            'Break it into small steps and start with the first.',
        motivation: 'Small progress still moves you forward.',
        nextAction: 'Begin the first step now.',
      ),
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<DailyPlan>> planDay({required AiContext context}) async {
    // Simple time-ordered plan from real tasks — no model needed.
    final tasks = [...context.todayTasks]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    var cursor = context.now;
    final blocks = <PlanBlock>[];
    for (final t in tasks) {
      final end = cursor.add(Duration(minutes: t.estimatedMinutes));
      blocks.add(PlanBlock(
        startTime: _hm(cursor),
        endTime: _hm(end),
        title: t.title,
        taskId: t.id,
      ));
      cursor = end.add(const Duration(minutes: 10));
    }
    return AIResponse(
      data: DailyPlan(
        headline: tasks.isEmpty
            ? 'No tasks scheduled today'
            : '${tasks.length} task(s) planned',
        blocks: blocks,
        coachingNote:
            'Offline plan — connect the AI for smart prioritization and breaks.',
      ),
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<String>> smartReminder({
    required String title,
    required int stage,
    required DateTime due,
    required AiContext context,
  }) async {
    return AIResponse(
      data: '"$title" is coming up. A little progress now keeps your day '
          'on track.',
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<String>> chat({
    required AiContext context,
    required List<ChatMessage> history,
    required String userMessage,
  }) async {
    // Honest offline behavior — no fake "AI".
    final pending = context.pendingTasks.length;
    return AIResponse(
      data: 'The AI assistant needs a Groq API key to chat. '
          'Meanwhile: you have $pending pending task(s) and a '
          '${context.currentStreak}-day streak. Add GROQ_API_KEY to your '
          '.env to unlock full conversations.',
      source: AiSource.fallback,
    );
  }

  @override
  Future<AIResponse<String>> generate(
    List<LlmMessage> messages, {
    bool jsonMode = false,
    double temperature = 0.4,
    int maxTokens = 1400,
  }) async {
    // Offline can't generate rich content. Signal unavailability so executor
    // agents fall back to their built-in templates rather than faking output.
    throw const LlmException(
      LlmErrorKind.missingApiKey,
      'Content generation requires a configured AI provider.',
    );
  }

  String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
