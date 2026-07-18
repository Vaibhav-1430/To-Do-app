import 'ai_memory.dart';

/// Derives human-readable recommendations from raw memory counters.
/// Pure function of the snapshot — trivially replaceable by an LLM that
/// reads the same snapshot and writes richer insights.
class MemoryAnalyzer {
  const MemoryAnalyzer();

  List<String> derive(AiMemorySnapshot m) {
    final recs = <String>[];

    final peak = m.peakHour;
    if (peak != null) {
      recs.add(
          'You complete most tasks around $peak:00 — protect that hour for '
          'deep work.');
    }

    final fav = m.favoriteCategory;
    if (fav != null) {
      recs.add('Your most active category is $fav.');
    }

    if (m.delaySamples >= 3) {
      if (m.avgDelayMinutes > 60) {
        recs.add('Tasks finish ~${m.avgDelayMinutes.round()} min late on '
            'average — consider earlier reminders or smaller estimates.');
      } else if (m.avgDelayMinutes < -30) {
        recs.add('You often finish ahead of schedule — your estimates could '
            'be tighter.');
      }
    }

    final totals = m.tasksCompleted + m.tasksFailed;
    if (totals >= 5 && m.completionRate < 0.5) {
      recs.add('Completion rate is below 50% — try splitting tasks into '
          'smaller subtasks.');
    }

    if (m.executionsSucceeded > 0) {
      recs.add('AI agents have successfully executed '
          '${m.executionsSucceeded} task(s) for you.');
    }

    return recs;
  }
}
