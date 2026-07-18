/// Core enums shared across the AI module.
///
/// Pure Dart — no Flutter, no Firebase. Everything in `lib/ai/` must stay
/// backend-portable so the same core can run in a Cloud Function later.
library;

/// What domain a task belongs to. Drives agent selection.
enum TaskCategory {
  messaging,
  email,
  coding,
  research,
  document,
  study,
  planning,
  calendar,
  shopping,
  travel,
  health,
  workout,
  general,
}

extension TaskCategoryX on TaskCategory {
  String get key => name;

  String get label => name[0].toUpperCase() + name.substring(1);

  static TaskCategory fromKey(String? key) => TaskCategory.values.firstWhere(
        (c) => c.name == key,
        orElse: () => TaskCategory.general,
      );
}

/// What the user is fundamentally trying to do.
enum TaskIntent {
  communicate,
  produce,
  solve,
  learn,
  acquire,
  schedule,
  maintain,
  organize,
  unknown,
}

extension TaskIntentX on TaskIntent {
  String get key => name;

  String get label => name[0].toUpperCase() + name.substring(1);

  static TaskIntent fromKey(String? key) => TaskIntent.values.firstWhere(
        (i) => i.name == key,
        orElse: () => TaskIntent.unknown,
      );
}

/// Lifecycle of a task inside the AI system.
enum AiTaskStatus {
  unanalyzed,
  analyzing,
  ready,
  awaitingApproval,
  executing,
  executed,
  failed,
  skipped,
}

extension AiTaskStatusX on AiTaskStatus {
  String get key => name;

  static AiTaskStatus fromKey(String? key) => AiTaskStatus.values.firstWhere(
        (s) => s.name == key,
        orElse: () => AiTaskStatus.unanalyzed,
      );
}
