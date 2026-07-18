import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_core.dart';
import '../ai/decision_engine/recommendation.dart';
import '../ai/orchestrator/ai_review.dart';
import '../ai/orchestrator/productivity_score.dart';
import '../models/task.dart';

/// UI state for the Phase-5 autonomy layer: proactive recommendations, the
/// productivity score, and weekly/monthly reviews. Reads from [AiCore]'s
/// engines; records the user's accept/reject into the learning system.
class AutonomyProvider with ChangeNotifier {
  List<Task> Function()? _tasks;
  int Function()? _streak;
  List<int> Function()? _weeklyCompletions;
  bool _warmed = false;

  /// Bind live app state (called from the provider graph).
  void bind({
    required List<Task> Function() tasks,
    required int Function() streak,
    required List<int> Function() weeklyCompletions,
  }) {
    _tasks = tasks;
    _streak = streak;
    _weeklyCompletions = weeklyCompletions;
    if (!_warmed) {
      _warmed = true;
      unawaited(AiCore.instance.recommendations.warmUp().then((_) {
        notifyListeners();
      }));
    }
  }

  // ---- recommendations -----------------------------------------------

  List<Recommendation> get pendingRecommendations =>
      AiCore.instance.recommendations.pending;

  List<Recommendation> get recommendationHistory =>
      AiCore.instance.recommendations.all;

  void accept(Recommendation rec) {
    AiCore.instance.recommendations.markAccepted(rec.id);
    AiCore.instance.learning.recordAccepted(rec);
    notifyListeners();
  }

  void reject(Recommendation rec) {
    AiCore.instance.recommendations.markRejected(rec.id);
    AiCore.instance.learning.recordRejected(rec);
    notifyListeners();
  }

  // ---- productivity score --------------------------------------------

  ProductivityScore get score => AiCore.instance.productivity.compute(
        tasks: _tasks?.call() ?? const [],
        memory: AiCore.instance.memory.snapshot,
        currentStreak: _streak?.call() ?? 0,
      );

  // ---- reviews --------------------------------------------------------

  WeeklyReview get weekly => AiCore.instance.reviews.weekly(
        tasks: _tasks?.call() ?? const [],
        memory: AiCore.instance.memory.snapshot,
      );

  MonthlyReview get monthly => AiCore.instance.reviews.monthly(
        tasks: _tasks?.call() ?? const [],
        memory: AiCore.instance.memory.snapshot,
        weeklyCompletions: _weeklyCompletions?.call() ?? const [],
      );

  /// Texts for the AI context builder (recent recommendations).
  List<String> recommendationTexts() =>
      AiCore.instance.recommendations.all.take(4).map((r) => r.text).toList();

  /// Manually run an observer pass (pull-to-refresh / on resume).
  Future<void> refresh() async {
    await AiCore.instance.observer.tick();
    notifyListeners();
  }
}
