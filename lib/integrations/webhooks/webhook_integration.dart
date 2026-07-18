import 'dart:convert';

import 'package:http/http.dart' as http;

import '../integration.dart';

/// Outbound webhook integration — fully working with no OAuth: the user
/// configures a URL, and HoneyDo can POST JSON events to it (e.g. "task
/// completed"). This is the generic extension point for Zapier/Make/custom
/// automations. The URL is a plain setting (not a secret), stored by the
/// caller and passed in [connect].
class WebhookIntegration implements Integration {
  final http.Client _http;
  String? _url;

  WebhookIntegration({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  @override
  String get id => 'webhooks';
  @override
  String get name => 'Webhooks';

  @override
  List<IntegrationCapability> get capabilities => const [
        IntegrationCapability('post_event', 'Send event to URL'),
      ];

  @override
  Future<IntegrationResult> connect() async =>
      const IntegrationResult.ok('Set a webhook URL to begin.');

  /// Configure the destination URL (called by settings).
  void setUrl(String? url) => _url = url;

  @override
  Future<IntegrationResult> authenticate() async =>
      const IntegrationResult.ok('Webhooks use a plain URL — no auth.');

  @override
  Future<IntegrationResult> refreshToken() async =>
      const IntegrationResult.ok('No token to refresh.');

  @override
  Future<IntegrationResult> disconnect() async {
    _url = null;
    return const IntegrationResult.ok('Webhook cleared.');
  }

  @override
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params) async {
    if (capabilityId != 'post_event') {
      return IntegrationResult.failed('Unknown capability: $capabilityId');
    }
    final url = _url;
    if (url == null || url.isEmpty) {
      return const IntegrationResult.failed('No webhook URL configured.');
    }
    try {
      final res = await _http
          .post(Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(params))
          .timeout(const Duration(seconds: 10));
      return res.statusCode >= 200 && res.statusCode < 300
          ? IntegrationResult.ok('Event delivered (${res.statusCode}).')
          : IntegrationResult.failed('Webhook returned ${res.statusCode}.');
    } catch (e) {
      return IntegrationResult.failed('Delivery failed: ${e.runtimeType}');
    }
  }

  @override
  Future<IntegrationStatus> status() async => IntegrationStatus(
        providerId: id,
        providerName: name,
        state: (_url != null && _url!.isNotEmpty)
            ? IntegrationState.connected
            : IntegrationState.disconnected,
        detail: (_url != null && _url!.isNotEmpty)
            ? 'Posting to configured URL.'
            : 'No URL set.',
      );
}
