import '../ai_engine/ai_types.dart';
import '../ai_engine/task_analyzer.dart';

/// Contract for intent detection. Swap in an LLM-backed implementation at
/// the composition root when ready — same interface, zero caller changes.
abstract class IntentDetector {
  Future<TaskIntent> detect(TaskAnalysis analysis, TaskCategory category);
}

/// Heuristic implementation: verb table first, category default second.
class HeuristicIntentDetector implements IntentDetector {
  static const Map<String, TaskIntent> _verbIntents = {
    'message': TaskIntent.communicate,
    'email': TaskIntent.communicate,
    'call': TaskIntent.communicate,
    'reply': TaskIntent.communicate,
    'buy': TaskIntent.acquire,
    'purchase': TaskIntent.acquire,
    'order': TaskIntent.acquire,
    'book': TaskIntent.schedule,
    'schedule': TaskIntent.schedule,
    'plan': TaskIntent.organize,
    'organize': TaskIntent.organize,
    'solve': TaskIntent.solve,
    'fix': TaskIntent.solve,
    'debug': TaskIntent.solve,
    'implement': TaskIntent.solve,
    'revise': TaskIntent.learn,
    'study': TaskIntent.learn,
    'learn': TaskIntent.learn,
    'research': TaskIntent.learn,
    'write': TaskIntent.produce,
    'prepare': TaskIntent.produce,
    'draft': TaskIntent.produce,
    'create': TaskIntent.produce,
    'workout': TaskIntent.maintain,
    'exercise': TaskIntent.maintain,
    'meditate': TaskIntent.maintain,
  };

  static const Map<TaskCategory, TaskIntent> _categoryDefaults = {
    TaskCategory.messaging: TaskIntent.communicate,
    TaskCategory.email: TaskIntent.communicate,
    TaskCategory.coding: TaskIntent.solve,
    TaskCategory.research: TaskIntent.learn,
    TaskCategory.study: TaskIntent.learn,
    TaskCategory.document: TaskIntent.produce,
    TaskCategory.planning: TaskIntent.organize,
    TaskCategory.calendar: TaskIntent.schedule,
    TaskCategory.shopping: TaskIntent.acquire,
    TaskCategory.travel: TaskIntent.schedule,
    TaskCategory.health: TaskIntent.maintain,
    TaskCategory.workout: TaskIntent.maintain,
  };

  @override
  Future<TaskIntent> detect(
      TaskAnalysis analysis, TaskCategory category) async {
    for (final keyword in analysis.keywords) {
      final intent = _verbIntents[keyword];
      if (intent != null) return intent;
    }
    return _categoryDefaults[category] ?? TaskIntent.unknown;
  }
}
