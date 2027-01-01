import 'dart:convert';
import 'dart:io';

/// Small WebDAV client (PUT, GET, HEAD, MKCOL) with Basic authentication.
/// Works with Nextcloud, ownCloud, Apache, nginx and similar WebDAV servers.
class WebDavClient {
  WebDavClient({
    required String baseUrl,
    required this.username,
    required this.password,
    HttpClient? client,
  })  : _base = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
        _client = client ?? HttpClient();

  final String _base;
  final String username;
  final String password;
  final HttpClient _client;

  Uri _uri(String path) => Uri.parse('$_base${path.replaceFirst(RegExp(r'^/+'), '')}');

  String get _auth => 'Basic ${base64Encode(utf8.encode('$username:$password'))}';

  Future<void> ensureCollection(String path) async {
    final int code = await _status('MKCOL', path);
    if (!const <int>[200, 201, 301, 405, 409].contains(code)) {
      throw HttpException('Could not create remote folder "$path" (HTTP $code).');
    }
  }

  Future<bool> exists(String path) async {
    final int code = await _status('HEAD', path);
    return code >= 200 && code < 300;
  }

  Future<List<int>?> get(String path) async {
    final HttpClientRequest request = await _open('GET', path);
    final HttpClientResponse response = await request.close();
    if (response.statusCode == 404) {
      await response.drain<void>();
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.drain<void>();
      throw HttpException('Download failed (HTTP ${response.statusCode}).');
    }
    final List<int> bytes = <int>[];
    await for (final List<int> chunk in response) {
      bytes.addAll(chunk);
    }
    return bytes;
  }

  Future<void> put(String path, List<int> bytes) async {
    final HttpClientRequest request = await _open('PUT', path);
    request.headers.contentType = ContentType.binary;
    request.add(bytes);
    final HttpClientResponse response = await request.close();
    await response.drain<void>();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Upload failed (HTTP ${response.statusCode}).');
    }
  }

  void close() => _client.close(force: true);

  Future<int> _status(String method, String path) async {
    final HttpClientRequest request = await _open(method, path);
    final HttpClientResponse response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  }

  Future<HttpClientRequest> _open(String method, String path) async {
    final HttpClientRequest request = await _client.openUrl(method, _uri(path));
    request.headers.set(HttpHeaders.authorizationHeader, _auth);
    return request;
  }
}
