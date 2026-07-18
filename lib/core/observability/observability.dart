import 'crash_reporter.dart';
import 'logger.dart';
import 'metrics.dart';
import 'performance_monitor.dart';

export 'crash_reporter.dart';
export 'logger.dart';
export 'metrics.dart';
export 'performance_monitor.dart';

/// A single injectable bundle of the observability tools. Passed down through
/// the composition root so every subsystem shares one logger/metrics/crash
/// sink and one performance monitor. Fully swappable for tests.
class Observability {
  final Logger logger;
  final Metrics metrics;
  final CrashReporter crash;
  final PerformanceMonitor performance;

  Observability({
    required this.logger,
    required this.metrics,
    required this.crash,
  }) : performance = PerformanceMonitor(metrics);

  /// The shipped default: console logging (debug only), in-memory metrics,
  /// local crash recorder. No network, no PII off-device.
  factory Observability.defaults() {
    final metrics = InMemoryMetrics();
    return Observability(
      logger: const ConsoleLogger(),
      metrics: metrics,
      crash: LocalCrashReporter(),
    );
  }

  /// Silent bundle for tests.
  factory Observability.silent() => Observability(
        logger: RecordingLogger(),
        metrics: const NoopMetrics(),
        crash: const NoopCrashReporter(),
      );

  /// Convenience accessor for the metrics snapshot (used by Settings UI).
  MetricsSnapshot? metricsSnapshot() {
    final m = metrics;
    return m is InMemoryMetrics ? m.snapshot() : null;
  }
}
