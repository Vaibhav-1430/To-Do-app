import '../../ai/execution/device/device_actions.dart';
import '../../models/task.dart';
import '../integration.dart';
import '../oauth_integration.dart';

/// Google Calendar integration.
///
/// Working today (no credentials): "add event" opens Google Calendar's event
/// template via a deep link, and free-slot suggestion + conflict detection run
/// locally against the app's own tasks (no API needed). Reading/creating/
/// updating/deleting real calendar events needs the Calendar API (OAuth).
class CalendarIntegration extends OAuthIntegration {
  final DeviceActions device;

  /// Supplies the app's tasks so local scheduling can reason about the day.
  final List<Task> Function() tasks;

  CalendarIntegration({
    required this.device,
    required this.tasks,
    required super.config,
    required super.secureStore,
    required super.logger,
  });

  @override
  String get id => 'calendar';
  @override
  String get name => 'Google Calendar';

  @override
  List<IntegrationCapability> get capabilities => const [
        IntegrationCapability('add_event', 'Add event (opens Calendar)'),
        IntegrationCapability('suggest_slots', 'Suggest free slots'),
        IntegrationCapability('detect_conflicts', 'Conflict detection'),
        IntegrationCapability('read_events', 'Read calendar'),
        IntegrationCapability('update_event', 'Update event',
            requiresConfirmation: true),
        IntegrationCapability('delete_event', 'Delete event',
            requiresConfirmation: true),
      ];

  @override
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params) async {
    switch (capabilityId) {
      case 'add_event':
        final title = Uri.encodeComponent(params['title'] as String? ?? 'Task');
        final url =
            'https://calendar.google.com/calendar/render?action=TEMPLATE'
            '&text=$title';
        final r = await device.openUrl(url);
        return r.launched
            ? const IntegrationResult.ok('Opened Google Calendar to add the '
                'event.')
            : IntegrationResult.failed(r.detail);

      case 'suggest_slots':
        return IntegrationResult.ok('Suggested free slots.',
            data: {'slots': _freeSlots()});

      case 'detect_conflicts':
        final conflicts = _conflicts();
        return IntegrationResult.ok(
            conflicts.isEmpty ? 'No conflicts today.' : 'Conflicts found.',
            data: {'conflicts': conflicts});

      case 'read_events':
      case 'update_event':
      case 'delete_event':
        return IntegrationResult.needsCredentials(name);

      default:
        return IntegrationResult.failed('Unknown capability: $capabilityId');
    }
  }

  /// Local free-slot finder over today's tasks (working, no API).
  List<String> _freeSlots() {
    final now = DateTime.now();
    final busy = tasks()
        .where((t) => !t.isCompleted && _isToday(t.dateTime))
        .map((t) => t.dateTime.hour)
        .toSet();
    final slots = <String>[];
    for (var h = now.hour + 1; h <= 21; h++) {
      if (!busy.contains(h)) slots.add('${h.toString().padLeft(2, '0')}:00');
    }
    return slots.take(5).toList();
  }

  /// Local conflict detection: tasks scheduled in the same hour.
  List<String> _conflicts() {
    final byHour = <int, List<String>>{};
    for (final t in tasks().where((t) => !t.isCompleted)) {
      byHour.putIfAbsent(t.dateTime.hour, () => []).add(t.title);
    }
    return byHour.values
        .where((v) => v.length > 1)
        .map((v) => v.join(' ⨯ '))
        .toList();
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }
}
