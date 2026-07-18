import 'package:flutter_test/flutter_test.dart';

import 'package:honeydo/ai/ai_core.dart';
import 'package:honeydo/ai/execution/agents/coding_execution_agent.dart';
import 'package:honeydo/ai/execution/agents/email_execution_agent.dart';
import 'package:honeydo/ai/execution/agents/messaging_execution_agent.dart';
import 'package:honeydo/ai/execution/agents/study_execution_agent.dart';
import 'package:honeydo/ai/execution/device/fake_device_actions.dart';
import 'package:honeydo/ai/execution/execution_agent.dart';
import 'package:honeydo/ai/execution/execution_output.dart';
import 'package:honeydo/ai/execution/notifications/notification_service.dart';
import 'package:honeydo/ai/execution/output/output_exporter.dart';
import 'package:honeydo/ai/agents/base_agent.dart';
import 'package:honeydo/ai/executor/ai_task_store.dart';
import 'package:honeydo/ai/executor/execution_report.dart';
import 'package:honeydo/ai/memory/ai_memory_repository.dart';
import 'package:honeydo/ai/memory/ai_memory_service.dart';
import 'package:honeydo/ai/models/ai_response.dart';
import 'package:honeydo/ai/models/chat_message.dart';
import 'package:honeydo/ai/models/daily_plan.dart';
import 'package:honeydo/ai/models/llm_task_analysis.dart';
import 'package:honeydo/ai/models/parsed_task.dart';
import 'package:honeydo/ai/models/task_summary.dart';
import 'package:honeydo/ai/permissions/execution_permission.dart';
import 'package:honeydo/ai/prompts/ai_context.dart';
import 'package:honeydo/ai/repository/ai_repository.dart';
import 'package:honeydo/models/task.dart';
import 'package:honeydo/services/llm/llm_client.dart';

/// A repository that returns canned generation output so executor agents can
/// be tested end-to-end without a network. `generate` returns [genResponse].
class StubRepository implements AIRepository {
  final String genResponse;
  final bool throwOnGenerate;
  StubRepository({this.genResponse = '', this.throwOnGenerate = false});

  @override
  bool get isLive => true;
  @override
  String get providerName => 'Stub';

  @override
  Future<AIResponse<String>> generate(
    List<LlmMessage> messages, {
    bool jsonMode = false,
    double temperature = 0.4,
    int maxTokens = 1400,
  }) async {
    if (throwOnGenerate) {
      throw const LlmException(LlmErrorKind.network, 'stub failure');
    }
    return AIResponse(data: genResponse, source: AiSource.groq);
  }

  // Unused by executor agents under test.
  @override
  Future<AIResponse<LlmTaskAnalysis>> analyzeTask(
          {required String title,
          required String description,
          required DateTime now}) =>
      throw UnimplementedError();
  @override
  Future<AIResponse<ParsedTask>> parseNaturalTask(
          {required String input, required DateTime now}) =>
      throw UnimplementedError();
  @override
  Future<AIResponse<TaskSummary>> summarizeTask(
          {required String title,
          required String description,
          required String status,
          required AiContext context}) =>
      throw UnimplementedError();
  @override
  Future<AIResponse<DailyPlan>> planDay({required AiContext context}) =>
      throw UnimplementedError();
  @override
  Future<AIResponse<String>> smartReminder(
          {required String title,
          required int stage,
          required DateTime due,
          required AiContext context}) =>
      throw UnimplementedError();
  @override
  Future<AIResponse<String>> chat(
          {required AiContext context,
          required List<ChatMessage> history,
          required String userMessage}) =>
      throw UnimplementedError();
}

AgentTaskInput input(String title) => AgentTaskInput(
      taskId: 't1',
      title: title,
      description: '',
      dueDate: DateTime(2026, 7, 20),
      tags: const [],
      estimatedMinutes: 30,
    );

