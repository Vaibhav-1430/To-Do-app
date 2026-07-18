import '../ai_engine/ai_types.dart';
import '../../models/task.dart';

/// Result of natural-language task creation:
/// "Study OS for 2 hours tomorrow evening" → structured fields.
class ParsedTask {
  final String title;
  final String description;
  final TaskCategory category;
  final TaskPriority priority;
  final DateTime? dueDate;
  final DateTime? reminder;
  final int estimatedMinutes;
  final String aiNotes;
  final List<String> tags;

  /// Recurrence handled this phase as a flag + note (see [recurrenceNote]).
  final bool isRecurring;
  final String? recurrenceNote; // e.g. "every Monday"

  const ParsedTask({
    required this.title,
    this.description = '',
    required this.category,
    required this.priority,
    this.dueDate,
    this.reminder,
    this.estimatedMinutes = 30,
    this.aiNotes = '',
    this.tags = const [],
    this.isRecurring = false,
    this.recurrenceNote,
  });
}
