import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/catalog/data/opds_parser.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';

/// Fetches and parses OPDS feeds over HTTP(S).
class OpdsClient {
  OpdsClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpdsFeed> fetchFeed(String url) async {
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) throw const CatalogException('The catalog address is not valid.');
    try {
      final http.Response response = await _client.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CatalogException('The catalog server answered with error ${response.statusCode}.');
      }
      return OpdsParser.parse(response.body, url);
    } on SocketException {
      throw const CatalogException('You are offline, or the catalog server cannot be reached.');
    } on TimeoutException {
      throw const CatalogException('The catalog server took too long to answer.');
    } on http.ClientException {
      throw const CatalogException('You are offline, or the catalog server cannot be reached.');
    } on FormatException {
      throw const CatalogException('The catalog did not send a valid OPDS feed.');
    }
  }

  void close() => _client.close();
}
