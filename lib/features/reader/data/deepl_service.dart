import 'dart:convert';
import 'dart:io';

/// Calls a user-hosted proxy that holds the DeepL API key.
///
/// The app never stores a DeepL credential. The proxy receives JSON
/// `{"text": "...", "target_lang": "EN"}` and returns DeepL's JSON answer
/// (`{"translations": [{"text": "..."}]}`) or a simple `{"translatedText": "..."}`.
class DeepLService {
  const DeepLService();

  Future<String> translate({
    required String proxyUrl,
    required String text,
    String targetLang = 'EN',
  }) async {
    final HttpClient client = HttpClient();
    try {
      final Uri uri = Uri.parse(proxyUrl);
      final HttpClientRequest request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode(<String, Object>{'text': text, 'target_lang': targetLang})));
      final HttpClientResponse response = await request.close();
      final String body = await utf8.decoder.bind(response).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Translation service returned ${response.statusCode}.');
      }
      return _parse(body);
    } finally {
      client.close(force: true);
    }
  }

  String _parse(String body) {
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map) throw const FormatException('Unexpected translation response.');
    final Object? direct = decoded['translatedText'];
    if (direct is String && direct.trim().isNotEmpty) return direct;
    final Object? list = decoded['translations'];
    if (list is List && list.isNotEmpty && list.first is Map) {
      final Object? text = (list.first as Map)['text'];
      if (text is String) return text;
    }
    throw const FormatException('Unexpected translation response.');
  }
}
