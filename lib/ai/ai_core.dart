import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/task.dart';
import '../services/ai_env.dart';
import '../services/llm/groq_client.dart';
import 'agent_router/agent_registry.dart';
import 'agent_router/agent_router.dart';
import 'agents/calendar_agent.dart';
import 'agents/health_agent.dart';
import 'agents/shopping_agent.dart';
import 'agents/travel_agent.dart';
import 'agents/workout_agent.dart';
import 'execution/agents/coding_execution_agent.dart';
import 'execution/agents/document_execution_agent.dart';
import 'execution/agents/email_execution_agent.dart';
import 'execution/agents/messaging_execution_agent.dart';
import 'execution/agents/planner_execution_agent.dart';
import 'execution/agents/research_execution_agent.dart';
import 'execution/agents/study_execution_agent.dart';
import 'execution/background_execution_manager.dart';
import 'execution/device/device_actions.dart';
import 'execution/device/fake_device_actions.dart';
import 'execution/device/real_device_actions.dart';
import 'execution/execution_agent.dart';
import 'execution/notifications/local_notification_service.dart';
import 'execution/notifications/notification_service.dart';
import 'execution/output/output_exporter.dart';
import 'execution/output/real_output_exporter.dart';
import 'ai_engine/ai_events.dart';
import 'ai_engine/ai_task_metadata.dart';
import 'ai_engine/task_analyzer.dart';
import 'ai_engine/task_pipeline.dart';
import 'ai_service.dart';
import 'classifiers/intent_detector.dart';
import 'classifiers/keyword_task_classifier.dart';
import 'classifiers/llm_task_classifier.dart';
import 'classifiers/task_classifier.dart';
import 'executor/ai_task_store.dart';
import 'executor/execution_engine.dart';
import 'executor/execution_report.dart';
import 'executor/firestore_ai_task_store.dart';
import 'executor/reminder_engine.dart';
import 'memory/ai_memory_repository.dart';
import 'memory/ai_memory_service.dart';
import 'memory/firestore_ai_memory_repository.dart';
import 'permissions/permission_policy.dart';
import 'planner/execution_planner.dart';
import 'repository/ai_repository.dart';
import 'repository/composite_repository.dart';
import 'repository/fallback_repository.dart';
import 'repository/groq_repository.dart';
import 'decision_engine/decision_engine.dart';
import 'decision_engine/firestore_recommendation_repository.dart';
import 'decision_engine/learning_system.dart';
import 'decision_engine/recommendation_engine.dart';
import 'decision_engine/recommendation_repository.dart';
import 'observer/background_observer.dart';
import 'orchestrator/ai_review.dart';
import 'orchestrator/execution_history.dart';
import 'orchestrator/firestore_execution_history.dart';
import 'orchestrator/master_orchestrator.dart';
import 'orchestrator/productivity_score.dart';
import 'scheduler/execution_queue.dart';
import 'workflow/dependency_resolver.dart';
import 'workflow/recurrence_service.dart';
import 'workflow/task_breakdown_service.dart';
import 'workflow/workflow.dart';
import 'workflow/workflow_runner.dart';
import 'workflow/workflow_steps.dart';

/// Composition root of the AI module — the only place where concrete
/// implementations are chosen and wired together (dependency injection).
///
/// To plug in an LLM later: build LLM-backed implementations of
/// [TaskClassifier] / [IntentDetector] / [ExecutionPlanner] / [BaseAgent]
/// and swap them here. Nothing outside this file changes.
class AiCore {
  final AgentRegistry registry;
  final TaskUnderstandingPipeline pipeline;
  final ExecutionEngine engine;
  final ReminderEngine reminders;
  final AiMemoryService memory;
  final AiTaskStore taskStore;

  /// The real (or offline) LLM capability surface. Widgets/providers use
  /// [service]; [repository] is exposed for advanced callers/tests.
  final AIRepository repository;
  final AIService service;

  /// Phase-4 device services and background execution.
  final NotificationService notifications;
  final BackgroundExecutionManager background;

  /// Phase-5 autonomous orchestration layer.
  final MasterOrchestrator orchestrator;
  final BackgroundObserver observer;
  final DecisionEngine decisions;
  final RecommendationEngine recommendations;
  final LearningSystem learning;
  final ExecutionQueue queue;
  final ExecutionHistoryRepository history;
  final WorkflowRunner workflows;
  final ProductivityScoreService productivity;
  final AiReviewService reviews;
  final TaskBreakdownService breakdown;
  final DependencyResolver dependencies;
  final RecurrenceService recurrence;

  /// Late-bound window onto the task list (set by the app). Keeps AiCore free
  /// of any UI/provider dependency.
  List<Task> Function()? _taskSource;
  void bindTaskSource(List<Task> Function() source) => _taskSource = source;

  /// Read-only view of the bound task list (used by the platform layer, e.g.
  /// the Calendar integration's local scheduling).
  List<Task> tasksForPlatform() => _taskSource?.call() ?? const [];

