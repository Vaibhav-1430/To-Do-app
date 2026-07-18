/// Abstraction over local notifications so the execution stack stays
/// testable and platform-independent. Real impl uses
/// flutter_local_notifications; tests use a recording fake.
abstract class NotificationService {
  /// Initialize channels/permissions. Safe to call more than once.
  Future<void> init();

  /// Show a local notification. [payload] optionally routes a tap.
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  });
}

/// No-op / recording implementation for tests and headless runs.
class FakeNotificationService implements NotificationService {
  final List<String> shown = [];
  bool initialized = false;

  @override
  Future<void> init() async => initialized = true;

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    shown.add('$title|$body');
  }
}
