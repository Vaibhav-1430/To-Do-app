import 'package:flutter/foundation.dart';

/// Severity levels for structured logging.
enum LogLevel { debug, info, warn, error }

extension LogLevelX on LogLevel {
  String get label => name.toUpperCase();
}

/// Structured, injectable logging.
///
/// Business code depends on [Logger], never on `print`/`debugPrint`, so log
/// destinations (console, a file, a remote sink) are swappable and tests can
/// assert on log output. Implementations MUST NOT log secrets — callers pass
/// already-redacted context.
abstract class Logger {
  void log(LogLevel level, String message, {Map<String, Object?>? context});
}

/// Convenience level shortcuts. Defined as an extension so implementations
/// only need to provide [Logger.log] — the interface stays minimal.
extension LoggerShortcuts on Logger {
  void debug(String m, {Map<String, Object?>? context}) =>
      log(LogLevel.debug, m, context: context);
  void info(String m, {Map<String, Object?>? context}) =>
      log(LogLevel.info, m, context: context);
  void warn(String m, {Map<String, Object?>? context}) =>
      log(LogLevel.warn, m, context: context);
  void error(String m, {Map<String, Object?>? context}) =>
      log(LogLevel.error, m, context: context);
}

/// Console logger: prints in debug builds, silent in release. The default.
class ConsoleLogger implements Logger {
  final LogLevel minLevel;
  const ConsoleLogger({this.minLevel = LogLevel.debug});

  @override
  void log(LogLevel level, String message, {Map<String, Object?>? context}) {
    if (level.index < minLevel.index) return;
    if (!kDebugMode) return; // never spam release logs
    final ctx = (context == null || context.isEmpty) ? '' : ' $context';
    debugPrint('[${level.label}] HoneyDo: $message$ctx');
  }
}

/// Records log calls without printing — used by tests.
class RecordingLogger implements Logger {
  final List<String> entries = [];

  @override
  void log(LogLevel level, String message, {Map<String, Object?>? context}) {
    entries.add('${level.label}:$message');
  }
}

/// Fans out to several loggers (e.g. console + crash breadcrumbs).
class MultiLogger implements Logger {
  final List<Logger> loggers;
  const MultiLogger(this.loggers);

  @override
  void log(LogLevel level, String message, {Map<String, Object?>? context}) {
    for (final l in loggers) {
      l.log(level, message, context: context);
    }
  }
}
