import 'dart:async';

import '../../models/task.dart';
import '../memory/ai_memory.dart';
import 'recommendation.dart';
import 'recommendation_repository.dart';

/// Generates proactive recommendations and owns their history + lifecycle.
///
/// It holds a live list (bounded), persists asynchronously, and records the
/// user's accept/reject responses so the learning system can weight future
/// suggestions. Pure data — no UI, no direct agent calls.
class RecommendationEngine {
  final RecommendationRepository _repository;
  final int maxHistory;
  final void Function()? onChanged;

  final List<Recommendation> _items = [];
  bool _loaded = false;
  int _seq = 0;

  RecommendationEngine({
    required RecommendationRepository repository,
    this.maxHistory = 100,
    this.onChanged,
  }) : _repository = repository;

  List<Recommendation> get all => List.unmodifiable(_items);
  List<Recommendation> get pending =>
      _items.where((r) => r.status == RecommendationStatus.pending).toList();

  Future<void> warmUp() async {
    if (_loaded) return;
    try {
      final loaded = await _repository.load();
      _items
        ..clear()
        ..addAll(loaded);
    } catch (_) {}
    _loaded = true;
  }

  /// Add a recommendation, de-duplicating against recent identical text so the
  /// same nudge isn't repeated on every observer tick.
  Recommendation? add(String text, String kind, {String? taskId}) {
    final recent = _items.take(10);
    if (recent.any((r) =>
        r.text == text && r.status == RecommendationStatus.pending)) {
      return null;
    }
    final rec = Recommendation(
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}_${_seq++}',
      text: text,
      kind: kind,
      taskId: taskId,
    );
    _items.insert(0, rec);
    while (_items.length > maxHistory) {
      _items.removeLast();
    }
    _persist();
    return rec;
  }

  /// Derive recommendations from memory (e.g. "you study better after dinner").
  void refreshFromMemory(AiMemorySnapshot memory, List<Task> tasks) {
    final peak = memory.peakHour;
    if (peak != null && peak >= 18) {
      add('You usually work better in the evening (around $peak:00). '
          'Consider scheduling focus tasks then.', 'peak_hour');
    }
    if (memory.delaySamples >= 3 && memory.avgDelayMinutes > 45) {
      add('Tasks finish about ${memory.avgDelayMinutes.round()} min late on '
          'average — earlier reminders might help.', 'delay_pattern');
    }
  }

  void markAccepted(String id) => _setStatus(id, RecommendationStatus.accepted);
  void markRejected(String id) => _setStatus(id, RecommendationStatus.rejected);

  void _setStatus(String id, RecommendationStatus status) {
    final idx = _items.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    _items[idx].status = status;
    _persist();
  }

  void _persist() {
    unawaited(_repository.saveAll(_items));
    onChanged?.call();
  }
}
