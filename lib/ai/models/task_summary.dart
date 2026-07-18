/// The multi-part summary the brief's Task Summarizer requires.
library;

class TaskSummary {
  final String oneLine;
  final String detailed;
  final String executionRecommendation;
  final String motivation;
  final String nextAction;

  const TaskSummary({
    required this.oneLine,
    required this.detailed,
    required this.executionRecommendation,
    required this.motivation,
    required this.nextAction,
  });

  factory TaskSummary.fromMap(Map<String, dynamic> map) => TaskSummary(
        oneLine: map['oneLine']?.toString() ?? '',
        detailed: map['detailed']?.toString() ?? '',
        executionRecommendation:
            map['executionRecommendation']?.toString() ?? '',
        motivation: map['motivation']?.toString() ?? '',
        nextAction: map['nextAction']?.toString() ?? '',
      );
}
