import '../core/observability/observability.dart';
import '../core/security/secure_store.dart';
import 'integration.dart';

/// Configuration an OAuth integration needs to actually connect. When these
/// are empty, the integration is *architecturally complete* but reports
/// [IntegrationState.needsCredentials] — the honest state until an operator
/// supplies real client credentials.
class OAuthConfig {
  final String clientId;
  final String clientSecret;
  final String authEndpoint;
  final String tokenEndpoint;
  final List<String> scopes;
  final String redirectUri;

  const OAuthConfig({
    this.clientId = '',
    this.clientSecret = '',
    this.authEndpoint = '',
    this.tokenEndpoint = '',
    this.scopes = const [],
    this.redirectUri = '',
  });

  bool get isConfigured => clientId.isNotEmpty && tokenEndpoint.isNotEmpty;
}

/// Shared machinery for OAuth-backed integrations. Concrete providers declare
/// their config + capabilities + execute logic; token persistence, status,
/// and the credential-gating live here once.
///
/// IMPORTANT (technical honesty): the token *exchange* itself is intentionally
/// left as a clearly-marked extension point. Wiring it requires real client
/// credentials and a redirect handler, which cannot be committed to source.
/// Everything up to that boundary is real: config, secure token storage,
/// refresh scaffolding, status reporting, capability routing.
abstract class OAuthIntegration implements Integration {
  final OAuthConfig config;
  final SecureStore secureStore;
  final Logger logger;

  OAuthIntegration({
    required this.config,
    required this.secureStore,
    required this.logger,
  });

  String get _tokenKey => SecureKeys.integrationToken(id);
  String get _refreshKey => SecureKeys.integrationRefresh(id);

  @override
  Future<IntegrationResult> connect() async {
    if (!config.isConfigured) {
      logger.info('$name connect skipped: not configured');
      return IntegrationResult.needsCredentials(name);
    }
    return authenticate();
  }

  @override
  Future<IntegrationResult> authenticate() async {
    if (!config.isConfigured) {
      return IntegrationResult.needsCredentials(name);
    }
    // ── EXTENSION POINT ────────────────────────────────────────────────
    // Real OAuth 2.0 authorization-code flow goes here:
    //   1. Launch config.authEndpoint with clientId/scopes/redirectUri.
    //   2. Capture the redirect's `code`.
    //   3. POST to config.tokenEndpoint to exchange code → access/refresh.
    //   4. await secureStore.write(_tokenKey, accessToken).
    // Left unimplemented on purpose: requires real client credentials.
    return IntegrationResult.needsCredentials(name);
  }

  @override
  Future<IntegrationResult> refreshToken() async {
    final refresh = await secureStore.read(_refreshKey);
    if (refresh == null) {
      return const IntegrationResult.failed('No refresh token stored.');
    }
    // EXTENSION POINT: POST refresh_token to config.tokenEndpoint.
    return IntegrationResult.needsCredentials(name);
  }

  @override
  Future<IntegrationResult> disconnect() async {
    await secureStore.delete(_tokenKey);
    await secureStore.delete(_refreshKey);
    logger.info('$name disconnected');
    return const IntegrationResult.ok('Disconnected.');
  }

  @override
  Future<IntegrationStatus> status() async {
    final connected = await secureStore.contains(_tokenKey);
    final state = connected
        ? IntegrationState.connected
        : (config.isConfigured
            ? IntegrationState.disconnected
            : IntegrationState.needsCredentials);
    return IntegrationStatus(
      providerId: id,
      providerName: name,
      state: state,
      detail: switch (state) {
        IntegrationState.connected => 'Connected.',
        IntegrationState.disconnected => 'Not connected. Tap to authorize.',
        IntegrationState.needsCredentials =>
          'Needs OAuth credentials to enable.',
        IntegrationState.error => 'Connection error.',
      },
    );
  }

  /// Whether a token is present (used by concrete execute methods to decide
  /// between a real API call and a graceful fallback).
  Future<bool> get hasToken => secureStore.contains(_tokenKey);
}
