import 'package:firebase_auth/firebase_auth.dart';

import '../ai/ai_core.dart';
import '../ai/execution/device/device_actions.dart';
import '../ai/execution/device/real_device_actions.dart';
import '../ai/execution/output/output_exporter.dart';
import '../ai/execution/output/real_output_exporter.dart';
import '../ai/model_manager.dart';
import '../integrations/calendar/calendar_integration.dart';
import '../integrations/drive/drive_integration.dart';
import '../integrations/gmail/gmail_integration.dart';
import '../integrations/github/github_integration.dart';
import '../integrations/integration_registry.dart';
import '../integrations/mcp/mcp_connector.dart';
import '../integrations/notion/notion_integration.dart';
import '../integrations/oauth_integration.dart';
import '../integrations/webhooks/webhook_integration.dart';
import '../models/task.dart';
import 'export/data_export_service.dart';
import 'observability/observability.dart';
import 'roles/role.dart';
import 'security/flutter_secure_store.dart';
import 'security/secure_store.dart';
import 'sync/hive_cache.dart';
import 'sync/local_cache.dart';

/// Composition root for the Phase-6 production platform layer.
///
/// Bundles observability, secure storage, external integrations, MCP, caching,
/// roles, the model manager and data export behind one injectable object —
/// exactly mirroring how [AiCore] composes the AI layer. Everything here is
/// swappable; [PlatformServices.test] wires fakes.
class PlatformServices {
  final Observability observability;
  final SecureStore secureStore;
  final IntegrationRegistry integrations;
  final McpRegistry mcp;
  final ModelManager modelManager;
  final DataExportService export;
  final LocalCache taskCache;
  final RoleContext roleContext;

  PlatformServices({
    required this.observability,
    required this.secureStore,
    required this.integrations,
    required this.mcp,
    required this.modelManager,
    required this.export,
    required this.taskCache,
    required this.roleContext,
  });

  static PlatformServices? _instance;
  static PlatformServices get instance =>
      _instance ??= PlatformServices._production();
  static void overrideForTesting(PlatformServices services) =>
      _instance = services;
  static void reset() => _instance = null;

  /// Production wiring: real secure store, real device/exporter for the
  /// integrations, Hive-backed task cache, all five integrations + MCP.
  factory PlatformServices._production() {
    final obs = Observability.defaults();
    final secure = FlutterSecureStore();
    const DeviceActions device = RealDeviceActions();
    const OutputExporter exporter = RealOutputExporter();

    // Integrations reuse the already-built AI repository so GitHub/Notion can
    // generate real content, and the same device/exporter used by agents.
    final ai = AiCore.instance.repository;
    final registry = IntegrationRegistry()
      ..registerAll([
        GmailIntegration(
            device: device,
            config: const OAuthConfig(),
            secureStore: secure,
            logger: obs.logger),
        CalendarIntegration(
            device: device,
            tasks: () => AiCore.instance.tasksForPlatform(),
            config: const OAuthConfig(),
            secureStore: secure,
            logger: obs.logger),
        DriveIntegration(
            exporter: exporter,
            config: const OAuthConfig(),
            secureStore: secure,
            logger: obs.logger),
        GithubIntegration(
            ai: ai,
            config: const OAuthConfig(),
            secureStore: secure,
            logger: obs.logger),
        NotionIntegration(
            ai: ai,
            config: const OAuthConfig(),
            secureStore: secure,
            logger: obs.logger),
        WebhookIntegration(),
      ]);

    final mcp = McpRegistry()..register(PlaceholderMcpConnector());

    return PlatformServices(
      observability: obs,
      secureStore: secure,
      integrations: registry,
      mcp: mcp,
      modelManager: ModelManager(),
      export: DataExportService(exporter),
      taskCache: HiveCache('tasks'),
      roleContext: RoleContext.defaultContext,
    );
  }

  /// Fully in-memory wiring for tests.
  factory PlatformServices.test({
    IntegrationRegistry? integrations,
    ModelManager? modelManager,
    List<Task> Function()? tasks,
  }) {
    final obs = Observability.silent();
    return PlatformServices(
      observability: obs,
      secureStore: InMemorySecureStore(),
      integrations: integrations ?? IntegrationRegistry(),
      mcp: McpRegistry()..register(PlaceholderMcpConnector()),
      modelManager: modelManager ?? ModelManager(),
      export: DataExportService(FakeOutputExporter()),
      taskCache: InMemoryCache('tasks'),
      roleContext: RoleContext.defaultContext,
    );
  }

  String? get uid => FirebaseAuth.instance.currentUser?.uid;
}
