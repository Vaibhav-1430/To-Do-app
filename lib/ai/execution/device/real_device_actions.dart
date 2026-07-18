import 'package:url_launcher/url_launcher.dart';

import 'device_actions.dart';

/// Real [DeviceActions] backed by url_launcher. Opens the relevant native app
/// with content prefilled — the closest legitimate workflow to "sending" that
/// platform sandboxing allows.
class RealDeviceActions implements DeviceActions {
  const RealDeviceActions();

  @override
  Future<LaunchResult> openMessaging({
    String? phone,
    required String message,
  }) async {
    final encoded = Uri.encodeComponent(message);
    // WhatsApp deep link — with a number if we have one, else the chooser.
    final digits = phone == null ? '' : phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse(
        'https://wa.me/${digits.isEmpty ? '' : digits}?text=$encoded');
    return _launch(uri, 'messaging app');
  }

  @override
  Future<LaunchResult> openSms({String? phone, required String body}) async {
    final uri = Uri(
      scheme: 'sms',
      path: phone ?? '',
      queryParameters: {'body': body},
    );
    return _launch(uri, 'SMS composer');
  }

  @override
  Future<LaunchResult> openEmail({
    String? to,
    required String subject,
    required String body,
  }) async {
    // Build mailto: manually so subject/body encode correctly across clients.
    final query = 'subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}';
    final uri = Uri.parse('mailto:${to ?? ''}?$query');
    return _launch(uri, 'email client');
  }

  @override
  Future<LaunchResult> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return const LaunchResult.failed('Invalid URL');
    return _launch(uri, 'browser');
  }

  Future<LaunchResult> _launch(Uri uri, String label) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return ok
          ? LaunchResult.ok('Opened $label')
          : LaunchResult.failed('No app available to open $label.');
    } catch (e) {
      return LaunchResult.failed('Could not open $label: ${e.runtimeType}');
    }
  }
}
