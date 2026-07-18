import '../planner/execution_plan.dart';
import 'ai_types.dart';

/// Everything the AI knows about a task, persisted alongside it in the
/// task document under the `ai` field.
class AiTaskMetadata {
  TaskCategory category;
  TaskIntent intent;
  double confidence;
  String agentId;
  String agentName;
  AiTaskStatus status;
  ExecutionPlan? plan;
  DateTime analyzedAt;
  String pipelineVersion;

  /// Reminder escalation progress: 0 = none fired, 1..3 = reminders fired,
  /// 4 = escalated to AI evaluation. Owned by the ReminderEngine.
  int reminderStage;
  DateTime? lastReminderAt;

  /// Lightweight copy of the most recent execution report.
  Map<String, dynamic>? lastReportSummary;

  /// Free-form note from the pipeline (e.g. degraded-analysis explanation).
  String? note;

  AiTaskMetadata({
    required this.category,
    required this.intent,
    required this.confidence,
    required this.agentId,
    required this.agentName,
    this.status = AiTaskStatus.ready,
    this.plan,
    DateTime? analyzedAt,
    this.pipelineVersion = 'pipeline.v1',
    this.reminderStage = 0,
    this.lastReminderAt,
    this.lastReportSummary,
    this.note,
  }) : analyzedAt = analyzedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'category': category.key,
        'intent': intent.key,
        'confidence': confidence,
        'agentId': agentId,
        'agentName': agentName,
        'status': status.key,
        'plan': plan?.toMap(),
        'analyzedAt': analyzedAt.toIso8601String(),
        'pipelineVersion': pipelineVersion,
        'reminderStage': reminderStage,
        'lastReminderAt': lastReminderAt?.toIso8601String(),
        'lastReportSummary': lastReportSummary,
        'note': note,
      };

  factory AiTaskMetadata.fromMap(Map<String, dynamic> map) => AiTaskMetadata(
        category: TaskCategoryX.fromKey(map['category'] as String?),
        intent: TaskIntentX.fromKey(map['intent'] as String?),
        confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
        agentId: map['agentId'] ?? '',
        agentName: map['agentName'] ?? '',
        status: AiTaskStatusX.fromKey(map['status'] as String?),
        plan: map['plan'] != null
            ? ExecutionPlan.fromMap(Map<String, dynamic>.from(map['plan']))
            : null,
        analyzedAt: DateTime.tryParse(map['analyzedAt'] ?? ''),
        pipelineVersion: map['pipelineVersion'] ?? 'pipeline.v1',
        reminderStage: (map['reminderStage'] as num?)?.toInt() ?? 0,
        lastReminderAt: map['lastReminderAt'] != null
            ? DateTime.tryParse(map['lastReminderAt'])
            : null,
        lastReportSummary: map['lastReportSummary'] != null
            ? Map<String, dynamic>.from(map['lastReportSummary'])
            : null,
        note: map['note'] as String?,
      );
}
