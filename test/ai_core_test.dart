import 'package:flutter_test/flutter_test.dart';

import 'package:honeydo/ai/ai_core.dart';
import 'package:honeydo/ai/ai_engine/ai_types.dart';
import 'package:honeydo/ai/ai_engine/task_analyzer.dart';
import 'package:honeydo/ai/classifiers/keyword_task_classifier.dart';
import 'package:honeydo/ai/executor/ai_task_store.dart';
import 'package:honeydo/ai/executor/execution_report.dart';
import 'package:honeydo/ai/memory/ai_memory_repository.dart';
import 'package:honeydo/ai/memory/ai_memory_service.dart';
import 'package:honeydo/ai/permissions/execution_permission.dart';
import 'package:honeydo/ai/permissions/permission_policy.dart';
import 'package:honeydo/models/task.dart';

/// Test rig: fully in-memory AiCore with instant agents and no retry delay.
AiCore buildCore({InMemoryAiTaskStore? store}) {
  return AiCore.custom(
    taskStore: store ?? InMemoryAiTaskStore(),
    memoryRepositoryBuilder: (emit) => AiMemoryService(
      repository: InMemoryAiMemoryRepository(),
      emit: emit,
    ),
    agentLatency: Duration.zero,
    retryDelay: Duration.zero,
  );
}

Task makeTask(
  String title, {
  String id = 't1',
  ExecutionPermission permission = ExecutionPermission.manual,
  DateTime? due,
}) {
  return Task(
    id: id,
    title: title,
    dateTime: due ?? DateTime.now().add(const Duration(hours: 2)),
    executionPermission: permission,
  );
}

