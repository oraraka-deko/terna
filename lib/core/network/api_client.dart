import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:terna/core/constants/app_config.dart';
import 'package:terna/core/network/network_log.dart';
import 'package:terna/core/network/telegram_provider.dart';

/// Centralized API client enforcing Telegram initData cryptographic headers.
class ApiClient {
  final String baseUrl;
  final http.Client _client;

  ApiClient({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
        _client = client ?? http.Client();

  /// Retrieves raw initData query string from Telegram WebApp
  String get _rawInitData {
    return telegramBridge.initData;
  }

  /// Builds standard headers including the security credential header
  Map<String, String> _buildHeaders([Map<String, String>? extraHeaders]) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final rawInit = _rawInitData;
    if (rawInit.isNotEmpty) {
      headers['X-Telegram-Init-Data'] = rawInit;
      headers['Authorization'] = 'tma $rawInit';
    }
    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }
    return headers;
  }

  Uri _buildUri(String path) {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$cleanBase$cleanPath');
  }

  Future<http.Response> get(String path, {Map<String, String>? headers}) async {
    final uri = _buildUri(path);
    NetworkLog.write('ApiClient', 'GET $uri');
    try {
      final response = await _client.get(uri, headers: _buildHeaders(headers));
      NetworkLog.write(
        'ApiClient',
        'GET ${uri.path} -> ${response.statusCode} (${response.body.length} bytes): ${response.body}',
      );
      return response;
    } catch (error) {
      NetworkLog.write('ApiClient', 'GET ${uri.path} failed: $error');
      rethrow;
    }
  }

  Future<http.Response> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path);
    final encodedBody = body != null ? jsonEncode(body) : null;
    NetworkLog.write('ApiClient', 'POST $uri: $encodedBody');
    try {
      final response = await _client.post(
        uri,
        headers: _buildHeaders(headers),
        body: encodedBody,
      );
      NetworkLog.write(
        'ApiClient',
        'POST ${uri.path} -> ${response.statusCode}: ${response.body}',
      );
      return response;
    } catch (error) {
      NetworkLog.write('ApiClient', 'POST ${uri.path} failed: $error');
      rethrow;
    }
  }

  void close() {
    _client.close();
  }
}
