/// The modular external-integration contract.
///
/// Every integration (Gmail, Calendar, Drive, GitHub, Notion, MCP, webhooks)
/// implements this same interface, so the UI and orchestrator treat them
/// uniformly and any one is replaceable. No integration-specific logic leaks
/// into the UI — screens talk to [Integration] / [IntegrationRegistry] only.
library;

/// Connection lifecycle state of an integration.
enum IntegrationState {
  /// Never connected.
  disconnected,

  /// Connected and ready.
  connected,

  /// Requires credentials/OAuth the app doesn't have configured yet.
  needsCredentials,

  /// A transient error (network/token) — retry may recover.
  error,
}

/// A capability an integration exposes (drives what the UI offers).
class IntegrationCapability {
  final String id;
  final String label;

  /// True when this capability performs a real-world side effect that must be
  /// user-confirmed (e.g. send email, push commit).
  final bool requiresConfirmation;

  const IntegrationCapability(this.id, this.label,
      {this.requiresConfirmation = false});
}

/// Snapshot of an integration's state for the UI/status panel.
class IntegrationStatus {
  final String providerId;
  final String providerName;
  final IntegrationState state;
  final String detail;
  final DateTime? connectedAt;
  final DateTime? tokenExpiresAt;

  const IntegrationStatus({
    required this.providerId,
    required this.providerName,
    required this.state,
    required this.detail,
    this.connectedAt,
    this.tokenExpiresAt,
  });

  bool get isConnected => state == IntegrationState.connected;
}

/// Result of an integration action.
class IntegrationResult {
  final bool success;
  final String message;
  final Map<String, dynamic> data;

  const IntegrationResult(this.success, this.message, {this.data = const {}});
  const IntegrationResult.ok(this.message, {this.data = const {}})
      : success = true;
  const IntegrationResult.failed(this.message)
      : success = false,
        data = const {};

  /// The honest "not wired up yet" result for credential-gated actions.
  const IntegrationResult.needsCredentials(String provider)
      : success = false,
        message = '$provider requires credentials/authorization. '
            'Configure OAuth to enable this action.',
        data = const {};
}

/// The uniform integration interface (the brief's six methods, plus the
/// capability/execute surface the orchestrator uses).
abstract class Integration {
  String get id; // e.g. "gmail"
  String get name; // e.g. "Gmail"
  List<IntegrationCapability> get capabilities;

  /// Begin the connection flow (may kick off OAuth).
  Future<IntegrationResult> connect();

  /// Tear down the connection and forget tokens.
  Future<IntegrationResult> disconnect();

  /// Perform (or resume) authentication. Separate from [connect] so the flow
  /// can be re-driven on token expiry.
  Future<IntegrationResult> authenticate();

  /// Refresh an expired access token.
  Future<IntegrationResult> refreshToken();

  /// Execute a capability by [capabilityId] with [params]. Confirmation-
  /// requiring capabilities must be gated by the caller/UI.
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params);

  /// Current status (no side effects).
  Future<IntegrationStatus> status();
}
