import 'execution_permission.dart';

enum PermissionVerdict { allowed, needsApproval, denied }

class PermissionDecision {
  final PermissionVerdict verdict;
  final String reason;
  const PermissionDecision(this.verdict, this.reason);

  bool get isAllowed => verdict == PermissionVerdict.allowed;
}

/// The single authority on whether the AI may execute a task.
/// Every execution path MUST pass through [evaluate] — no exceptions.
class PermissionPolicy {
  const PermissionPolicy();

  PermissionDecision evaluate(
    ExecutionPermission permission, {
    required bool userApproved,
  }) {
    switch (permission) {
      case ExecutionPermission.neverExecute:
        return const PermissionDecision(
          PermissionVerdict.denied,
          'User has forbidden autonomous execution for this task.',
        );
      case ExecutionPermission.manual:
        return const PermissionDecision(
          PermissionVerdict.denied,
          'Task is manual-only. The AI reminds; the user executes.',
        );
      case ExecutionPermission.askEveryTime:
        return userApproved
            ? const PermissionDecision(
                PermissionVerdict.allowed, 'User approved this execution.')
            : const PermissionDecision(PermissionVerdict.needsApproval,
                'Task requires per-execution approval.');
      case ExecutionPermission.autoAllowed:
        return const PermissionDecision(
            PermissionVerdict.allowed, 'User pre-authorized auto-execution.');
    }
  }
}
