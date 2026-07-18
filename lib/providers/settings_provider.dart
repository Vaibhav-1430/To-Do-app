import 'package:flutter/foundation.dart';

import '../ai/ai_core.dart';
import '../ai/model_manager.dart';
import '../core/export/data_export_service.dart';
import '../core/platform_services.dart';
import '../core/roles/role.dart';
import '../integrations/integration.dart';
import '../models/task.dart';

/// UI state for the Settings hub. Bridges [PlatformServices] (model manager,
/// integrations, export, roles, observability) into ChangeNotifier state,
/// consistent with the app's Provider setup.
class SettingsProvider with ChangeNotifier {
  List<Task> Function()? _tasks;

  PlatformServices get _platform => PlatformServices.instance;

  void bindTasks(List<Task> Function() tasks) => _tasks = tasks;

  // ---- AI model manager ----------------------------------------------

  AiProviderKind get selectedProvider => _platform.modelManager.selected;
  List<AiProviderInfo> get providers => _platform.modelManager.describe();

  /// Change the AI provider. Returns whether a restart is needed to apply it
  /// (the live repository is built at startup — honest about the limitation).
  bool selectProvider(AiProviderKind kind) {
    if (!_platform.modelManager.isAvailable(kind)) return false;
    final changed = _platform.modelManager.select(kind);
    notifyListeners();
    return changed; // true → applies on next launch
  }

  // ---- integrations ---------------------------------------------------

  Future<List<IntegrationStatus>> integrationStatuses() =>
      _platform.integrations.statuses();

  Future<IntegrationResult> connectIntegration(String id) async {
    final integration = _platform.integrations.byId(id);
    if (integration == null) {
      return const IntegrationResult.failed('Unknown integration.');
    }
    final result = await integration.connect();
    notifyListeners();
    return result;
  }

  Future<IntegrationResult> disconnectIntegration(String id) async {
    final integration = _platform.integrations.byId(id);
    if (integration == null) {
      return const IntegrationResult.failed('Unknown integration.');
    }
    final result = await integration.disconnect();
    notifyListeners();
    return result;
  }

  // ---- MCP ------------------------------------------------------------

  int get mcpServerCount => _platform.mcp.all.length;
  int get mcpAvailableCount => _platform.mcp.available.length;

  // ---- data export ----------------------------------------------------

  Future<String> exportTasks(ExportFormat format) async {
    final tasks = _tasks?.call() ?? const <Task>[];
    final result = await _platform.export.exportTasks(tasks, format);
    return result.success
        ? 'Exported to ${result.path}'
        : 'Export failed: ${result.detail}';
  }

  /// In-memory serialization preview (used by tests / share).
  String previewExport(ExportFormat format) {
    final tasks = _tasks?.call() ?? const <Task>[];
    return _platform.export.serializeTasks(tasks, format);
  }

  // ---- role -----------------------------------------------------------

  String get roleLabel => _platform.roleContext.role.label;

  // ---- privacy / account ---------------------------------------------

  /// Clear all local secrets + cache (used by sign-out / delete-account).
  Future<void> clearLocalData() async {
    await _platform.secureStore.clear();
    await _platform.taskCache.clear();
    notifyListeners();
  }

  // ---- observability snapshot (for a lightweight status row) ----------

  Map<String, int> get metricsCounters =>
      _platform.observability.metricsSnapshot()?.counters ?? const {};

  bool get aiIsLive => AiCore.instance.repository.isLive;
  String get aiProviderName => AiCore.instance.repository.providerName;
}
