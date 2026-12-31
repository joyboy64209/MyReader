import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/features/auth/data/email_otp_config.dart';
import 'package:myreader/features/auth/data/email_otp_service.dart';

void _expectPayload() {
  const EmailJsConfig config = EmailJsConfig(serviceId: 'svc', templateId: 'tpl', publicKey: 'pub');
  final Map<String, dynamic> payload = emailJsPayload(config: config, email: 'reader@example.com', code: '123456', minutes: 5);
  expect(payload['service_id'], 'svc');
  expect(payload['template_id'], 'tpl');
  expect(payload['user_id'], 'pub');
  final Map<String, String> params = payload['template_params'] as Map<String, String>;
  expect(params['to_email'], 'reader@example.com');
  expect(params['passcode'], '123456');
  expect(params['app_name'], 'MyReader');
  expect(params['minutes'], '5');
}

void _expectErrors() {
  expect(emailJsError(429, ''), contains('Too many'));
  expect(emailJsError(400, ''), contains('rejected'));
  expect(emailJsError(500, ''), contains('Try again later'));
}

Future<void> _expectUnconfigured() async {
  expect(const EmailJsConfig().isConfigured, isFalse);
  const EmailJsConfig config = EmailJsConfig(serviceId: 'svc', templateId: 'tpl', publicKey: 'pub');
  expect(config.isConfigured, isTrue);
  final EmailJsOtpService service = EmailJsOtpService(config: const EmailJsConfig());
  final String? error = await service.sendCode(email: 'reader@example.com', code: '123456', minutes: 5);
  expect(error, 'Email sign-in is not set up in this build.');
}

void main() {
  test('builds an EmailJS payload with the code template values', _expectPayload);
  test('maps EmailJS failures to short messages', _expectErrors);
  test('an unconfigured service reports that email sign-in is not set up', _expectUnconfigured);
}
