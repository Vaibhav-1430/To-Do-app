/// Per-task execution permission — the user's contract with the AI about
/// how far it may go on their behalf.
library;

enum ExecutionPermission {
  /// AI may analyze and remind, but the user completes the task themselves.
  manual,

  /// AI may execute, but must ask for approval every single time.
  askEveryTime,

  /// AI may execute autonomously when the task escalates.
  autoAllowed,

  /// AI must never execute this task under any circumstances.
  neverExecute,
}

extension ExecutionPermissionX on ExecutionPermission {
  String get key => name;

  String get label {
    switch (this) {
      case ExecutionPermission.manual:
        return 'Manual';
      case ExecutionPermission.askEveryTime:
        return 'Ask me';
      case ExecutionPermission.autoAllowed:
        return 'Auto';
      case ExecutionPermission.neverExecute:
        return 'Never';
    }
  }

  String get description {
    switch (this) {
      case ExecutionPermission.manual:
        return 'AI plans and reminds; you do the task.';
      case ExecutionPermission.askEveryTime:
        return 'AI asks for approval before acting.';
      case ExecutionPermission.autoAllowed:
        return 'AI may act on its own when the task is due.';
      case ExecutionPermission.neverExecute:
        return 'AI never acts on this task.';
    }
  }

  static ExecutionPermission fromKey(String? key) =>
      ExecutionPermission.values.firstWhere(
        (p) => p.name == key,
        orElse: () => ExecutionPermission.manual,
      );
}