void main() {
  group('Messaging executor', () {
    test('drafts via AI and opens the messaging app', () async {
      final device = FakeDeviceActions();
      final agent = MessagingExecutionAgent(AgentServices(
        ai: StubRepository(genResponse: 'Happy birthday, Rahul! 🎉'),
        device: device,
        exporter: FakeOutputExporter(),
      ));

      final result = await agent.produce(input('Message Rahul happy birthday'));

      expect(result.output.content, contains('Rahul'));
      expect(result.needsUserConfirmation, isTrue);
      expect(device.calls.any((c) => c.startsWith('messaging:')), isTrue);
    });

    test('falls back to a template when generation fails', () async {
      final device = FakeDeviceActions();
      final agent = MessagingExecutionAgent(AgentServices(
        ai: StubRepository(throwOnGenerate: true),
        device: device,
        exporter: FakeOutputExporter(),
      ));

      final result = await agent.produce(input('Message Sam'));
      expect(result.output.content, isNotEmpty);
      expect(device.calls, isNotEmpty); // still opened the app
    });
  });

  group('Email executor', () {
    test('parses subject/body JSON and opens mail client', () async {
      final device = FakeDeviceActions();
      final agent = EmailExecutionAgent(AgentServices(
        ai: StubRepository(
            genResponse: '{"subject":"Thesis update","body":"Dear prof…"}'),
        device: device,
        exporter: FakeOutputExporter(),
      ));

      final result = await agent.produce(input('Email professor'));
      expect(result.output.content, contains('Thesis update'));
      expect(device.calls.any((c) => c.startsWith('email:')), isTrue);
    });
  });

  group('Coding executor', () {
    test('generates a solution and saves a code file', () async {
      final exporter = FakeOutputExporter();
      final agent = CodingExecutionAgent(AgentServices(
        ai: StubRepository(
            genResponse:
                '{"language":"python","explanation":"Two pointers.",'
                '"code":"def solve():\\n    pass"}'),
        device: FakeDeviceActions(),
        exporter: exporter,
      ));

      final result = await agent.produce(input('Solve Leetcode 121'));
      expect(result.output.content, contains('python'));
      expect(exporter.saved.any((s) => s.startsWith('file:')), isTrue);
      expect(result.needsUserConfirmation, isTrue);
    });
  });

  group('Study executor', () {
    test('builds a plan and saves notes', () async {
      final exporter = FakeOutputExporter();
      final agent = StudyExecutionAgent(AgentServices(
        ai: StubRepository(
            genResponse: '{"roadmap":["Basics","Advanced"],'
                '"subtasks":["Ch1","Ch2"],"revisionPlan":"Day 1…",'
                '"quiz":[{"q":"What is ACID?","a":"…"}]}'),
        device: FakeDeviceActions(),
        exporter: exporter,
      ));

      final result = await agent.produce(input('Revise DBMS'));
      expect(result.output.content, contains('Roadmap'));
      expect(result.output.content, contains('Ch1'));
      expect(exporter.saved, isNotEmpty);
    });
  });

  group('ExecutionOutput', () {
    test('derives sensible filenames and extensions', () {
      const o = ExecutionOutput(
          title: 'Solve LC 121',
          format: OutputFormat.code,
          content: 'x',
          language: 'python');
      expect(o.fileStem, 'solve_lc_121');
      expect(o.fileExtension, 'py');
    });
  });

  group('Permission respect via engine + executor', () {
    late AiCore core;
    late InMemoryAiTaskStore store;

    setUp(() {
      store = InMemoryAiTaskStore();
      core = AiCore.custom(
        taskStore: store,
        aiRepository: StubRepository(genResponse: 'ok'),
        memoryRepositoryBuilder: (emit) => AiMemoryService(
          repository: InMemoryAiMemoryRepository(),
          emit: emit,
        ),
      );
    });

    test('neverExecute is denied before any device action', () async {
      final task = Task(
        id: 'x',
        title: 'Message Rahul',
        dateTime: DateTime.now(),
        executionPermission: ExecutionPermission.neverExecute,
      );
      task.ai = await core.pipeline.process(task);

      final report = await core.engine.attempt(task);
      expect(report.result, ExecutionResultStatus.denied);
    });

    test('autoAllowed executor runs and produces an output report', () async {
      final task = Task(
        id: 'y',
        title: 'Revise DBMS',
        dateTime: DateTime.now(),
        executionPermission: ExecutionPermission.autoAllowed,
      );
      task.ai = await core.pipeline.process(task);

      final report = await core.engine.attempt(task);
      expect(report.result, ExecutionResultStatus.success);
      expect(report.agentUsed, 'agent.study');
    });
  });

  group('BackgroundExecutionManager', () {
    test('turns successful executions into notifications', () async {
      final notifications = FakeNotificationService();
      final store = InMemoryAiTaskStore();
      final core = AiCore.custom(
        taskStore: store,
        aiRepository: StubRepository(genResponse: 'notes'),
        notificationService: notifications,
        memoryRepositoryBuilder: (emit) => AiMemoryService(
          repository: InMemoryAiMemoryRepository(),
          emit: emit,
        ),
      );

      final task = Task(
        id: 'z',
        title: 'Research OpenAI',
        dateTime: DateTime.now(),
        executionPermission: ExecutionPermission.autoAllowed,
      );
      task.ai = await core.pipeline.process(task);

      await core.background.start();
      await core.engine.attempt(task);
      // Let the event microtask propagate.
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(notifications.shown, isNotEmpty);
      expect(
        notifications.shown.any((n) => n.contains('Research')),
        isTrue,
      );
      await core.background.stop();
    });
  });
}
