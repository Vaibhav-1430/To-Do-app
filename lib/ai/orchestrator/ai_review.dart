import '../../models/task.dart';
import '../memory/ai_memory.dart';

/// A generated weekly review.
class WeeklyReview {
  final int completed;
  final int missed;
  final List<String> achievements;
  final List<String> missedTasks;
  final List<String> focusAreas;
  final List<String> suggestions;
  final String? bestDay;
  final String? worstDay;
  final double avgCompletionMinutes;

  const WeeklyReview({
    required this.completed,
    required this.missed,
    required this.achievements,
    required this.missedTasks,
    required this.focusAreas,
    required this.suggestions,
    this.bestDay,
    this.worstDay,
    required this.avgCompletionMinutes,
  });
}

/// A generated monthly review.
class MonthlyReview {
  final int completed;
  final String trend; // improving / steady / declining
  final Map<String, int> categoryBreakdown;
  final List<String> recommendations;
  final List<int> weeklyCompletions; // last ~4 weeks for a chart

  const MonthlyReview({
    required this.completed,
    required this.trend,
    required this.categoryBreakdown,
    required this.recommendations,
    required this.weeklyCompletions,
  });
}

/// Computes weekly and monthly reviews from real task + memory data. Pure and
/// deterministic; the UI can optionally layer an AI narrative on top.
class AiReviewService {
  const AiReviewService();

  static const _weekdayNames = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  WeeklyReview weekly({
    required List<Task> tasks,
    required AiMemorySnapshot memory,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final weekStart = DateTime(n.year, n.month, n.day)
        .subtract(Duration(days: n.weekday - 1));

    final inWeek = tasks.where((t) =>
        (t.completedAt ?? t.dateTime).isAfter(weekStart) ||
        t.dateTime.isAfter(weekStart));

    final completed =
        inWeek.where((t) => t.isCompleted).toList();
    final missed = inWeek
        .where((t) => !t.isCompleted && t.dateTime.isBefore(n))
        .toList();

    // Best/worst day by completions.
    final perDay = <int, int>{};
    for (final t in completed) {
      final d = (t.completedAt ?? t.dateTime).weekday;
      perDay[d] = (perDay[d] ?? 0) + 1;
    }
    String? best, worst;
    if (perDay.isNotEmpty) {
      final b = perDay.entries.reduce((a, c) => a.value >= c.value ? a : c);
      final w = perDay.entries.reduce((a, c) => a.value <= c.value ? a : c);
      best = _weekdayNames[b.key - 1];
      worst = _weekdayNames[w.key - 1];
    }

    return WeeklyReview(
      completed: completed.length,
      missed: missed.length,
      achievements: [
        if (completed.isNotEmpty)
          'Completed ${completed.length} task(s) this week.',
        if (memory.peakHour != null)
          'Most productive around ${memory.peakHour}:00.',
        if (best != null) '$best was your strongest day.',
      ],
      missedTasks: missed.map((t) => t.title).take(5).toList(),
      focusAreas: _focusAreas(memory, missed),
      suggestions: _suggestions(memory, missed.length, completed.length),
      bestDay: best,
      worstDay: worst,
      avgCompletionMinutes: memory.avgDelayMinutes,
    );
  }

  MonthlyReview monthly({
    required List<Task> tasks,
    required AiMemorySnapshot memory,
    required List<int> weeklyCompletions,
  }) {
    final trend = _trend(weeklyCompletions);
    return MonthlyReview(
      completed: memory.tasksCompleted,
      trend: trend,
      categoryBreakdown: Map.of(memory.categoryCounts),
      recommendations: memory.recommendations.isNotEmpty
          ? memory.recommendations
          : ['Keep building consistency — small daily wins compound.'],
      weeklyCompletions: weeklyCompletions,
    );
  }

  List<String> _focusAreas(AiMemorySnapshot memory, List<Task> missed) {
    final areas = <String>[];
    if (missed.length >= 3) {
      areas.add('You have ${missed.length} unfinished tasks — consider '
          'smaller subtasks.');
    }
    if (memory.completionRate < 0.5 &&
        (memory.tasksCompleted + memory.tasksFailed) >= 5) {
      areas.add('Completion rate is under 50%; try committing to fewer tasks '
          'per day.');
    }
    if (areas.isEmpty) areas.add('You\'re on track — keep the momentum.');
    return areas;
  }

  List<String> _suggestions(
      AiMemorySnapshot memory, int missed, int completed) {
    final s = <String>[];
    if (memory.peakHour != null) {
      s.add('Schedule your hardest task near ${memory.peakHour}:00.');
    }
    if (missed > completed && (missed + completed) > 0) {
      s.add('You missed more than you finished — plan lighter next week.');
    }
    if (s.isEmpty) s.add('Maintain your streak with one guaranteed daily win.');
    return s;
  }

  String _trend(List<int> weekly) {
    if (weekly.length < 2) return 'steady';
    final first = weekly.first;
    final last = weekly.last;
    if (last > first + 1) return 'improving';
    if (last < first - 1) return 'declining';
    return 'steady';
  }
}
