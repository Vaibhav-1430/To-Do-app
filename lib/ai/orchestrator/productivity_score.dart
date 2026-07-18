import '../../models/task.dart';
import '../memory/ai_memory.dart';

/// A single scored factor with its own explanation.
class ScoreFactor {
  final String name;
  final double value; // 0..1 contribution before weighting
  final double weight; // 0..1
  final String explanation;
  const ScoreFactor(this.name, this.value, this.weight, this.explanation);

  double get weighted => value * weight;
}

class ProductivityScore {
  final int score; // 0..100
  final List<ScoreFactor> factors;
  final String headline;
  const ProductivityScore(this.score, this.factors, this.headline);
}

/// Computes the AI Productivity Score from six factors, each explained.
/// Pure over its inputs (tasks + memory), so it's deterministic and testable.
class ProductivityScoreService {
  const ProductivityScoreService();

  ProductivityScore compute({
    required List<Task> tasks,
    required AiMemorySnapshot memory,
    required int currentStreak,
  }) {
    final factors = <ScoreFactor>[
      _completionRate(memory),
      _focusTime(tasks),
      _delayRate(memory),
      _consistency(currentStreak),
      _executionSuccess(memory),
      _recurringCompletion(tasks),
    ];

    final total = factors.fold<double>(0, (acc, f) => acc + f.weighted);
    final maxTotal = factors.fold<double>(0, (acc, f) => acc + f.weight);
    final score = maxTotal == 0 ? 0 : ((total / maxTotal) * 100).round();

    return ProductivityScore(score, factors, _headline(score));
  }

  ScoreFactor _completionRate(AiMemorySnapshot m) {
    final rate = m.completionRate;
    return ScoreFactor('Completion rate', rate, 0.30,
        'You complete ${(rate * 100).round()}% of tasks you take on.');
  }

  ScoreFactor _focusTime(List<Task> tasks) {
    // Proxy: share of estimated effort already completed today.
    final today = tasks.where((t) => _isToday(t.dateTime));
    final planned =
        today.fold<int>(0, (acc, t) => acc + t.estimatedMinutes);
    final done = today
        .where((t) => t.isCompleted)
        .fold<int>(0, (acc, t) => acc + t.estimatedMinutes);
    final v = planned == 0 ? 0.5 : (done / planned).clamp(0.0, 1.0);
    return ScoreFactor('Focus time', v.toDouble(), 0.15,
        planned == 0
            ? 'No focused work scheduled today.'
            : 'You\'ve done $done of $planned planned minutes today.');
  }

  ScoreFactor _delayRate(AiMemorySnapshot m) {
    // Lower average delay → higher score. 0 min late = 1.0, 120+ = 0.
    final delay = m.avgDelayMinutes.clamp(0, 120);
    final v = m.delaySamples == 0 ? 0.7 : 1 - (delay / 120);
    return ScoreFactor('Timeliness', v.toDouble(), 0.15,
        m.delaySamples == 0
            ? 'Not enough data on timing yet.'
            : 'Tasks finish about ${m.avgDelayMinutes.round()} min from their '
                'due time on average.');
  }

  ScoreFactor _consistency(int streak) {
    final v = (streak / 14).clamp(0.0, 1.0); // 2 weeks = full marks
    return ScoreFactor('Consistency', v.toDouble(), 0.20,
        streak == 0
            ? 'Start a streak by completing a task today.'
            : 'You\'re on a $streak-day streak.');
  }

  ScoreFactor _executionSuccess(AiMemorySnapshot m) {
    final total = m.executionsSucceeded + m.executionsFailed;
    final v = total == 0 ? 0.7 : m.executionsSucceeded / total;
    return ScoreFactor('Execution success', v.toDouble(), 0.10,
        total == 0
            ? 'No AI executions yet.'
            : '${m.executionsSucceeded}/$total AI executions succeeded.');
  }

  ScoreFactor _recurringCompletion(List<Task> tasks) {
    final recurring = tasks.where((t) => t.recurrence.isRecurring).toList();
    if (recurring.isEmpty) {
      return const ScoreFactor('Habits', 0.6, 0.10, 'No recurring habits set.');
    }
    final done = recurring.where((t) => t.isCompleted).length;
    final v = (done / recurring.length).clamp(0.0, 1.0);
    return ScoreFactor('Habits', v.toDouble(), 0.10,
        'You\'ve kept up $done of ${recurring.length} recurring habits.');
  }

  String _headline(int score) {
    if (score >= 85) return 'Peak performance 🔥';
    if (score >= 65) return 'Strong and steady';
    if (score >= 45) return 'Finding your rhythm';
    if (score > 0) return 'Just getting started';
    return 'Add a few tasks to begin';
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }
}
