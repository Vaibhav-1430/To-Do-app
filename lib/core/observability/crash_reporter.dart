/// Crash-reporting interface. The app records handled errors and breadcrumbs
/// through this; a production build injects a Crashlytics/Sentry-backed
/// implementation without touching call sites. Shipped default is a local
/// recorder (no network, no PII leaves the device).
abstract class CrashReporter {
  /// Report a non-fatal (caught) error.
  void recordError(Object error, StackTrace? stack,
      {String? reason, bool fatal = false});

  /// Leave a breadcrumb for the next error report.
  void addBreadcrumb(String message);

  /// Associate an anonymous user id (never PII).
  void setUser(String? anonymousId);
}

class LocalCrashReporter implements CrashReporter {
  final List<String> breadcrumbs = [];
  final List<String> errors = [];
  String? _user;
  final int maxBreadcrumbs;

  LocalCrashReporter({this.maxBreadcrumbs = 50});

  @override
  void recordError(Object error, StackTrace? stack,
      {String? reason, bool fatal = false}) {
    errors.add('${fatal ? 'FATAL' : 'ERROR'}: '
        '${reason ?? ''} ${error.runtimeType}');
  }

  @override
  void addBreadcrumb(String message) {
    breadcrumbs.add(message);
    if (breadcrumbs.length > maxBreadcrumbs) breadcrumbs.removeAt(0);
  }

  @override
  void setUser(String? anonymousId) => _user = anonymousId;

  String? get user => _user;
}

class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();
  @override
  void recordError(Object error, StackTrace? stack,
      {String? reason, bool fatal = false}) {}
  @override
  void addBreadcrumb(String message) {}
  @override
  void setUser(String? anonymousId) {}
}
