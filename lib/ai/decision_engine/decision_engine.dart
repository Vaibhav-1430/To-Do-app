import '../../models/task.dart';
import '../memory/ai_memory.dart';
import '../permissions/execution_permission.dart';
import 'decision.dart';

/// The signals the engine reasons over, gathered once per evaluation.
class DecisionContext {
  final DateTime now;
  final AiMemorySnapshot memory;

  const DecisionContext({required this.now, required this.memory});
}

/// Decides what should happen to a task next.
///
/// Deterministic and pure — same inputs give the same decision — which makes
/// the whole autonomous layer testable. The rules are ordered by priority:
/// the first rule that matches wins, so behavior is predictable and easy to
/// extend (add a rule, not an if-branch buried in a method).
class DecisionEngine {
  /// A task ignored this many times is escalated / rescheduled.
  final int escalateAfterIgnores;

  const DecisionEngine({this.escalateAfterIgnores = 3});

  Decision decide(Task task, DecisionContext ctx) {
    // Completed or locked tasks need nothing.
    if (task.isCompleted) return const Decision.none('Task already complete');
    if (task.isLocked) {
      return const Decision.none('Blocked by an unmet dependency');
    }

    final meta = task.ai;
    final overdue = task.dateTime.isBefore(ctx.now);
    final minutesUntilDue = task.dateTime.difference(ctx.now).inMinutes;

    // 1. Repeatedly ignored → reschedule to a better time, and explain.
    if (task.ignoredReminderCount >= escalateAfterIgnores) {
      final better = _suggestBetterTime(task, ctx);
      return Decision(
        action: DecisionAction.reschedule,
        reason:
            'You have postponed "${task.title}" ${task.ignoredReminderCount} '
            'times. Moving it to a time you\'re more likely to act on.',
        confidence: 0.8,
        proposedTime: better,
        data: {'ignored': task.ignoredReminderCount},
      );
    }

    // 2. Overdue → decide by permission (security: only auto may execute).
    if (overdue) {
      if (task.executionPermission == ExecutionPermission.autoAllowed &&
          (meta?.plan?.requiresApproval == false)) {
        return Decision(
          action: DecisionAction.execute,
          reason: '"${task.title}" is overdue and you pre-authorized '
              'auto-execution.',
          confidence: 0.85,
        );
      }
      if (task.executionPermission == ExecutionPermission.askEveryTime) {
        return Decision(
          action: DecisionAction.askUser,
          reason: '"${task.title}" is overdue. Want the AI to handle it?',
          confidence: 0.75,
        );
      }
      return Decision(
        action: DecisionAction.escalate,
        reason: '"${task.title}" is overdue and still needs you.',
        confidence: 0.8,
      );
    }

    // 3. Approaching due time → remind, unless it's too early (delay).
    if (minutesUntilDue <= 30) {
      return Decision(
        action: DecisionAction.remind,
        reason: '"${task.title}" is due soon.',
        confidence: 0.8,
      );
    }
    if (minutesUntilDue <= 180) {
      // Within a few hours — remind once we're inside the productive window.
      final peak = ctx.memory.peakHour;
      if (peak != null && ctx.now.hour == peak) {
        return Decision(
          action: DecisionAction.recommend,
          reason: 'This is usually your most productive hour — a good time '
              'for "${task.title}".',
          confidence: 0.7,
          data: {'kind': 'peak_hour'},
        );
      }
      return Decision(
        action: DecisionAction.delay,
        reason: 'Still a few hours out; holding the reminder.',
        confidence: 0.6,
      );
    }

    // 4. Short task the user could knock out now.
    if (task.estimatedMinutes <= 20 && minutesUntilDue <= 24 * 60) {
      return Decision(
        action: DecisionAction.recommend,
        reason: '"${task.title}" only needs ${task.estimatedMinutes} minutes — '
            'an easy win today.',
        confidence: 0.65,
        data: {'kind': 'quick_win'},
      );
    }

    return const Decision.none('Nothing due for this task yet');
  }

  /// Pick a better time: the user's peak hour today (or tomorrow if past).
  DateTime _suggestBetterTime(Task task, DecisionContext ctx) {
    final peak = ctx.memory.peakHour ?? 19; // default: after dinner
    var candidate =
        DateTime(ctx.now.year, ctx.now.month, ctx.now.day, peak);
    if (!candidate.isAfter(ctx.now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }
}