  final StreamController<AiEvent> _events;

  /// Broadcast stream of everything the AI does. State layers subscribe;
  /// AI classes never touch UI state.
  Stream<AiEvent> get events => _events.stream;

  AiCore._({
    required this.registry,
    required this.pipeline,
    required this.engine,
    required this.reminders,
    required this.memory,
    required this.taskStore,
    required this.repository,
    required this.service,
    required this.notifications,
    required this.background,
    required this.orchestrator,
    required this.observer,
    required this.decisions,
    required this.recommendations,
    required this.learning,
    required this.queue,
    required this.history,
    required this.workflows,
    required this.productivity,
    required this.reviews,
    required this.breakdown,
    required this.dependencies,
    required this.recurrence,
    required StreamController<AiEvent> events,
  }) : _events = events;

  static AiCore? _instance;

  static AiCore get instance => _instance ??= AiCore._production();

  /// Replace the core (tests / future remote configurations).
  static void overrideForTesting(AiCore core) => _instance = core;

  static void reset() => _instance = null;

  /// Production wiring: real Groq brain when a key is present (with offline
  /// fallback), simulated agents, Firestore persistence keyed to the user.
  factory AiCore._production() {
    // Groq-primary → offline fallback. If no key, the composite is still
    // built but short-circuits to offline (never throws, never calls out).
    final AIRepository repository = AiEnv.hasGroqKey
        ? CompositeRepository(
            primary: GroqRepository(GroqClient(
              apiKey: AiEnv.groqApiKey,
              model: AiEnv.groqModel,
            )),
            fallback: FallbackRepository(),
          )
        : FallbackRepository();

    return AiCore.custom(
      aiRepository: repository,
      useLlmClassifier: AiEnv.hasGroqKey,
      // Real device services in production; agents open real apps, write real
      // files, and fire real notifications.
      deviceActions: const RealDeviceActions(),
      outputExporter: const RealOutputExporter(),
      notificationService: LocalNotificationService(),
      taskStore: FirestoreAiTaskStore(
          uid: () => FirebaseAuth.instance.currentUser?.uid),
      memoryRepositoryBuilder: (emit) => AiMemoryService(
        repository: FirestoreAiMemoryRepository(
            uid: () => FirebaseAuth.instance.currentUser?.uid),
        emit: emit,
      ),
      recommendationRepository: FirestoreRecommendationRepository(
          uid: () => FirebaseAuth.instance.currentUser?.uid),
      historyRepository: FirestoreExecutionHistoryRepository(
          uid: () => FirebaseAuth.instance.currentUser?.uid),
    );
  }