void main() {
  group('KeywordTaskClassifier', () {
    final analyzer = TaskAnalyzer();
    final classifier = KeywordTaskClassifier();

    Future<TaskCategory> classify(String title) async {
      final result = await classifier.classify(analyzer.analyze(title, ''));
      return result.category;
    }

    test('classifies the brief examples correctly', () async {
      expect(await classify('Message Rahul'), TaskCategory.messaging);
      expect(await classify('Email professor about thesis'),
          TaskCategory.email);
      expect(await classify('Solve Leetcode 121'), TaskCategory.coding);
      expect(await classify('Research OpenAI'), TaskCategory.research);
      expect(await classify('Prepare Resume'), TaskCategory.document);
      expect(await classify('Buy Milk'), TaskCategory.shopping);
      expect(await classify('Book Flight to Delhi'), TaskCategory.travel);
      expect(await classify('Revise DBMS'), TaskCategory.study);
      expect(await classify('Workout legs'), TaskCategory.workout);
    });

    test('falls back to general with low confidence', () async {
      final result =
          await classifier.classify(analyzer.analyze('Zzz xyzzy', ''));
      expect(result.category, TaskCategory.general);
      expect(result.confidence, lessThan(0.5));
    });
  });

  group('Understanding pipeline', () {
    test('produces complete metadata with a plan', () async {
      final core = buildCore();
      final task = makeTask('Research OpenAI');

      final meta = await core.pipeline.process(task);

      expect(meta.category, TaskCategory.research);
      expect(meta.agentId, 'agent.research');
      expect(meta.status, AiTaskStatus.ready);
      expect(meta.plan, isNotNull);
      expect(meta.plan!.steps, isNotEmpty);
      expect(meta.intent, TaskIntent.learn);
    });

    test('routes unknown tasks to the planner fallback', () async {
      final core = buildCore();
      final meta = await core.pipeline.process(makeTask('Zzz xyzzy'));
      expect(meta.agentId, 'agent.planner');
    });
  });

  group('PermissionPolicy', () {
    const policy = PermissionPolicy();

    test('respects every permission mode', () {
      expect(
          policy
              .evaluate(ExecutionPermission.neverExecute, userApproved: true)
              .verdict,
          PermissionVerdict.denied);
      expect(
          policy
              .evaluate(ExecutionPermission.manual, userApproved: true)
              .verdict,
          PermissionVerdict.denied);
      expect(
          policy
              .evaluate(ExecutionPermission.askEveryTime, userApproved: false)
              .verdict,
          PermissionVerdict.needsApproval);
      expect(
          policy
              .evaluate(ExecutionPermission.askEveryTime, userApproved: true)
              .verdict,
          PermissionVerdict.allowed);
      expect(
          policy
              .evaluate(ExecutionPermission.autoAllowed, userApproved: false)
              .verdict,
          PermissionVerdict.allowed);
    });
  });

  group('ExecutionEngine', () {
    test('auto-allowed digital task executes successfully', () async {
      final store = InMemoryAiTaskStore();
      final core = buildCore(store: store);
      final task = makeTask('Research OpenAI',
          permission: ExecutionPermission.autoAllowed);
      task.ai = await core.pipeline.process(task);

      final report = await core.engine.attempt(task);

      expect(report.result, ExecutionResultStatus.success);
      expect(report.agentUsed, 'agent.research');
      expect(report.retryCount, 0);
      expect(task.ai!.status, AiTaskStatus.executed);
      expect(store.reports, hasLength(1));
    });

    test('neverExecute is denied before any agent runs', () async {
      final core = buildCore();
      final task = makeTask('Research OpenAI',
          permission: ExecutionPermission.neverExecute);
      task.ai = await core.pipeline.process(task);

      final report = await core.engine.attempt(task);

      expect(report.result, ExecutionResultStatus.denied);
      expect(task.ai!.status, AiTaskStatus.skipped);
    });

    test('askEveryTime waits for approval, then executes', () async {
      final core = buildCore();
      final task = makeTask('Research OpenAI',
          permission: ExecutionPermission.askEveryTime);
      task.ai = await core.pipeline.process(task);

      final first = await core.engine.attempt(task);
      expect(first.result, ExecutionResultStatus.awaitingApproval);
      expect(task.ai!.status, AiTaskStatus.awaitingApproval);

      final second = await core.engine.attempt(task,
          userApproved: true, method: CompletionMethod.aiWithApproval);
      expect(second.result, ExecutionResultStatus.success);
      expect(second.completionMethod, CompletionMethod.aiWithApproval);
    });

    test('messaging executor produces a draft and needs confirmation',
        () async {
      // Phase 4: the messaging agent now really executes — it drafts a
      // message (template when offline) and opens the messaging app, then
      // waits for the user to confirm sending. It is no longer "blocked".
      final core = buildCore();
      final task = makeTask('Message Rahul',
          permission: ExecutionPermission.autoAllowed);
      task.ai = await core.pipeline.process(task);

      final report = await core.engine.attempt(task);

      expect(report.result, ExecutionResultStatus.success);
      expect(report.output, isNotNull);
      expect(report.summary.toLowerCase(), contains('confirm'));
    });
  });

  group('ReminderEngine', () {
    test('escalates through reminder stages as time passes', () async {
      final core = buildCore();
      final due = DateTime(2026, 7, 20, 18, 0);
      final task = makeTask('Revise DBMS', due: due);
      task.ai = await core.pipeline.process(task);

      // 30 hours before due: nothing fires.
      var actions = await core.reminders
          .tick([task], now: due.subtract(const Duration(hours: 30)));
      expect(actions, 0);
      expect(task.ai!.reminderStage, 0);

      // 23 hours before due: reminder 1.
      actions = await core.reminders
          .tick([task], now: due.subtract(const Duration(hours: 23)));
      expect(actions, 1);
      expect(task.ai!.reminderStage, 1);

      // 2 hours before due: catches up to reminder 2.
      actions = await core.reminders
          .tick([task], now: due.subtract(const Duration(hours: 2)));
      expect(actions, 1);
      expect(task.ai!.reminderStage, 2);

      // 10 minutes before due: reminder 3.
      actions = await core.reminders
          .tick([task], now: due.subtract(const Duration(minutes: 10)));
      expect(actions, 1);
      expect(task.ai!.reminderStage, 3);
    });

    test('past due escalates to AI evaluation exactly once', () async {
      final store = InMemoryAiTaskStore();
      final core = buildCore(store: store);
      final due = DateTime(2026, 7, 20, 18, 0);
      // manual permission → escalation runs but policy denies execution.
      final task = makeTask('Revise DBMS', due: due);
      task.ai = await core.pipeline.process(task);
      task.ai!.reminderStage = 3;

      final actions = await core.reminders
          .tick([task], now: due.add(const Duration(minutes: 5)));
      expect(actions, 1);
      expect(task.ai!.reminderStage, 4); // escalated marker

      // The escalation produced a (denied) execution report.
      expect(store.reports, hasLength(1));
      expect(store.reports.first.result, ExecutionResultStatus.denied);
      expect(store.reports.first.completionMethod,
          CompletionMethod.reminderEscalation);

      // Second tick: no double-escalation.
      final again = await core.reminders
          .tick([task], now: due.add(const Duration(minutes: 10)));
      expect(again, 0);
    });

    test('stale overdue tasks are not surprise-executed', () async {
      final store = InMemoryAiTaskStore();
      final core = buildCore(store: store);
      final due = DateTime(2026, 7, 1, 18, 0);
      final task = makeTask('Research OpenAI',
          due: due, permission: ExecutionPermission.autoAllowed);
      task.ai = await core.pipeline.process(task);

      final actions = await core.reminders
          .tick([task], now: due.add(const Duration(days: 3)));

      expect(actions, 0); // marked escalated, but no execution attempted
      expect(task.ai!.reminderStage, 4);
      expect(store.reports, isEmpty);
    });
  });

  group('AiMemoryService', () {
    test('learns from completions and derives recommendations', () async {
      final memory = AiMemoryService(
        repository: InMemoryAiMemoryRepository(),
      );
      final core = buildCore();

      for (var i = 0; i < 3; i++) {
        final task = makeTask('Revise DBMS', id: 't$i');
        task.ai = await core.pipeline.process(task);
        task.completedAt = DateTime(2026, 7, 14, 21, 0);
        await memory.recordTaskCompleted(task);
      }

      final snap = memory.snapshot;
      expect(snap.tasksCompleted, 3);
      expect(snap.favoriteCategory, 'study');
      expect(snap.peakHour, 21);
      expect(snap.completionRate, 1.0);
      expect(snap.recommendations, isNotEmpty);
    });
  });
}
