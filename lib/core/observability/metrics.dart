/// Injectable metrics sink. Business code records counters/timings through
/// this interface; the destination (in-memory, a dashboard, an analytics
/// backend) is swappable. Groups the brief's AI-usage / execution / sync
/// metrics under one typed surface.
abstract class Metrics {
  /// Increment a named counter (e.g. "ai.request", "sync.retry").
  void increment(String name, {int by = 1, Map<String, String>? tags});

  /// Record a timing in milliseconds (e.g. "ai.latency_ms").
  void timing(String name, int millis, {Map<String, String>? tags});

  /// Record an arbitrary gauge value.
  void gauge(String name, num value, {Map<String, String>? tags});
}

/// A snapshot of collected metrics, for the observability/settings screens.
class MetricsSnapshot {
  final Map<String, int> counters;
  final Map<String, List<int>> timings;
  final Map<String, num> gauges;
  const MetricsSnapshot(this.counters, this.timings, this.gauges);

  double avgTiming(String name) {
    final t = timings[name];
    if (t == null || t.isEmpty) return 0;
    return t.reduce((a, b) => a + b) / t.length;
  }
}

/// Default in-memory metrics with a bounded timing window per key.
class InMemoryMetrics implements Metrics {
  final int maxTimingsPerKey;
  final Map<String, int> _counters = {};
  final Map<String, List<int>> _timings = {};
  final Map<String, num> _gauges = {};

  InMemoryMetrics({this.maxTimingsPerKey = 200});

  @override
  void increment(String name, {int by = 1, Map<String, String>? tags}) {
    _counters[name] = (_counters[name] ?? 0) + by;
  }

  @override
  void timing(String name, int millis, {Map<String, String>? tags}) {
    final list = _timings.putIfAbsent(name, () => []);
    list.add(millis);
    if (list.length > maxTimingsPerKey) list.removeAt(0);
  }

  @override
  void gauge(String name, num value, {Map<String, String>? tags}) {
    _gauges[name] = value;
  }

  MetricsSnapshot snapshot() => MetricsSnapshot(
        Map.of(_counters),
        _timings.map((k, v) => MapEntry(k, List.of(v))),
        Map.of(_gauges),
      );
}

/// No-op metrics for tests that don't care about telemetry.
class NoopMetrics implements Metrics {
  const NoopMetrics();
  @override
  void increment(String name, {int by = 1, Map<String, String>? tags}) {}
  @override
  void timing(String name, int millis, {Map<String, String>? tags}) {}
  @override
  void gauge(String name, num value, {Map<String, String>? tags}) {}
}
