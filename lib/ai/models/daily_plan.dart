/// A model-generated plan for the day: an ordered timeline of task blocks
/// and breaks, plus a short coaching note.
library;

class PlanBlock {
  final String startTime; // "09:00"
  final String endTime; // "09:45"
  final String title;
  final String? taskId;
  final bool isBreak;
  final String? note;

  const PlanBlock({
    required this.startTime,
    required this.endTime,
    required this.title,
    this.taskId,
    this.isBreak = false,
    this.note,
  });

  factory PlanBlock.fromMap(Map<String, dynamic> map) => PlanBlock(
        startTime: map['startTime']?.toString() ?? '',
        endTime: map['endTime']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        taskId: map['taskId']?.toString(),
        isBreak: map['isBreak'] == true,
        note: map['note']?.toString(),
      );
}

class DailyPlan {
  final String headline;
  final List<PlanBlock> blocks;
  final String coachingNote;

  const DailyPlan({
    required this.headline,
    required this.blocks,
    required this.coachingNote,
  });

  factory DailyPlan.fromMap(Map<String, dynamic> map) => DailyPlan(
        headline: map['headline']?.toString() ?? 'Your day',
        blocks: (map['blocks'] as List?)
                ?.map((e) => PlanBlock.fromMap(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        coachingNote: map['coachingNote']?.toString() ?? '',
      );
}
