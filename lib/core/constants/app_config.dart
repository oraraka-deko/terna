import 'package:flutter/foundation.dart';

/// Central environment configuration for client-backend connectivity.
class AppConfig {
  /// Allows build-time injection via `--dart-define=API_BASE_URL=...`
  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://master-backend.esil.click',
  );

  /// Allows build-time injection via `--dart-define=WS_BASE_URL=...`
  static const String _envWsBaseUrl = String.fromEnvironment(
    'WS_BASE_URL',
    defaultValue: 'wss://master-backend.esil.click/ws',
  );

  /// Default production backend address
  static const String defaultProductionBackend = 'master-backend.esil.click';

  /// Base HTTP API URL
  static String get apiBaseUrl {
    String url;
    if (_envApiBaseUrl.isNotEmpty) {
      url = _envApiBaseUrl;
    } else if (kIsWeb) {
      final host = Uri.base.host;
      if (host.isNotEmpty && host != 'localhost' && host != '127.0.0.1') {
        url = 'https://$defaultProductionBackend';
      } else {
        url = 'http://127.0.0.1:8080';
      }
    } else {
      url = 'http://127.0.0.1:8080';
    }
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// Base WebSocket URL
  static String get wsBaseUrl {
    String url;
    if (_envWsBaseUrl.isNotEmpty) {
      url = _envWsBaseUrl;
    } else if (kIsWeb) {
      final host = Uri.base.host;
      if (host.isNotEmpty && host != 'localhost' && host != '127.0.0.1') {
        url = 'wss://$defaultProductionBackend/ws';
      } else {
        url = 'ws://127.0.0.1:8080/ws';
      }
    } else {
      url = 'ws://127.0.0.1:8080/ws';
    }
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}
