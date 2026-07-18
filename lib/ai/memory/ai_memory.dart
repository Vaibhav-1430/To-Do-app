/// The AI's long-term memory of how this user actually works.
/// Feeds personalization: recommendations, scheduling, agent behavior.
library;

class AiMemorySnapshot {
  int tasksCompleted;
  int tasksFailed;
  int executionsSucceeded;
  int executionsFailed;

  /// Completed-task counts per category key.
  Map<String, int> categoryCounts;

  /// Histogram of completion hours (0–23) → preferred working hours.
  Map<int, int> completionHourHistogram;

  /// Average signed delay in minutes (positive = late) and sample count.
  double avgDelayMinutes;
  int delaySamples;

  List<String> recommendations;
  DateTime updatedAt;

  AiMemorySnapshot({
    this.tasksCompleted = 0,
    this.tasksFailed = 0,
    this.executionsSucceeded = 0,
    this.executionsFailed = 0,
    Map<String, int>? categoryCounts,
    Map<int, int>? completionHourHistogram,
    this.avgDelayMinutes = 0,
    this.delaySamples = 0,
    List<String>? recommendations,
    DateTime? updatedAt,
  })  : categoryCounts = categoryCounts ?? {},
        completionHourHistogram = completionHourHistogram ?? {},
        recommendations = recommendations ?? [],
        updatedAt = updatedAt ?? DateTime.now();

  double get completionRate {
    final total = tasksCompleted + tasksFailed;
    return total == 0 ? 0 : tasksCompleted / total;
  }

  /// Most productive hour of day, or null with no data.
  int? get peakHour {
    if (completionHourHistogram.isEmpty) return null;
    return completionHourHistogram.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }

  /// Most frequent category key, or null with no data.
  String? get favoriteCategory {
    if (categoryCounts.isEmpty) return null;
    return categoryCounts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }

  Map<String, dynamic> toMap() => {
        'tasksCompleted': tasksCompleted,
        'tasksFailed': tasksFailed,
        'executionsSucceeded': executionsSucceeded,
        'executionsFailed': executionsFailed,
        'categoryCounts': categoryCounts,
        'completionHourHistogram': completionHourHistogram
            .map((k, v) => MapEntry(k.toString(), v)),
        'avgDelayMinutes': avgDelayMinutes,
        'delaySamples': delaySamples,
        'completionRate': completionRate,
        'recommendations': recommendations,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AiMemorySnapshot.fromMap(Map<String, dynamic> map) =>
      AiMemorySnapshot(
        tasksCompleted: (map['tasksCompleted'] as num?)?.toInt() ?? 0,
        tasksFailed: (map['tasksFailed'] as num?)?.toInt() ?? 0,
        executionsSucceeded:
            (map['executionsSucceeded'] as num?)?.toInt() ?? 0,
        executionsFailed: (map['executionsFailed'] as num?)?.toInt() ?? 0,
        categoryCounts: (map['categoryCounts'] as Map?)
                ?.map((k, v) => MapEntry(k.toString(), (v as num).toInt())) ??
            {},
        completionHourHistogram: (map['completionHourHistogram'] as Map?)
                ?.map((k, v) =>
                    MapEntry(int.tryParse(k.toString()) ?? 0,
                        (v as num).toInt())) ??
            {},
        avgDelayMinutes: (map['avgDelayMinutes'] as num?)?.toDouble() ?? 0,
        delaySamples: (map['delaySamples'] as num?)?.toInt() ?? 0,
        recommendations: (map['recommendations'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        updatedAt: DateTime.tryParse(map['updatedAt'] ?? ''),
      );
}
