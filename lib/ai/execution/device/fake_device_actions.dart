import 'device_actions.dart';

/// Records device-action calls without touching the platform — used in tests.
class FakeDeviceActions implements DeviceActions {
  final List<String> calls = [];
  bool succeed;

  FakeDeviceActions({this.succeed = true});

  LaunchResult _record(String call) {
    calls.add(call);
    return succeed
        ? const LaunchResult.ok()
        : const LaunchResult.failed('fake failure');
  }

  @override
  Future<LaunchResult> openMessaging({String? phone, required String message}) async =>
      _record('messaging:$phone:$message');

  @override
  Future<LaunchResult> openSms({String? phone, required String body}) async =>
      _record('sms:$phone:$body');

  @override
  Future<LaunchResult> openEmail({
    String? to,
    required String subject,
    required String body,
  }) async =>
      _record('email:$to:$subject');

  @override
  Future<LaunchResult> openUrl(String url) async => _record('url:$url');
}
