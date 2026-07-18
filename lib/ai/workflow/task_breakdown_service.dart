import '../../models/task.dart';
import '../../services/llm/llm_client.dart';
import '../parsing/response_parser.dart';
import '../prompts/prompts.dart';
import '../repository/ai_repository.dart';

/// A generated subtask with an offset (in minutes) from the parent's start,
/// so the caller can schedule the pieces across the available time.
class BreakdownStep {
  final String title;
  final int estimatedMinutes;
  final int orderIndex;

  const BreakdownStep({
    required this.title,
    required this.estimatedMinutes,
    required this.orderIndex,
  });
}

/// Splits a large task into ordered subtasks using the AI provider, with a
/// deterministic offline fallback. Returns child [Task]s linked to the parent
/// via `parentId`, scheduled sequentially and chained by `dependsOn` so they
/// unlock in order.
class TaskBreakdownService {
  final AIRepository ai;
  const TaskBreakdownService(this.ai);

  /// Generate subtask *definitions* for [parent]. Does not persist — the
  /// provider decides how to save them (so this stays UI/Firestore-free).
  Future<List<BreakdownStep>> plan(Task parent) async {
    try {
      final res = await ai.generate(
        [
          const LlmMessage.system(PromptCommon.persona),
          LlmMessage.user('''
Break this task into 3–6 concrete, ordered subtasks.
Task: "${parent.title}"
${parent.description.isEmpty ? '' : 'Details: ${parent.description}'}

Return JSON:
{"subtasks": [{"title": "...", "estimatedMinutes": <int>}]}
${PromptCommon.jsonOnly}'''),
        ],
        jsonMode: true,
      );
      final map = ResponseParser.tryParseObject(res.data);
      final list = (map?['subtasks'] as List?) ?? const [];
      if (list.isEmpty) return _fallback(parent);
      var i = 0;
      return list.map((e) {
        final m = Map<String, dynamic>.from(e);
        return BreakdownStep(
          title: ResponseParser.str(m, 'title', 'Step ${i + 1}'),
          estimatedMinutes: ResponseParser.intOr(m, 'estimatedMinutes', 30),
          orderIndex: i++,
        );
      }).toList();
    } catch (_) {
      return _fallback(parent);
    }
  }

  /// Materialize [steps] into linked child [Task]s. Each child is scheduled
  /// sequentially before the parent's due date and depends on the previous
  /// one (so they unlock in order). `parentIdResolver` supplies each created
  /// child's real id after it is persisted; here we only chain by index and
  /// let the caller assign real ids + dependencies.
  List<Task> toChildTasks(Task parent, List<BreakdownStep> steps) {
    final children = <Task>[];
    var cursor = parent.createdAt;
    for (final step in steps) {
      final due = cursor.add(Duration(minutes: step.estimatedMinutes));
      children.add(Task(
        title: step.title,
        estimatedMinutes: step.estimatedMinutes,
        dateTime: due.isBefore(parent.dateTime) ? due : parent.dateTime,
        parentId: parent.id,
        priority: parent.priority,
        // Locked until the previous child completes; the first is unlocked.
        isLocked: step.orderIndex > 0,
      ));
      cursor = due;
    }
    return children;
  }

  List<BreakdownStep> _fallback(Task parent) => const [
        BreakdownStep(title: 'Plan & outline', estimatedMinutes: 20, orderIndex: 0),
        BreakdownStep(title: 'Do the core work', estimatedMinutes: 45, orderIndex: 1),
        BreakdownStep(title: 'Review & finish', estimatedMinutes: 20, orderIndex: 2),
      ];
}
