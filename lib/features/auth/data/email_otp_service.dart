import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/auth/data/email_otp_config.dart';

const String emailJsSendUrl = 'https://api.emailjs.com/api/v1.0/email/send';

/// Sends a one-time login code to the user's email address.
abstract class EmailOtpService {
  /// Returns null when the email was sent, or a short error text for the user.
  Future<String?> sendCode({required String email, required String code, required int minutes});
}

final emailOtpServiceProvider = Provider<EmailOtpService>((Ref ref) {
  return EmailJsOtpService(config: emailJsConfig);
});

/// Delivers login codes with EmailJS using the public IDs in [config].
class EmailJsOtpService implements EmailOtpService {
  EmailJsOtpService({this.config = const EmailJsConfig(), HttpClient? client})
    : _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 10));

  final EmailJsConfig config;
  final HttpClient _client;

  @override
  Future<String?> sendCode({required String email, required String code, required int minutes}) async {
    if (!config.isConfigured) return 'Email sign-in is not set up in this build.';
    final Map<String, dynamic> payload = emailJsPayload(config: config, email: email, code: code, minutes: minutes);
    try {
      final HttpClientResponse response = await _post(payload);
      final String body = await response.transform(utf8.decoder).join();
      if (response.statusCode == HttpStatus.ok) return null;
      return emailJsError(response.statusCode, body);
    } on SocketException {
      return 'Could not send the email. Check your internet connection and try again.';
    } on TimeoutException {
      return 'The email service did not answer. Try again in a moment.';
    } catch (_) {
      return 'Could not send the email. Try again later.';
    }
  }

  Future<HttpClientResponse> _post(Map<String, dynamic> payload) async {
    final HttpClientRequest request = await _client.postUrl(Uri.parse(emailJsSendUrl)).timeout(const Duration(seconds: 12));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(payload));
    return request.close().timeout(const Duration(seconds: 15));
  }
}

/// Builds the EmailJS send request body.
Map<String, dynamic> emailJsPayload({
  required EmailJsConfig config,
  required String email,
  required String code,
  required int minutes,
}) {
  return <String, dynamic>{
    'service_id': config.serviceId,
    'template_id': config.templateId,
    'user_id': config.publicKey,
    'template_params': <String, String>{
      'to_email': email,
      'passcode': code,
      'app_name': 'MyReader',
      'minutes': '$minutes',
    },
  };
}

/// Turns a failed EmailJS response into a short message for the user.
String emailJsError(int statusCode, String body) {
  if (statusCode == HttpStatus.tooManyRequests) return 'Too many emails were sent. Wait a minute and try again.';
  if (statusCode == HttpStatus.badRequest) {
    return 'The email service rejected the request. Check the email address and try again.';
  }
  return 'The email service could not send the code. Try again later.';
}
