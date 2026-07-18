import 'package:flutter_test/flutter_test.dart';

import 'package:honeydo/ai/decision_engine/decision.dart';
import 'package:honeydo/ai/decision_engine/decision_engine.dart';
import 'package:honeydo/ai/decision_engine/learning_system.dart';
import 'package:honeydo/ai/decision_engine/recommendation_engine.dart';
import 'package:honeydo/ai/decision_engine/recommendation_repository.dart';
import 'package:honeydo/ai/memory/ai_memory.dart';
import 'package:honeydo/ai/memory/ai_memory_repository.dart';
import 'package:honeydo/ai/memory/ai_memory_service.dart';
import 'package:honeydo/ai/orchestrator/productivity_score.dart';
import 'package:honeydo/ai/permissions/execution_permission.dart';
import 'package:honeydo/ai/scheduler/execution_queue.dart';
import 'package:honeydo/ai/workflow/dependency_resolver.dart';
import 'package:honeydo/ai/workflow/recurrence_service.dart';
import 'package:honeydo/ai/workflow/workflow.dart';
import 'package:honeydo/ai/workflow/workflow_runner.dart';
import 'package:honeydo/models/task.dart';

Task task(
  String id, {
  String title = 'T',
  DateTime? due,
  ExecutionPermission perm = ExecutionPermission.manual,
  int ignored = 0,
  int estMin = 30,
  bool completed = false,
  List<String> deps = const [],
  bool locked = false,
  Recurrence recurrence = Recurrence.none,
}) {
  return Task(
    id: id,
    title: title,
    dateTime: due ?? DateTime(2026, 7, 20, 12),
    executionPermission: perm,
    ignoredReminderCount: ignored,
    estimatedMinutes: estMin,
    isCompleted: completed,
    dependsOn: deps,
    isLocked: locked,
    recurrence: recurrence,
  );
}

