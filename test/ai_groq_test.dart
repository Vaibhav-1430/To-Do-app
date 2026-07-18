import 'package:flutter_test/flutter_test.dart';

import 'package:honeydo/ai/ai_engine/ai_types.dart';
import 'package:honeydo/ai/models/ai_response.dart';
import 'package:honeydo/ai/parsing/response_cache.dart';
import 'package:honeydo/ai/parsing/response_parser.dart';
import 'package:honeydo/ai/prompts/ai_context.dart';
import 'package:honeydo/ai/memory/ai_memory.dart';
import 'package:honeydo/ai/repository/composite_repository.dart';
import 'package:honeydo/ai/repository/fallback_repository.dart';
import 'package:honeydo/ai/repository/groq_repository.dart';
import 'package:honeydo/models/task.dart';
import 'package:honeydo/services/llm/llm_client.dart';

/// A fake LlmClient so we can test the whole AI stack without a network or
/// API key. Scripts either a canned response or a thrown exception.
class FakeLlmClient implements LlmClient {
  final String? scriptedContent;
  final LlmException? scriptedError;
  bool configured;
  int calls = 0;

  FakeLlmClient({
    this.scriptedContent,
    this.scriptedError,
    this.configured = true,
  });

  @override
  String get providerName => 'FakeGroq';

  @override
  bool get isConfigured => configured;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    calls++;
    if (scriptedError != null) throw scriptedError!;
    return LlmResponse(content: scriptedContent ?? '', model: 'fake-model');
  }
}

AiContext emptyContext() => AiContext(
  userName: 'Vaibhav',
  now: DateTime(2026, 7, 14, 9),
  todayTasks: const [],
  pendingTasks: const [],
  recentlyCompleted: const [],
  currentStreak: 3,
  frequentlyDelayedTitles: const [],
  memory: AiMemorySnapshot(),
);

