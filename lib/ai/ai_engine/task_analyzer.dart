/// Stage 1 of the understanding pipeline: turn raw title/description text
/// into structured signals every later stage can consume.
library;

/// Structured facts extracted from a task's text.
class TaskAnalysis {
  final String normalizedText;
  final List<String> keywords;

  /// Proper nouns / numbers spotted in the text ("Rahul", "121", "OpenAI").
  final List<String> entities;
  final bool mentionsDeadline;
  final bool soundsUrgent;

  /// 1 (trivial) .. 5 (heavy).
  final int complexity;

  const TaskAnalysis({
    required this.normalizedText,
    required this.keywords,
    required this.entities,
    required this.mentionsDeadline,
    required this.soundsUrgent,
    required this.complexity,
  });
}

class TaskAnalyzer {
  static const _stopwords = {
    'a', 'an', 'the', 'to', 'for', 'of', 'and', 'or', 'my', 'me', 'in',
    'on', 'at', 'with', 'about', 'this', 'that', 'is', 'it', 'be',
  };

  static const _urgencyWords = {
    'urgent', 'asap', 'now', 'immediately', 'today', 'tonight', 'critical',
  };

  static const _deadlineWords = {
    'by', 'before', 'due', 'deadline', 'until', 'till',
  };

  TaskAnalysis analyze(String title, String description) {
    final raw = '$title $description'.trim();
    final normalized = raw.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), ' ');
    final tokens =
        normalized.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final keywords =
        tokens.where((t) => !_stopwords.contains(t)).toSet().toList();

    // Entity heuristic: capitalized words (beyond position 0 of the title)
    // and standalone numbers. Good enough until an LLM replaces this stage.
    final entities = <String>[];
    final originalTokens =
        raw.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    for (var i = 0; i < originalTokens.length; i++) {
      final t = originalTokens[i].replaceAll(RegExp(r'[^\w]'), '');
      if (t.isEmpty) continue;
      final capitalized = RegExp(r'^[A-Z][a-zA-Z]+$').hasMatch(t);
      final numeric = RegExp(r'^\d+$').hasMatch(t);
      if ((capitalized && i > 0) || numeric) entities.add(t);
    }

    final mentionsDeadline = tokens.any(_deadlineWords.contains);
    final soundsUrgent = tokens.any(_urgencyWords.contains);
    final complexity =
        (1 + tokens.length ~/ 8 + (mentionsDeadline ? 1 : 0)).clamp(1, 5);

    return TaskAnalysis(
      normalizedText: normalized.trim(),
      keywords: keywords,
      entities: entities,
      mentionsDeadline: mentionsDeadline,
      soundsUrgent: soundsUrgent,
      complexity: complexity,
    );
  }
}
