/// Execution plan models — what an agent intends to do, step by step.
library;

enum PlanStepType { preparation, reminder, action, verification, report }

extension PlanStepTypeX on PlanStepType {
  String get key => name;

  static PlanStepType fromKey(String? key) => PlanStepType.values.firstWhere(
        (t) => t.name == key,
        orElse: () => PlanStepType.action,
      );
}

class PlanStep {
  final int order;
  final String title;
  final String detail;
  final PlanStepType type;
  final int estimatedMinutes;

  const PlanStep({
    required this.order,
    required this.title,
    required this.detail,
    required this.type,
    this.estimatedMinutes = 5,
  });

  Map<String, dynamic> toMap() => {
        'order': order,
        'title': title,
        'detail': detail,
        'type': type.key,
        'estimatedMinutes': estimatedMinutes,
      };

  factory PlanStep.fromMap(Map<String, dynamic> map) => PlanStep(
        order: (map['order'] as num?)?.toInt() ?? 0,
        title: map['title'] ?? '',
        detail: map['detail'] ?? '',
        type: PlanStepTypeX.fromKey(map['type'] as String?),
        estimatedMinutes: (map['estimatedMinutes'] as num?)?.toInt() ?? 5,
      );
}

class ExecutionPlan {
  final String agentId;
  final List<PlanStep> steps;

  /// True when the owning agent cannot act autonomously (e.g. it would need
  /// an external integration) and a human must stay in the loop.
  final bool requiresApproval;

  const ExecutionPlan({
    required this.agentId,
    required this.steps,
    this.requiresApproval = true,
  });

  Duration get estimatedDuration => Duration(
      minutes: steps.fold<int>(0, (acc, s) => acc + s.estimatedMinutes));

  Map<String, dynamic> toMap() => {
        'agentId': agentId,
        'requiresApproval': requiresApproval,
        'steps': steps.map((s) => s.toMap()).toList(),
      };

  factory ExecutionPlan.fromMap(Map<String, dynamic> map) => ExecutionPlan(
        agentId: map['agentId'] ?? '',
        requiresApproval: map['requiresApproval'] ?? true,
        steps: (map['steps'] as List?)
                ?.map((e) => PlanStep.fromMap(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
      );
}
