/// A proactive recommendation surfaced to the user.
library;

enum RecommendationStatus { pending, accepted, rejected, expired }

extension RecommendationStatusX on RecommendationStatus {
  String get key => name;
  static RecommendationStatus fromKey(String? k) =>
      RecommendationStatus.values.firstWhere(
        (s) => s.name == k,
        orElse: () => RecommendationStatus.pending,
      );
}

class Recommendation {
  final String id;
  final String text;

  /// Short machine kind for the learning system (e.g. "quick_win",
  /// "peak_hour", "reschedule", "ignored").
  final String kind;
  final String? taskId;
  final DateTime createdAt;
  RecommendationStatus status;

  Recommendation({
    required this.id,
    required this.text,
    required this.kind,
    this.taskId,
    DateTime? createdAt,
    this.status = RecommendationStatus.pending,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'kind': kind,
        'taskId': taskId,
        'createdAt': createdAt.toIso8601String(),
        'status': status.key,
      };

  factory Recommendation.fromMap(Map<String, dynamic> m) => Recommendation(
        id: m['id']?.toString() ?? '',
        text: m['text']?.toString() ?? '',
        kind: m['kind']?.toString() ?? 'general',
        taskId: m['taskId']?.toString(),
        createdAt: DateTime.tryParse(m['createdAt']?.toString() ?? ''),
        status: RecommendationStatusX.fromKey(m['status'] as String?),
      );
}
