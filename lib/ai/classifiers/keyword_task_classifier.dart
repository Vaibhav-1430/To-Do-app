import '../ai_engine/ai_types.dart';
import '../ai_engine/task_analyzer.dart';
import 'task_classifier.dart';

/// A single scoring rule: keywords that vote for a category.
class _CategoryRule {
  final TaskCategory category;
  final Map<String, int> weightedKeywords; // keyword -> weight
  const _CategoryRule(this.category, this.weightedKeywords);
}

/// Data-driven, rule-based classifier. No if-else chains — every category is
/// a row in a scoring table, and the highest score wins. Replaceable with an
/// LLM-backed [TaskClassifier] without touching any caller.
class KeywordTaskClassifier implements TaskClassifier {
  static const List<_CategoryRule> _rules = [
    _CategoryRule(TaskCategory.messaging, {
      'message': 2, 'text': 1, 'ping': 2, 'whatsapp': 2, 'reply': 1,
      'call': 1, 'dm': 2, 'chat': 1, 'telegram': 2,
    }),
    _CategoryRule(TaskCategory.email, {
      'email': 2, 'mail': 2, 'gmail': 2, 'inbox': 2, 'outlook': 2,
    }),
    _CategoryRule(TaskCategory.coding, {
      'leetcode': 3, 'code': 2, 'coding': 2, 'bug': 2, 'debug': 2,
      'implement': 1, 'program': 1, 'algorithm': 2, 'dsa': 2, 'github': 2,
      'solve': 1, 'compile': 2, 'refactor': 2,
    }),
    _CategoryRule(TaskCategory.research, {
      'research': 3, 'investigate': 2, 'explore': 1, 'compare': 1,
      'analyze': 1, 'dive': 1, 'survey': 1,
    }),
    _CategoryRule(TaskCategory.document, {
      'resume': 3, 'cv': 3, 'report': 2, 'document': 2, 'draft': 1,
      'essay': 2, 'letter': 1, 'slides': 2, 'presentation': 2, 'write': 1,
    }),
    _CategoryRule(TaskCategory.study, {
      'revise': 3, 'study': 2, 'exam': 2, 'syllabus': 2, 'dbms': 2,
      'chapter': 1, 'notes': 1, 'lecture': 2, 'homework': 2,
      'assignment': 2, 'quiz': 2,
    }),
    _CategoryRule(TaskCategory.planning, {
      'plan': 2, 'roadmap': 2, 'organize': 2, 'goals': 1, 'review': 1,
      'prioritize': 2,
    }),
    _CategoryRule(TaskCategory.calendar, {
      'schedule': 2, 'meeting': 2, 'calendar': 3, 'reschedule': 2,
      'standup': 2, 'sync': 1,
    }),
    _CategoryRule(TaskCategory.shopping, {
      'buy': 2, 'purchase': 2, 'order': 1, 'grocery': 3, 'groceries': 3,
      'milk': 2, 'shop': 2, 'amazon': 2, 'cart': 2,
    }),
    _CategoryRule(TaskCategory.travel, {
      'flight': 3, 'book': 1, 'train': 2, 'hotel': 2, 'trip': 2,
      'travel': 2, 'ticket': 2, 'visa': 2, 'itinerary': 3,
    }),
    _CategoryRule(TaskCategory.health, {
      'doctor': 3, 'medicine': 2, 'meds': 2, 'checkup': 2, 'dentist': 3,
      'therapy': 2, 'sleep': 1, 'water': 1, 'meditate': 2,
    }),
    _CategoryRule(TaskCategory.workout, {
      'workout': 3, 'gym': 3, 'run': 1, 'exercise': 2, 'yoga': 2,
      'cardio': 2, 'legs': 1, 'pushups': 2, 'training': 1,
    }),
  ];

  @override
  Future<ClassificationResult> classify(TaskAnalysis analysis) async {
    final text = ' ${analysis.normalizedText} ';

    final scores = <TaskCategory, int>{};
    final signals = <TaskCategory, List<String>>{};

    for (final rule in _rules) {
      for (final entry in rule.weightedKeywords.entries) {
        if (RegExp('\\b${RegExp.escape(entry.key)}\\b').hasMatch(text)) {
          scores[rule.category] = (scores[rule.category] ?? 0) + entry.value;
          (signals[rule.category] ??= []).add(entry.key);
        }
      }
    }

    if (scores.isEmpty) {
      return const ClassificationResult(
        category: TaskCategory.general,
        confidence: 0.25,
        signals: [],
      );
    }

    final best =
        scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final total = scores.values.fold<int>(0, (acc, v) => acc + v);
    final confidence = (best.value / total).clamp(0.0, 0.95);

    return ClassificationResult(
      category: best.key,
      confidence: confidence,
      signals: signals[best.key] ?? const [],
    );
  }
}
