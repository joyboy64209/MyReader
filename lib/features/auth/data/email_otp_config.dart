/// Public EmailJS IDs that deliver login codes. These IDs are safe to include in the app.
///
/// - Service ID: Email Services -> your email service.
/// - Template ID: Email Templates -> your code template. It uses `to_email`,
///   `passcode`, `app_name` and `minutes`.
/// - Public key: Account -> General -> API Keys.
class EmailJsConfig {
  const EmailJsConfig({this.serviceId = '', this.templateId = '', this.publicKey = ''});

  final String serviceId;
  final String templateId;
  final String publicKey;

  bool get isConfigured => serviceId.isNotEmpty && templateId.isNotEmpty && publicKey.isNotEmpty;
}

const EmailJsConfig emailJsConfig = EmailJsConfig(
  serviceId: 'service_ff2adhk',
  templateId: 'template_d4htxnq',
  publicKey: '-FoMcXO5quwygPfv6',
);