void main() {
  group('DecisionEngine', () {
    const engine = DecisionEngine();
    final ctx = DecisionContext(
        now: DateTime(2026, 7, 20, 12), memory: AiMemorySnapshot());

    test('reminds when due soon', () {
      final d = engine.decide(
          task('a', due: DateTime(2026, 7, 20, 12, 20)), ctx);
      expect(d.action, DecisionAction.remind);
    });

    test('reschedules a repeatedly ignored task', () {
      final d = engine.decide(task('a', ignored: 3), ctx);
      expect(d.action, DecisionAction.reschedule);
      expect(d.proposedTime, isNotNull);
    });

    test('escalates an overdue manual task', () {
      final d = engine.decide(
          task('a', due: DateTime(2026, 7, 20, 10)), ctx);
      expect(d.action, DecisionAction.escalate);
    });

    test('asks the user for an overdue ask-every-time task', () {
      final d = engine.decide(
          task('a',
              due: DateTime(2026, 7, 20, 10),
              perm: ExecutionPermission.askEveryTime),
          ctx);
      expect(d.action, DecisionAction.askUser);
    });

    test('recommends a quick win', () {
      final d = engine.decide(
          task('a', estMin: 15, due: DateTime(2026, 7, 20, 20)), ctx);
      expect(d.action, DecisionAction.recommend);
      expect(d.data['kind'], 'quick_win');
    });

    test('does nothing for completed or locked tasks', () {
      expect(engine.decide(task('a', completed: true), ctx).action,
          DecisionAction.none);
      expect(engine.decide(task('a', locked: true), ctx).action,
          DecisionAction.none);
    });
  });

  group('DependencyResolver', () {
    const resolver = DependencyResolver();

    test('locks a task with an incomplete prerequisite', () {
      final a = task('a');
      final b = task('b', deps: ['a']);
      expect(resolver.shouldBeLocked(b, [a, b]), isTrue);
    });

    test('unlocks dependents when prerequisite completes', () {
      final a = task('a', completed: true);
      final b = task('b', deps: ['a'], locked: true);
      final unlocked = resolver.unlockedBy(a, [a, b]);
      expect(unlocked.map((t) => t.id), contains('b'));
      expect(b.isLocked, isFalse);
    });

    test('topological order respects dependencies', () {
      final a = task('a');
      final b = task('b', deps: ['a']);
      final c = task('c', deps: ['b']);
      final ordered = resolver.topologicalOrder([c, b, a]);
      final ids = ordered.map((t) => t.id).toList();
      expect(ids.indexOf('a'), lessThan(ids.indexOf('b')));
      expect(ids.indexOf('b'), lessThan(ids.indexOf('c')));
    });
  });

  group('RecurrenceService', () {
    const svc = RecurrenceService();

    test('returns null for a one-off task', () {
      expect(svc.nextInstance(task('a')), isNull);
    });

    test('regenerates the next weekly instance', () {
      final t = task('a',
          due: DateTime(2026, 7, 20, 9),
          recurrence: const Recurrence(kind: RecurrenceKind.weekly));
      final next = svc.nextInstance(t);
      expect(next, isNotNull);
      expect(next!.dateTime, DateTime(2026, 7, 27, 9));
      expect(next.isCompleted, isFalse);
      expect(next.recurrence.kind, RecurrenceKind.weekly);
    });
  });

  group('WorkflowRunner', () {
    test('runs steps in order and records the run', () async {
      final order = <String>[];
      final wf = Workflow(
        id: 'wf',
        name: 'test',
        trigger: WorkflowTrigger.taskCompleted,
        steps: [
          _RecordStep('one', order),
          _RecordStep('two', order),
        ],
      );
      final runner = WorkflowRunner()..register(wf);
      final runs = await runner.fire(
          WorkflowTrigger.taskCompleted, WorkflowContext(task: task('a')));
      expect(order, ['one', 'two']);
      expect(runs.single.success, isTrue);
    });

    test('stops on failure by default', () async {
      final order = <String>[];
      final wf = Workflow(
        id: 'wf',
        name: 'test',
        trigger: WorkflowTrigger.taskCompleted,
        steps: [
          _RecordStep('one', order, fail: true),
          _RecordStep('two', order),
        ],
      );
      final runner = WorkflowRunner()..register(wf);
      final runs = await runner.fire(
          WorkflowTrigger.taskCompleted, WorkflowContext());
      expect(order, ['one']);
      expect(runs.single.success, isFalse);
    });
  });

  group('ExecutionQueue', () {
    test('processes jobs and records completion', () async {
      final processed = <String>[];
      final queue = ExecutionQueue(
        retryBackoff: Duration.zero,
        runner: (job) async {
          processed.add(job.task.id!);
          return true;
        },
      );
      queue.enqueue(task('a'));
      queue.enqueue(task('b'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(processed, ['a', 'b']);
      expect(queue.completed.length, 2);
    });

    test('retries a failing job up to maxAttempts', () async {
      var calls = 0;
      final queue = ExecutionQueue(
        retryBackoff: Duration.zero,
        runner: (job) async {
          calls++;
          return false;
        },
      );
      queue.enqueue(task('a'), maxAttempts: 3);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(calls, 3);
      expect(queue.failed.length, 1);
    });

    test('higher priority jobs run first', () async {
      final order = <String>[];
      final queue = ExecutionQueue(
        retryBackoff: Duration.zero,
        runner: (job) async {
          order.add(job.task.id!);
          return true;
        },
      );
      queue.pause();
      queue.enqueue(task('low'), priority: JobPriority.low);
      queue.enqueue(task('urgent'), priority: JobPriority.urgent);
      queue.resume();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(order.first, 'urgent');
    });
  });

  group('ProductivityScoreService', () {
    test('produces a 0-100 score with explained factors', () {
      const svc = ProductivityScoreService();
      final memory = AiMemorySnapshot(
        tasksCompleted: 8,
        tasksFailed: 2,
        executionsSucceeded: 3,
      );
      final score = svc.compute(
        tasks: [task('a', completed: true), task('b')],
        memory: memory,
        currentStreak: 7,
      );
      expect(score.score, inInclusiveRange(0, 100));
      expect(score.factors.length, 6);
      expect(score.factors.every((f) => f.explanation.isNotEmpty), isTrue);
    });
  });

  group('RecommendationEngine + LearningSystem', () {
    test('dedupes, records accept/reject, and suppresses rejected kinds',
        () async {
      final engine =
          RecommendationEngine(repository: InMemoryRecommendationRepository());
      final memory = AiMemoryService(
          repository: InMemoryAiMemoryRepository());
      final learning = LearningSystem(memory: memory);

      final r1 = engine.add('Study after dinner', 'peak_hour');
      final dup = engine.add('Study after dinner', 'peak_hour');
      expect(r1, isNotNull);
      expect(dup, isNull); // de-duplicated

      // Reject the same kind several times → learning suppresses it.
      for (var i = 0; i < 3; i++) {
        final rec = engine.add('n$i', 'noisy_kind')!;
        learning.recordRejected(rec);
      }
      expect(learning.shouldSurface('noisy_kind'), isFalse);
      expect(learning.shouldSurface('peak_hour'), isTrue);
    });
  });
}

class _RecordStep implements WorkflowStep {
  final String label;
  final List<String> sink;
  final bool fail;
  _RecordStep(this.label, this.sink, {this.fail = false});

  @override
  String get name => label;

  @override
  Future<StepResult> run(WorkflowContext ctx) async {
    sink.add(label);
    return fail ? StepResult.fail(label) : StepResult.ok(label);
  }
}
