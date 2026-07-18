import '../../models/task.dart';
import '../ai_engine/ai_types.dart';
import '../memory/ai_memory.dart';

/// The context window the brief requires: everything the AI should know
/// before it responds. Built once per interaction and injected into prompts
/// so the assistant is always grounded in the user's real situation — never
/// a generic chatbot.
class AiContext {
  final String userName;
  final DateTime now;
  final List<Task> todayTasks;
  final List<Task> pendingTasks;
  final List<Task> recentlyCompleted;
  final int currentStreak;
  final List<String> frequentlyDelayedTitles;
  final AiMemorySnapshot memory;

  /// Phase-5 additions: the current productivity score and the most recent
  /// AI recommendations, so every grounded request sees them too.
  final int? productivityScore;
  final List<String> recentRecommendations;

  const AiContext({
    required this.userName,
    required this.now,
    required this.todayTasks,
    required this.pendingTasks,
    required this.recentlyCompleted,
    required this.currentStreak,
    required this.frequentlyDelayedTitles,
    required this.memory,
    this.productivityScore,
    this.recentRecommendations = const [],
  });

  String get timeOfDay {
    final h = now.hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    if (h < 21) return 'evening';
    return 'night';
  }

  /// Compact, token-efficient rendering injected into every grounded prompt.
  String render() {
    final b = StringBuffer();
    b.writeln('## User context');
    b.writeln('Name: $userName');
    b.writeln('Now: ${_fmt(now)} ($timeOfDay)');
    b.writeln('Current streak: $currentStreak day(s)');
    if (productivityScore != null) {
      b.writeln('Productivity score: $productivityScore/100');
    }
    b.writeln('Completion rate: '
        '${(memory.completionRate * 100).round()}%');
    if (memory.favoriteCategory != null) {
      b.writeln('Favorite category: ${memory.favoriteCategory}');
    }
    if (memory.peakHour != null) {
      b.writeln('Most productive hour: ${memory.peakHour}:00');
    }
    b.writeln();
    b.writeln('## Today\'s tasks (${todayTasks.length})');
    if (todayTasks.isEmpty) {
      b.writeln('(none scheduled today)');
    } else {
      for (final t in todayTasks) {
        b.writeln('- ${_taskLine(t)}');
      }
    }
    b.writeln();
    b.writeln('## Pending tasks (${pendingTasks.length})');
    for (final t in pendingTasks.take(15)) {
      b.writeln('- ${_taskLine(t)}');
    }
    if (recentlyCompleted.isNotEmpty) {
      b.writeln();
      b.writeln('## Recently completed');
      for (final t in recentlyCompleted.take(5)) {
        b.writeln('- ${t.title}');
      }
    }
    if (frequentlyDelayedTitles.isNotEmpty) {
      b.writeln();
      b.writeln('## Frequently delayed');
      for (final t in frequentlyDelayedTitles.take(5)) {
        b.writeln('- $t');
      }
    }
    if (recentRecommendations.isNotEmpty) {
      b.writeln();
      b.writeln('## Recent AI recommendations');
      for (final r in recentRecommendations.take(4)) {
        b.writeln('- $r');
      }
    }
    return b.toString();
  }

  String _taskLine(Task t) {
    final due = _fmt(t.dateTime);
    final cat = t.ai?.category.key ?? 'general';
    return '[${t.id ?? '?'}] "${t.title}" '
        '(priority: ${t.priority.key}, due: $due, ~${t.estimatedMinutes}m, '
        'category: $cat)';
  }

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }
}
