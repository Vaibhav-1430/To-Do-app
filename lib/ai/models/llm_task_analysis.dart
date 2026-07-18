import '../ai_engine/ai_types.dart';
import '../../models/task.dart';

/// Rich, model-produced understanding of a task. Distinct from the
/// lightweight [TaskAnalysis] in task_analyzer.dart (which is the offline,
/// text-signal analysis) — this is what the LLM returns.
class LlmTaskAnalysis {
  final TaskCategory category;
  final TaskIntent intent;
  final TaskPriority priority;

  /// Human phrase, e.g. "about 30 seconds", "~2 hours".
  final String estimatedDurationText;
  final int estimatedMinutes;

  /// easy | medium | hard.
  final String difficulty;

  /// Natural-language suggested reminder time, e.g. "Today 8 PM".
  final String suggestedReminderText;
  final DateTime? suggestedReminderAt;

  final String suggestedAgentId;
  final String reasoning;
  final List<String> tags;

  const LlmTaskAnalysis({
    required this.category,
    required this.intent,
    required this.priority,
    required this.estimatedDurationText,
    required this.estimatedMinutes,
    required this.difficulty,
    required this.suggestedReminderText,
    this.suggestedReminderAt,
    required this.suggestedAgentId,
    required this.reasoning,
    this.tags = const [],
  });

  Map<String, dynamic> toMap() => {
        'category': category.key,
        'intent': intent.key,
        'priority': priority.key,
        'estimatedDurationText': estimatedDurationText,
        'estimatedMinutes': estimatedMinutes,
        'difficulty': difficulty,
        'suggestedReminderText': suggestedReminderText,
        'suggestedReminderAt': suggestedReminderAt?.toIso8601String(),
        'suggestedAgentId': suggestedAgentId,
        'reasoning': reasoning,
        'tags': tags,
      };
}
