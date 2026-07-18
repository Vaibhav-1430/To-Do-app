import '../models/task.dart';
import 'memory/ai_memory.dart';
import 'models/ai_response.dart';
import 'models/chat_message.dart';
import 'models/daily_plan.dart';
import 'models/llm_task_analysis.dart';
import 'models/parsed_task.dart';
import 'models/task_summary.dart';
import 'prompts/ai_context.dart';
import 'repository/ai_repository.dart';

/// A live window onto app state, injected once so [AIService] can build a
/// grounded [AiContext] on every call without depending on providers.
class AiStateSource {
  final String Function() userName;
  final List<Task> Function() allTasks;
  final int Function() currentStreak;
  final AiMemorySnapshot Function() memory;

  /// Phase-5: optional productivity score + recent recommendation texts, so
  /// the context window includes them. Null-safe for tests/older wiring.
  final int Function()? productivityScore;
  final List<String> Function()? recommendations;

  const AiStateSource({
    required this.userName,
    required this.allTasks,
    required this.currentStreak,
    required this.memory,
    this.productivityScore,
    this.recommendations,
  });
}

/// The high-level AI façade the app talks to.
///
/// Responsibilities:
///  - assemble the context window (today's tasks, pending, streak, memory,
///    time of day) before every request — the assistant is always grounded;
///  - delegate to the [AIRepository] (Groq-primary + offline fallback);
///  - keep the UI ignorant of prompts, HTTP and parsing.
///
/// No widget ever calls a repository or client directly — they call this.
class AIService {
  final AIRepository _repository;
  AiStateSource? _state;

  AIService(this._repository);

  bool get isLive => _repository.isLive;
  String get providerName => _repository.providerName;

  /// Wire the live state source (done once at app start).
  void bindState(AiStateSource source) => _state = source;

  // ---- context assembly ------------------------------------------------

  AiContext buildContext() {
    final now = DateTime.now();
    final state = _state;
    if (state == null) {
      return AiContext(
        userName: 'there',
        now: now,
        todayTasks: const [],
        pendingTasks: const [],
        recentlyCompleted: const [],
        currentStreak: 0,
        frequentlyDelayedTitles: const [],
        memory: AiMemorySnapshot(),
      );
    }

    final tasks = state.allTasks();
    bool sameDay(DateTime d) =>
        d.year == now.year && d.month == now.month && d.day == now.day;

    final today = tasks
        .where((t) => !t.isCompleted && sameDay(t.dateTime))
        .toList();
    final pending = tasks.where((t) => !t.isCompleted).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final completed = tasks.where((t) => t.isCompleted).toList()
      ..sort((a, b) => (b.completedAt ?? b.dateTime)
          .compareTo(a.completedAt ?? a.dateTime));
    final delayed = tasks
        .where((t) => t.isOverdue)
        .map((t) => t.title)
        .toList();

    return AiContext(
      userName: state.userName(),
      now: now,
      todayTasks: today,
      pendingTasks: pending,
      recentlyCompleted: completed,
      currentStreak: state.currentStreak(),
      frequentlyDelayedTitles: delayed,
      memory: state.memory(),
      productivityScore: state.productivityScore?.call(),
      recentRecommendations: state.recommendations?.call() ?? const [],
    );
  }

  // ---- capabilities ----------------------------------------------------

  Future<AIResponse<LlmTaskAnalysis>> analyzeTask(Task task) =>
      _repository.analyzeTask(
        title: task.title,
        description: task.description,
        now: DateTime.now(),
      );

  Future<AIResponse<ParsedTask>> createFromText(String input) =>
      _repository.parseNaturalTask(input: input, now: DateTime.now());

  Future<AIResponse<TaskSummary>> summarize(Task task) =>
      _repository.summarizeTask(
        title: task.title,
        description: task.description,
        status: task.isCompleted ? 'completed' : 'pending',
        context: buildContext(),
      );

  Future<AIResponse<DailyPlan>> planMyDay() =>
      _repository.planDay(context: buildContext());

  Future<AIResponse<String>> smartReminder(Task task, int stage) =>
      _repository.smartReminder(
        title: task.title,
        stage: stage,
        due: task.dateTime,
        context: buildContext(),
      );

  Future<AIResponse<String>> chat(
    String message,
    List<ChatMessage> history,
  ) =>
      _repository.chat(
        context: buildContext(),
        history: history,
        userMessage: message,
      );
}
