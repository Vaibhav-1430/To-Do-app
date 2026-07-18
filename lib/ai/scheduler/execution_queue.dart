import 'dart:async';
import 'dart:collection';

import '../../models/task.dart';

enum QueueState { pending, running, completed, failed, cancelled }

extension QueueStateX on QueueState {
  String get key => name;
}

enum JobPriority { low, normal, high, urgent }

/// A queued execution job. Carries the task, a priority, retry budget and its
/// current [state].
class QueueJob {
  final String id;
  final Task task;
  final JobPriority priority;
  QueueState state;
  int attempts;
  final int maxAttempts;
  String? lastError;
  final DateTime enqueuedAt;

  QueueJob({
    required this.id,
    required this.task,
    this.priority = JobPriority.normal,
    this.state = QueueState.pending,
    this.attempts = 0,
    this.maxAttempts = 3,
    this.lastError,
    DateTime? enqueuedAt,
  }) : enqueuedAt = enqueuedAt ?? DateTime.now();

  bool get canRetry => attempts < maxAttempts;
}

/// A priority execution queue with pause/resume/cancel and retry.
///
/// The queue owns *ordering and lifecycle*; it does not know how to execute a
/// job — the [runner] callback (injected) does that and reports success. This
/// keeps the queue a pure scheduler (SRP) and lets the orchestrator supply the
/// real execution path. Processing is serial by design (one agent at a time)
/// to respect device/app constraints.
class ExecutionQueue {
  final Future<bool> Function(QueueJob job) runner;
  final Duration retryBackoff;
  final void Function()? onChanged;

  final Queue<QueueJob> _pending = Queue();
  final List<QueueJob> _history = []; // completed/failed/cancelled
  QueueJob? _running;
  bool _paused = false;
  bool _processing = false;
  int _seq = 0;

  ExecutionQueue({
    required this.runner,
    this.retryBackoff = const Duration(seconds: 2),
    this.onChanged,
  });

  // ---- views ---------------------------------------------------------
  List<QueueJob> get pending => _pending.toList();
  QueueJob? get running => _running;
  List<QueueJob> get history => List.unmodifiable(_history);
  bool get isPaused => _paused;
  List<QueueJob> get completed =>
      _history.where((j) => j.state == QueueState.completed).toList();
  List<QueueJob> get failed =>
      _history.where((j) => j.state == QueueState.failed).toList();

  // ---- control -------------------------------------------------------

  /// Enqueue a task. Higher priority jobs jump ahead of lower ones.
  QueueJob enqueue(Task task,
      {JobPriority priority = JobPriority.normal, int maxAttempts = 3}) {
    final job = QueueJob(
      id: 'job_${DateTime.now().millisecondsSinceEpoch}_${_seq++}',
      task: task,
      priority: priority,
      maxAttempts: maxAttempts,
    );
    _insertByPriority(job);
    _notify();
    _kick();
    return job;
  }

  void pause() {
    _paused = true;
    _notify();
  }

  void resume() {
    _paused = false;
    _notify();
    _kick();
  }

  /// Cancel a pending job by id (a running job finishes its current attempt).
  bool cancel(String jobId) {
    final job = _pending.cast<QueueJob?>().firstWhere(
          (j) => j?.id == jobId,
          orElse: () => null,
        );
    if (job == null) return false;
    _pending.remove(job);
    job.state = QueueState.cancelled;
    _history.insert(0, job);
    _notify();
    return true;
  }

  void _insertByPriority(QueueJob job) {
    // Rebuild the queue with the new job placed by descending priority,
    // preserving FIFO within a priority level.
    final all = [..._pending, job]
      ..sort((a, b) {
        final byPrio = b.priority.index.compareTo(a.priority.index);
        return byPrio != 0 ? byPrio : a.enqueuedAt.compareTo(b.enqueuedAt);
      });
    _pending
      ..clear()
      ..addAll(all);
  }

  /// Drive the queue. Serial: processes one job to completion before the next.
  void _kick() {
    if (_processing) return;
    _processing = true;
    scheduleMicrotask(_drain);
  }

  Future<void> _drain() async {
    try {
      while (!_paused && _pending.isNotEmpty) {
        final job = _pending.removeFirst();
        _running = job;
        job.state = QueueState.running;
        _notify();

        var ok = false;
        while (job.canRetry && !ok) {
          job.attempts++;
          try {
            ok = await runner(job);
          } catch (e) {
            job.lastError = e.toString();
            ok = false;
          }
          if (!ok && job.canRetry) {
            await Future<void>.delayed(retryBackoff * job.attempts);
          }
        }

        job.state = ok ? QueueState.completed : QueueState.failed;
        _history.insert(0, job);
        _running = null;
        _notify();
      }
    } finally {
      _processing = false;
    }
  }

  void _notify() => onChanged?.call();
}