  /// Fully injectable factory. Every collaborator can be replaced — this is
  /// what tests (and future backend hosts) use.
  factory AiCore.custom({
    AgentRegistry? registry,
    AiTaskStore? taskStore,
    AiMemoryService Function(void Function(AiEvent))? memoryRepositoryBuilder,
    PermissionPolicy policy = const PermissionPolicy(),
    Duration agentLatency = const Duration(milliseconds: 250),
    Duration retryDelay = const Duration(seconds: 2),
    int maxRetries = 2,
    ReminderPolicy reminderPolicy = const ReminderPolicy(),
    // AI layer: inject a repository (tests pass a fake/offline one). When
    // null, an offline FallbackRepository is used — no network, no key.
    AIRepository? aiRepository,
    // When true, the understanding pipeline classifies via the LLM
    // repository (with heuristic fallback inside). When false, pure keyword.
    bool useLlmClassifier = false,
    // Phase-4 device services. Default to fakes so tests/headless runs never
    // touch the platform; production passes real implementations.
    DeviceActions? deviceActions,
    OutputExporter? outputExporter,
    NotificationService? notificationService,
    // Phase-5 persistence (default in-memory; production passes Firestore).
    RecommendationRepository? recommendationRepository,
    ExecutionHistoryRepository? historyRepository,
  }) {
    final events = StreamController<AiEvent>.broadcast();
    void emit(AiEvent e) {
      if (!events.isClosed) events.add(e);
    }

    final repository = aiRepository ?? FallbackRepository();
    final aiService = AIService(repository);

    final TaskClassifier classifier = useLlmClassifier
        ? LlmTaskClassifier(repository)
        : KeywordTaskClassifier();

    final device = deviceActions ?? FakeDeviceActions();
    final exporter = outputExporter ?? FakeOutputExporter();
    final notifier = notificationService ?? FakeNotificationService();

    // Executor agents (Phase 4) get real output generation + device access.
    final agentServices = AgentServices(
      ai: repository,
      device: device,
      exporter: exporter,
    );

    final reg = registry ??
        (AgentRegistry()
          ..registerAll([
            // Phase-4 real executors override the simulated agents for their
            // categories. The router/engine treat them identically.
            MessagingExecutionAgent(agentServices),
            EmailExecutionAgent(agentServices),
            CodingExecutionAgent(agentServices),
            ResearchExecutionAgent(agentServices),
            StudyExecutionAgent(agentServices),
            DocumentExecutionAgent(agentServices),
            PlannerExecutionAgent(agentServices,
                contextBuilder: aiService.buildContext),
            // Categories without a Phase-4 executor keep their simulated agent.
            CalendarAgent(latency: agentLatency),
            ShoppingAgent(latency: agentLatency),
            TravelAgent(latency: agentLatency),
            HealthAgent(latency: agentLatency),
            WorkoutAgent(latency: agentLatency),
          ]));

    final store = taskStore ?? InMemoryAiTaskStore();

    final memoryService = memoryRepositoryBuilder != null
        ? memoryRepositoryBuilder(emit)
        : AiMemoryService(
            repository: InMemoryAiMemoryRepository(),
            emit: emit,
          );

    final router = DefaultAgentRouter(reg);

    final pipeline = TaskUnderstandingPipeline(stages: [
      AnalysisStage(TaskAnalyzer()),
      ClassificationStage(classifier),
      IntentStage(HeuristicIntentDetector()),
      RoutingStage(router),
      PlanningStage(const DefaultExecutionPlanner()),
    ]);

    final engine = ExecutionEngine(
      registry: reg,
      policy: policy,
      store: store,
      memory: memoryService,
      emit: emit,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
    );

    final reminderEngine = ReminderEngine(
      policy: reminderPolicy,
      engine: engine,
      store: store,
      emit: emit,
    );

    // The background manager reads tasks through a late-bound source (set by
    // the app once the task provider exists), so AiCore has no UI dependency.
    late final AiCore core;
    List<Task> tasks() => core._taskSource?.call() ?? const [];

    final background = BackgroundExecutionManager(
      reminders: reminderEngine,
      notifications: notifier,
      events: events.stream,
      taskSource: tasks,
    );

    // ---- Phase 5: autonomous orchestration layer ----------------------

    final historyRepo =
        historyRepository ?? InMemoryExecutionHistoryRepository();

    final recommendationEngine = RecommendationEngine(
      repository:
          recommendationRepository ?? InMemoryRecommendationRepository(),
    );

    final learningSystem = LearningSystem(memory: memoryService);
    const decisionEngine = DecisionEngine();

    // Workflow: Assignment complete → summary → archive → notify → analytics.
    final workflowRunner = WorkflowRunner()
      ..register(Workflow(
        id: 'wf.assignment_complete',
        name: 'On task completion',
        trigger: WorkflowTrigger.taskCompleted,
        steps: [
          GenerateSummaryStep(repository,
              contextBuilder: aiService.buildContext),
          ArchiveNotesStep(),
          NotifyUserStep(notifier),
          UpdateAnalyticsStep(memoryService),
        ],
      ));

    final orchestrator = MasterOrchestrator(
      pipeline: pipeline,
      engine: engine,
      history: historyRepo,
      workflows: workflowRunner,
      ai: repository,
    );

    // The queue's runner delegates to the orchestrator (permission-gated
    // inside the engine). Auto-eligible jobs come from the observer.
    final executionQueue = ExecutionQueue(
      runner: (job) async {
        final report = await orchestrator.run(
          job.task,
          userApproved: true, // observer only enqueues Auto-permission tasks
        );
        return report.result.key == 'success';
      },
    );

    final observer = BackgroundObserver(
      decisions: decisionEngine,
      recommendations: recommendationEngine,
      notifications: notifier,
      memory: memoryService,
      hooks: ObserverHooks(
        tasks: tasks,
        persistTask: (t) => store.saveTaskAi(t),
        enqueueExecution: (t, prio) => executionQueue.enqueue(t, priority: prio),
      ),
    );

    core = AiCore._(
      registry: reg,
      pipeline: pipeline,
      engine: engine,
      reminders: reminderEngine,
      memory: memoryService,
      taskStore: store,
      repository: repository,
      service: aiService,
      notifications: notifier,
      background: background,
      orchestrator: orchestrator,
      observer: observer,
      decisions: decisionEngine,
      recommendations: recommendationEngine,
      learning: learningSystem,
      queue: executionQueue,
      history: historyRepo,
      workflows: workflowRunner,
      productivity: const ProductivityScoreService(),
      reviews: const AiReviewService(),
      breakdown: TaskBreakdownService(repository),
      dependencies: const DependencyResolver(),
      recurrence: const RecurrenceService(),
      events: events,
    );
    return core;
  }

  /// Run the understanding pipeline on a task and emit the result.
  /// Never throws — analysis is always best-effort.
  Future<AiTaskMetadata> understand(Task task) async {
    final meta = await pipeline.process(task);
    if (task.id != null) {
      _events.add(TaskAnalyzed(task.id!, meta));
    }
    return meta;
  }

  Future<void> dispose() => _events.close();
}
