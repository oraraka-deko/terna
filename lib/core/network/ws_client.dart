import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:terna/core/constants/app_config.dart';
import 'package:terna/core/network/network_log.dart';
import 'package:terna/core/network/telegram_provider.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

typedef MessageCallback = void Function(Map<String, dynamic> data);

/// Real-time bidirectional WebSocket client with Telegram initData handshake & reconnect.
class WsClient {
  final String baseWsUrl;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  bool _isConnected = false;
  bool _isDisposed = false;
  Timer? _reconnectTimer;

  final Map<String, List<MessageCallback>> _eventHandlers = {};
  final List<VoidCallback> _onConnectListeners = [];
  final List<VoidCallback> _onDisconnectListeners = [];

  WsClient({String? baseWsUrl}) : baseWsUrl = baseWsUrl ?? AppConfig.wsBaseUrl;

  bool get isConnected => _isConnected;

  String get _rawInitData {
    return telegramBridge.initData;
  }

  void connect() {
    if (_isDisposed || _isConnected) return;

    try {
      final rawInit = _rawInitData;
      final encodedInit = rawInit.isNotEmpty
          ? Uri.encodeComponent(rawInit)
          : '';
      final url = encodedInit.isNotEmpty
          ? '$baseWsUrl?auth=$encodedInit'
          : baseWsUrl;
      final uri = Uri.parse(url);

      NetworkLog.write('WsClient', 'Connecting to $uri');
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: true,
      );

      _isConnected = true;
      NetworkLog.write('WsClient', 'Connection initiated successfully');
      for (final listener in _onConnectListeners) {
        listener();
      }
    } catch (error) {
      NetworkLog.write('WsClient', 'Connection failed: $error');
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic message) {
    try {
      final Map<String, dynamic> data = jsonDecode(message.toString());
      final eventType =
          data['type']?.toString() ?? data['action']?.toString() ?? 'message';
      NetworkLog.write('WsClient', 'Received event: $eventType -> $message');

      final handlers = _eventHandlers[eventType];
      if (handlers != null) {
        for (final handler in handlers) {
          handler(data);
        }
      }

      // Also notify wildcard listeners
      final wildcardHandlers = _eventHandlers['*'];
      if (wildcardHandlers != null) {
        for (final handler in wildcardHandlers) {
          handler(data);
        }
      }
    } catch (error) {
      NetworkLog.write(
        'WsClient',
        'Message processing failed (${error.runtimeType})',
      );
    }
  }

  void _onError(dynamic error) {
    NetworkLog.write('WsClient', 'Stream error (${error.runtimeType})');
    _handleDisconnect();
  }

  void _onDone() {
    NetworkLog.write('WsClient', 'Stream closed');
    _handleDisconnect();
  }

  void _handleDisconnect() {
    _isConnected = false;
    _subscription?.cancel();
    _subscription = null;
    _channel = null;

    for (final listener in _onDisconnectListeners) {
      listener();
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_isDisposed || _reconnectTimer?.isActive == true) return;
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (!_isDisposed && !_isConnected) {
        connect();
      }
    });
  }

  void send(Map<String, dynamic> payload) {
    if (_channel != null && _isConnected) {
      final eventType =
          payload['type']?.toString() ??
          payload['action']?.toString() ??
          'message';
      NetworkLog.write('WsClient', 'Sending event: $eventType');
      _channel!.sink.add(jsonEncode(payload));
    } else {
      NetworkLog.write('WsClient', 'Cannot send; channel is not connected');
    }
  }

  void on(String eventType, MessageCallback callback) {
    _eventHandlers.putIfAbsent(eventType, () => []).add(callback);
  }

  void off(String eventType, [MessageCallback? callback]) {
    if (callback == null) {
      _eventHandlers.remove(eventType);
    } else {
      _eventHandlers[eventType]?.remove(callback);
    }
  }

  void addConnectListener(VoidCallback listener) =>
      _onConnectListeners.add(listener);
  void addDisconnectListener(VoidCallback listener) =>
      _onDisconnectListeners.add(listener);

  void dispose() {
    _isDisposed = true;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    _eventHandlers.clear();
    _onConnectListeners.clear();
    _onDisconnectListeners.clear();
  }
}