void main() {
  group('ResponseParser', () {
    test('parses clean JSON', () {
      final m = ResponseParser.tryParseObject('{"a": 1, "b": "x"}');
      expect(m, isNotNull);
      expect(m!['a'], 1);
    });

    test('strips ```json fences', () {
      final m = ResponseParser.tryParseObject('```json\n{"a": 1}\n```');
      expect(m?['a'], 1);
    });

    test('extracts JSON embedded in prose', () {
      final m = ResponseParser.tryParseObject(
        'Sure! Here you go: {"a": 1, "nested": {"b": 2}} — done.',
      );
      expect(m?['a'], 1);
      expect((m?['nested'] as Map)['b'], 2);
    });

    test('handles braces inside strings', () {
      final m = ResponseParser.tryParseObject('{"text": "a { b } c"}');
      expect(m?['text'], 'a { b } c');
    });

    test('returns null on unrecoverable input', () {
      expect(ResponseParser.tryParseObject('no json at all'), isNull);
    });
  });

  group('GroqRepository (fake client)', () {
    test('analyzeTask parses model JSON into metadata', () async {
      final client = FakeLlmClient(
        scriptedContent: '''
{
  "category": "messaging",
  "intent": "communicate",
  "priority": "low",
  "estimatedMinutes": 1,
  "estimatedDurationText": "about 30 seconds",
  "difficulty": "easy",
  "suggestedReminderText": "Today 8 PM",
  "suggestedReminderOffsetMinutes": 60,
  "suggestedAgentId": "agent.messaging",
  "reasoning": "It's a quick birthday message.",
  "tags": ["birthday"]
}''',
      );
      final repo = GroqRepository(client);

      final res = await repo.analyzeTask(
        title: 'Message Rahul Happy Birthday',
        description: '',
        now: DateTime(2026, 7, 14),
      );

      expect(res.source, AiSource.groq);
      expect(res.data.category, TaskCategory.messaging);
      expect(res.data.priority.key, 'low');
      expect(res.data.suggestedAgentId, 'agent.messaging');
      expect(res.data.difficulty, 'easy');
    });

    test('caches identical requests (no duplicate API calls)', () async {
      final client = FakeLlmClient(
        scriptedContent:
            '{"category":"coding","intent":"solve",'
            '"priority":"medium","estimatedMinutes":30,'
            '"estimatedDurationText":"30m","difficulty":"medium",'
            '"suggestedReminderText":"None","suggestedAgentId":"agent.coding",'
            '"reasoning":"x","tags":[]}',
      );
      final repo = GroqRepository(client);

      await repo.analyzeTask(
        title: 'Solve LC 121',
        description: '',
        now: DateTime(2026),
      );
      final second = await repo.analyzeTask(
        title: 'Solve LC 121',
        description: '',
        now: DateTime(2026),
      );

      expect(client.calls, 1, reason: 'second call should hit cache');
      expect(second.source, AiSource.cache);
    });

    test('chat returns prose from the model', () async {
      final client = FakeLlmClient(
        scriptedContent: 'Here is your plan for today.',
      );
      final repo = GroqRepository(client);
      final res = await repo.chat(
        context: emptyContext(),
        history: const [],
        userMessage: 'Plan my day',
      );
      expect(res.data, contains('plan'));
      expect(res.source, AiSource.groq);
    });

    test('throws on unparseable JSON for structured calls', () async {
      final client = FakeLlmClient(scriptedContent: 'not json');
      final repo = GroqRepository(client);
      expect(
        () =>
            repo.analyzeTask(title: 't', description: '', now: DateTime(2026)),
        throwsA(isA<LlmException>()),
      );
    });
  });

  group('CompositeRepository (Groq-primary + fallback)', () {
    test('uses fallback when primary is not configured', () async {
      final primary = GroqRepository(FakeLlmClient(configured: false));
      final composite = CompositeRepository(
        primary: primary,
        fallback: FallbackRepository(),
      );

      expect(composite.isLive, isFalse);
      final res = await composite.analyzeTask(
        title: 'Buy Milk',
        description: '',
        now: DateTime(2026),
      );
      expect(res.source, AiSource.fallback);
      expect(res.data.category, TaskCategory.shopping);
    });

    test('falls back transparently when primary throws', () async {
      var fellBack = false;
      final primary = GroqRepository(
        FakeLlmClient(
          scriptedError: const LlmException(LlmErrorKind.rateLimited, '429'),
        ),
      );
      final composite = CompositeRepository(
        primary: primary,
        fallback: FallbackRepository(),
        onFallback: (_) => fellBack = true,
      );

      final res = await composite.analyzeTask(
        title: 'Revise DBMS',
        description: '',
        now: DateTime(2026),
      );

      expect(fellBack, isTrue);
      expect(res.source, AiSource.fallback);
      expect(res.data.category, TaskCategory.study);
    });

    test('returns real result when primary succeeds', () async {
      final primary = GroqRepository(
        FakeLlmClient(
          scriptedContent:
              '{"category":"research","intent":"learn",'
              '"priority":"medium","estimatedMinutes":30,'
              '"estimatedDurationText":"30m","difficulty":"medium",'
              '"suggestedReminderText":"None",'
              '"suggestedAgentId":"agent.research","reasoning":"x","tags":[]}',
        ),
      );
      final composite = CompositeRepository(
        primary: primary,
        fallback: FallbackRepository(),
      );

      final res = await composite.analyzeTask(
        title: 'Research OpenAI',
        description: '',
        now: DateTime(2026),
      );
      expect(res.source, AiSource.groq);
      expect(res.data.category, TaskCategory.research);
    });
  });

  group('ResponseCache', () {
    test('returns stored value within TTL and evicts by capacity', () {
      final cache = ResponseCache<int>(maxEntries: 2);
      cache.put('a', 1);
      cache.put('b', 2);
      expect(cache.get('a'), 1);
      cache.put('c', 3); // evicts oldest ('b', since 'a' was just used)
      expect(cache.get('c'), 3);
    });

    test('expires entries past TTL', () async {
      final cache = ResponseCache<int>(ttl: const Duration(milliseconds: 20));
      cache.put('a', 1);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(cache.get('a'), isNull);
    });
  });
}
