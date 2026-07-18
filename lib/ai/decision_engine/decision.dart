/// Structured decisions produced by the [DecisionEngine].
///
/// The decision engine is pure and side-effect free: it looks at a task and
/// the user's memory and returns *what should happen*, with a reason. Acting
/// on the decision is the orchestrator's job — never the engine's.
library;

enum DecisionAction {
  /// Do nothing right now.
  none,

  /// Fire a reminder.
  remind,

  /// Postpone the reminder (too early / user busy).
  delay,

  /// Execute the task through its agent (permission-gated downstream).
  execute,

  /// Move the task to a better time.
  reschedule,

  /// Surface a proactive recommendation.
  recommend,

  /// Escalate — repeatedly ignored / urgent.
  escalate,

  /// Ask the user to decide (needs human input).
  askUser,
}

extension DecisionActionX on DecisionAction {
  String get key => name;
}

class Decision {
  final DecisionAction action;
  final String reason;

  /// 0..1 — how confident the engine is.
  final double confidence;

  /// For reschedule decisions: the proposed new due time.
  final DateTime? proposedTime;

  /// Optional structured payload (e.g. recommendation text).
  final Map<String, dynamic> data;

  const Decision({
    required this.action,
    required this.reason,
    this.confidence = 0.7,
    this.proposedTime,
    this.data = const {},
  });

  const Decision.none([this.reason = 'No action needed'])
      : action = DecisionAction.none,
        confidence = 1,
        proposedTime = null,
        data = const {};

  bool get isActionable => action != DecisionAction.none;

  Map<String, dynamic> toMap() => {
        'action': action.key,
        'reason': reason,
        'confidence': confidence,
        'proposedTime': proposedTime?.toIso8601String(),
        'data': data,
      };
}
