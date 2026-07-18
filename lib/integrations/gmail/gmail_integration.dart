import '../../ai/execution/device/device_actions.dart';
import '../integration.dart';
import '../oauth_integration.dart';

/// Gmail integration.
///
/// Fully working today (no credentials needed): "generate draft" opens the
/// user's mail client with a prefilled draft via a `mailto:` deep link,
/// reusing the Phase-4 [DeviceActions]. Never sends silently.
///
/// Credential-gated (needs OAuth): reading labels and tracking sent status
/// require the Gmail API — structured but returning needsCredentials until an
/// operator configures OAuth.
class GmailIntegration extends OAuthIntegration {
  final DeviceActions device;

  GmailIntegration({
    required this.device,
    required super.config,
    required super.secureStore,
    required super.logger,
  });

  @override
  String get id => 'gmail';
  @override
  String get name => 'Gmail';

  @override
  List<IntegrationCapability> get capabilities => const [
        IntegrationCapability('draft', 'Generate & open draft'),
        IntegrationCapability('send', 'Send email',
            requiresConfirmation: true),
        IntegrationCapability('labels', 'Read labels'),
        IntegrationCapability('sent_status', 'Track sent status'),
      ];

  @override
  Future<IntegrationResult> execute(
      String capabilityId, Map<String, dynamic> params) async {
    switch (capabilityId) {
      case 'draft':
        // Real, works now: open the mail client with a prefilled draft.
        final result = await device.openEmail(
          to: params['to'] as String?,
          subject: params['subject'] as String? ?? '',
          body: params['body'] as String? ?? '',
        );
        return result.launched
            ? const IntegrationResult.ok('Draft opened in your mail client.')
            : IntegrationResult.failed(result.detail);

      case 'send':
        // Honest: we never send silently. Drafting + user tap is the flow.
        return const IntegrationResult.failed(
            'HoneyDo never sends email silently — use "draft" and send it '
            'yourself, or connect the Gmail API for tracked sending.');

      case 'labels':
      case 'sent_status':
        // Needs the Gmail API (OAuth).
        return IntegrationResult.needsCredentials(name);

      default:
        return IntegrationResult.failed('Unknown capability: $capabilityId');
    }
  }
}
