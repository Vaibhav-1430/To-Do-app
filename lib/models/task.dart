import 'package:cloud_firestore/cloud_firestore.dart';

import '../ai/ai_engine/ai_task_metadata.dart';
import '../ai/permissions/execution_permission.dart';

/// Priority levels for a task, ordered low → urgent.
enum TaskPriority { low, medium, high, urgent }

extension TaskPriorityX on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.urgent:
        return 'Urgent';
    }
  }

  /// Stable key persisted to Firestore.
  String get key => name;

  static TaskPriority fromKey(String? key) {
    return TaskPriority.values.firstWhere(
      (p) => p.name == key,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// A single checklist item nested inside a [Task].
class Subtask {
  String title;
  bool isDone;

  Subtask({required this.title, this.isDone = false});

  Map<String, dynamic> toMap() => {'title': title, 'isDone': isDone};

  factory Subtask.fromMap(Map<String, dynamic> map) => Subtask(
        title: map['title'] ?? '',
        isDone: map['isDone'] ?? false,
      );
}

/// How often a task recurs. `none` means a one-off task.
enum RecurrenceKind { none, daily, weekly, monthly }

extension RecurrenceKindX on RecurrenceKind {
  String get key => name;
  static RecurrenceKind fromKey(String? k) => RecurrenceKind.values.firstWhere(
        (r) => r.name == k,
        orElse: () => RecurrenceKind.none,
      );
}

/// Recurrence rule for a task. [weekday] (1=Mon..7=Sun) applies to weekly;
/// [note] preserves the natural-language phrase the user typed.
class Recurrence {
  final RecurrenceKind kind;
  final int? weekday;
  final String? note;

  const Recurrence({this.kind = RecurrenceKind.none, this.weekday, this.note});

  static const none = Recurrence();
  bool get isRecurring => kind != RecurrenceKind.none;

  /// Next occurrence's due date after [from].
  DateTime nextAfter(DateTime from) {
    switch (kind) {
      case RecurrenceKind.daily:
        return from.add(const Duration(days: 1));
      case RecurrenceKind.weekly:
        return from.add(const Duration(days: 7));
      case RecurrenceKind.monthly:
        return DateTime(from.year, from.month + 1, from.day, from.hour,
            from.minute);
      case RecurrenceKind.none:
        return from;
    }
  }

  Map<String, dynamic> toMap() =>
      {'kind': kind.key, 'weekday': weekday, 'note': note};

  factory Recurrence.fromMap(Map<String, dynamic> m) => Recurrence(
        kind: RecurrenceKindX.fromKey(m['kind'] as String?),
        weekday: (m['weekday'] as num?)?.toInt(),
        note: m['note'] as String?,
      );
}

class Task {
  String? id; // 🔥 required for Firebase
  String title;
  String description;
  bool isCompleted;
  DateTime dateTime; // due date
  TaskPriority priority;
  List<String> tags;
  List<Subtask> subtasks;
  DateTime? reminder;
  int estimatedMinutes;
  String notes;
  DateTime createdAt;
  DateTime? completedAt;

  /// How far the AI may go on this task (see [ExecutionPermission]).
  ExecutionPermission executionPermission;

  /// Everything the AI pipeline learned about this task. Null until the
  /// understanding pipeline has run.
  AiTaskMetadata? ai;

  // ---- Phase 5: orchestration fields ---------------------------------

  /// Parent task id when this task is an AI-generated subtask of a larger one.
  String? parentId;

  /// Ids of tasks that must be completed before this one can start.
  List<String> dependsOn;

  /// Recurrence rule (none for one-off tasks).
  Recurrence recurrence;

  /// How many times the user has ignored a reminder for this task. Feeds the
  /// decision engine's reschedule/escalate logic.
  int ignoredReminderCount;

  /// True while blocked by an unmet dependency. A locked task is hidden from
  /// "actionable now" views and auto-unlocks when its prerequisites complete.
  bool isLocked;

  Task({
    this.id,
    required this.title,
    this.description = '',
    this.isCompleted = false,
    DateTime? dateTime,
    this.priority = TaskPriority.medium,
    List<String>? tags,
    List<Subtask>? subtasks,
    this.reminder,
    this.estimatedMinutes = 30,
    this.notes = '',
    DateTime? createdAt,
    this.completedAt,
    this.executionPermission = ExecutionPermission.manual,
    this.ai,
    this.parentId,
    List<String>? dependsOn,
    this.recurrence = Recurrence.none,
    this.ignoredReminderCount = 0,
    this.isLocked = false,
  })  : dateTime = dateTime ?? DateTime.now(),
        tags = tags ?? [],
        subtasks = subtasks ?? [],
        dependsOn = dependsOn ?? [],
        createdAt = createdAt ?? DateTime.now();

  /// Fraction of subtasks completed (0..1). Returns 0 when there are none.
  double get subtaskProgress {
    if (subtasks.isEmpty) return isCompleted ? 1 : 0;
    final done = subtasks.where((s) => s.isDone).length;
    return done / subtasks.length;
  }

  bool get isOverdue =>
      !isCompleted && dateTime.isBefore(DateTime.now());

  // ============================
  // 🔥 FIRESTORE SERIALIZATION
  // ============================

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'isCompleted': isCompleted,
        'dateTime': Timestamp.fromDate(dateTime),
        'priority': priority.key,
        'tags': tags,
        'subtasks': subtasks.map((s) => s.toMap()).toList(),
        'reminder': reminder != null ? Timestamp.fromDate(reminder!) : null,
        'estimatedMinutes': estimatedMinutes,
        'notes': notes,
        'createdAt': Timestamp.fromDate(createdAt),
        'completedAt':
            completedAt != null ? Timestamp.fromDate(completedAt!) : null,
        'executionPermission': executionPermission.key,
        'ai': ai?.toMap(),
        'parentId': parentId,
        'dependsOn': dependsOn,
        'recurrence': recurrence.toMap(),
        'ignoredReminderCount': ignoredReminderCount,
        'isLocked': isLocked,
      };

  /// Builds a [Task] from a Firestore document, tolerating legacy documents
  /// that predate the extended schema (missing fields fall back to defaults).
  factory Task.fromMap(String id, Map<String, dynamic> data) {
    return Task(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      isCompleted: data['isCompleted'] ?? false,
      dateTime: _readDate(data['dateTime']) ?? DateTime.now(),
      priority: TaskPriorityX.fromKey(data['priority'] as String?),
      tags: (data['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
      subtasks: (data['subtasks'] as List?)
              ?.map((e) => Subtask.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      reminder: _readDate(data['reminder']),
      estimatedMinutes: (data['estimatedMinutes'] as num?)?.toInt() ?? 30,
      notes: data['notes'] ?? '',
      createdAt: _readDate(data['createdAt']) ?? DateTime.now(),
      completedAt: _readDate(data['completedAt']),
      executionPermission: ExecutionPermissionX.fromKey(
          data['executionPermission'] as String?),
      ai: data['ai'] != null
          ? AiTaskMetadata.fromMap(Map<String, dynamic>.from(data['ai']))
          : null,
      parentId: data['parentId'] as String?,
      dependsOn:
          (data['dependsOn'] as List?)?.map((e) => e.toString()).toList() ??
              [],
      recurrence: data['recurrence'] != null
          ? Recurrence.fromMap(Map<String, dynamic>.from(data['recurrence']))
          : Recurrence.none,
      ignoredReminderCount:
          (data['ignoredReminderCount'] as num?)?.toInt() ?? 0,
      isLocked: data['isLocked'] == true,
    );
  }

  /// Accepts either a Firestore [Timestamp] or millisecond int for resilience.
  static DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
