/// Abstraction over real device actions (deep links to messaging/email/etc).
///
/// Agents depend on this interface, never on url_launcher directly, so the
/// whole execution stack stays unit-testable with a [FakeDeviceActions] and
/// the real implementation is swapped in at the composition root.
///
/// Platform reality: Flutter cannot silently send a WhatsApp message or an
/// email. The legitimate workflow is to prepare the content and open the
/// relevant app with it prefilled, then let the user confirm. That is exactly
/// what these methods do.
library;

/// Result of attempting to open an external app / deep link.
class LaunchResult {
  final bool launched;
  final String detail;
  const LaunchResult(this.launched, this.detail);

  const LaunchResult.ok([this.detail = 'Opened']) : launched = true;
  const LaunchResult.failed(this.detail) : launched = false;
}

abstract class DeviceActions {
  /// Open a messaging app with [message] prefilled. If [phone] is provided,
  /// targets that contact (e.g. `wa.me/<phone>`); otherwise opens a chooser.
  Future<LaunchResult> openMessaging({String? phone, required String message});

  /// Open SMS composer with an optional recipient and body.
  Future<LaunchResult> openSms({String? phone, required String body});

  /// Open the default mail client with a draft (mailto:).
  Future<LaunchResult> openEmail({
    String? to,
    required String subject,
    required String body,
  });

  /// Open an arbitrary URL (e.g. a research source).
  Future<LaunchResult> openUrl(String url);
}
