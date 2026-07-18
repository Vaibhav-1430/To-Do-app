import 'metrics.dart';

/// A running measurement returned by [PerformanceMonitor.start].
class PerfTrace {
  final String name;
  final Stopwatch _sw;
  final void Function(String name, int millis) _onStop;
  bool _stopped = false;

  PerfTrace(this.name, this._onStop) : _sw = Stopwatch()..start();

  /// Stop the trace and record its duration. Idempotent.
  int stop() {
    if (_stopped) return _sw.elapsedMilliseconds;
    _stopped = true;
    _sw.stop();
    _onStop(name, _sw.elapsedMilliseconds);
    return _sw.elapsedMilliseconds;
  }
}

/// Measures operation durations and records them into [Metrics]. Used to
/// instrument AI requests, sync passes, Firestore queries, etc.
class PerformanceMonitor {
  final Metrics _metrics;
  const PerformanceMonitor(this._metrics);

  /// Begin a trace; call `.stop()` when done.
  PerfTrace start(String name) =>
      PerfTrace(name, (n, ms) => _metrics.timing(n, ms));

  /// Convenience: time an async operation end to end.
  Future<T> measure<T>(String name, Future<T> Function() op) async {
    final trace = start(name);
    try {
      return await op();
    } finally {
      trace.stop();
    }
  }
}
