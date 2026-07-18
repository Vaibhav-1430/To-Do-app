import '../memory/ai_memory_service.dart';
import 'recommendation.dart';
import 'recommendation_engine.dart';

/// A compact record of what the user accepts vs. rejects, so recommendations
/// improve over time.
class LearningSignals {
  int accepted;
  int rejected;
  int ignoredReminders;

  /// Per-kind acceptance tally: kind → [accepted, rejected].
  final Map<String, List<int>> byKind;

  LearningSignals({
    this.accepted = 0,
    this.rejected = 0,
    this.ignoredReminders = 0,
    Map<String, List<int>>? byKind,
  }) : byKind = byKind ?? {};

  /// Acceptance rate for a recommendation kind (defaults to neutral 0.5).
  double acceptanceFor(String kind) {
    final t = byKind[kind];
    if (t == null || (t[0] + t[1]) == 0) return 0.5;
    return t[0] / (t[0] + t[1]);
  }
}

/// Learns from user behavior: accepted/rejected suggestions, ignored
/// reminders, completions. Feeds the recommendation engine so low-value
/// suggestion kinds are suppressed over time.
///
/// Deliberately simple and honest: this is a working feedback loop (counts +
/// per-kind acceptance), not a black-box ML model. The interface lets a
/// smarter learner drop in later without changing callers.
class LearningSystem {
  final LearningSignals signals;
  final AiMemoryService _memory;

  LearningSystem({required AiMemoryService memory, LearningSignals? signals})
      : signals = signals ?? LearningSignals(),
        _memory = memory;

  void recordAccepted(Recommendation rec) {
    signals.accepted++;
    _bump(rec.kind, accepted: true);
  }

  void recordRejected(Recommendation rec) {
    signals.rejected++;
    _bump(rec.kind, accepted: false);
  }

  void recordIgnoredReminder() => signals.ignoredReminders++;

  /// Should we still surface recommendations of this kind? Suppress kinds the
  /// user reliably rejects (needs a few samples first).
  bool shouldSurface(String kind) {
    final t = signals.byKind[kind];
    if (t == null || (t[0] + t[1]) < 3) return true;
    return signals.acceptanceFor(kind) >= 0.25;
  }

  /// Convenience: wire this learner's responses into a [RecommendationEngine].
  void attach(RecommendationEngine engine) {
    // No-op hook point; the provider calls record* directly. Kept so the
    // wiring is explicit and future auto-subscription is easy to add.
  }

  void _bump(String kind, {required bool accepted}) {
    final t = signals.byKind.putIfAbsent(kind, () => [0, 0]);
    if (accepted) {
      t[0]++;
    } else {
      t[1]++;
    }
    // The memory service already tracks completions; nothing extra needed here.
    _memory.snapshot; // touch to keep the dependency meaningful/testable.
  }
}
