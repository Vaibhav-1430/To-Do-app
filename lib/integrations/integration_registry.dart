import 'integration.dart';

/// Central registry of available integrations. New providers plug in here and
/// are immediately discoverable by the Settings UI and the orchestrator —
/// nothing else changes (open/closed principle).
class IntegrationRegistry {
  final Map<String, Integration> _byId = {};

  void register(Integration integration) => _byId[integration.id] = integration;
  void registerAll(Iterable<Integration> items) => items.forEach(register);

  Integration? byId(String id) => _byId[id];
  List<Integration> get all => List.unmodifiable(_byId.values);

  /// Status for every registered integration (for the status panel).
  Future<List<IntegrationStatus>> statuses() async {
    final result = <IntegrationStatus>[];
    for (final i in _byId.values) {
      result.add(await i.status());
    }
    return result;
  }
}
