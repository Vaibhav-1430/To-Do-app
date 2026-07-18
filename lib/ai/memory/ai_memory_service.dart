import 'dart:async';

import '../../models/task.dart';
import '../ai_engine/ai_events.dart';
import '../executor/execution_report.dart';
import 'ai_memory.dart';
import 'ai_memory_repository.dart';
import 'memory_analyzer.dart';

/// Owns the live memory snapshot: records events, recomputes insights and
/// persists asynchronously. Callers fire-and-forget; failures never block
/// the task flow.
class AiMemoryService {
  final AiMemoryRepository _repository;
  final MemoryAnalyzer _analyzer;
  final void Function(AiEvent event)? _emit;

  AiMemorySnapshot _snapshot = AiMemorySnapshot();
  bool _loaded = false;

  AiMemoryService({
    required AiMemoryRepository repository,
    MemoryAnalyzer analyzer = const MemoryAnalyzer(),
    void Function(AiEvent event)? emit,
  })  : _repository = repository,
        _analyzer = analyzer,
        _emit = emit;

  AiMemorySnapshot get snapshot => _snapshot;

  Future<void> warmUp() => _ensureLoaded();

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    try {
      _snapshot = await _repository.load();
    } catch (_) {
      _snapshot = AiMemorySnapshot();
    }
    _loaded = true;
  }

  /// The user (or the AI) completed a task.
  Future<void> recordTaskCompleted(Task task) async {
    await _ensureLoaded();
    _snapshot.tasksCompleted++;

    final categoryKey = task.ai?.category.name ?? 'general';
    _snapshot.categoryCounts[categoryKey] =
        (_snapshot.categoryCounts[categoryKey] ?? 0) + 1;

    final completedAt = task.completedAt ?? DateTime.now();
    _snapshot.completionHourHistogram[completedAt.hour] =
        (_snapshot.completionHourHistogram[completedAt.hour] ?? 0) + 1;

    // Signed delay vs due date (positive = late).
    final delay = completedAt.difference(task.dateTime).inMinutes.toDouble();
    final n = _snapshot.delaySamples;
    _snapshot.avgDelayMinutes =
        (_snapshot.avgDelayMinutes * n + delay) / (n + 1);
    _snapshot.delaySamples = n + 1;

    _finish();
  }

  /// A task definitively failed (execution exhausted retries, or the user
  /// abandoned it).
  Future<void> recordTaskFailed(Task task) async {
    await _ensureLoaded();
    _snapshot.tasksFailed++;
    _finish();
  }

  /// An execution attempt finished (any result).
  Future<void> recordExecution(ExecutionReport report) async {
    await _ensureLoaded();
    switch (report.result) {
      case ExecutionResultStatus.success:
        _snapshot.executionsSucceeded++;
        break;
      case ExecutionResultStatus.failed:
        _snapshot.executionsFailed++;
        break;
      case ExecutionResultStatus.denied:
      case ExecutionResultStatus.awaitingApproval:
      case ExecutionResultStatus.blocked:
        break; // Not an execution outcome — nothing to learn yet.
    }
    _finish();
  }

  void _finish() {
    _snapshot.recommendations = _analyzer.derive(_snapshot);
    _snapshot.updatedAt = DateTime.now();
    unawaited(_repository.save(_snapshot));
    _emit?.call(MemoryUpdated(_snapshot));
  }
}
