import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:myreader/features/community/data/chat_config.dart';

/// WebSocket connection for live chat events. It reconnects only when asked.
class ChatSocket {
  ChatSocket(this.token);

  final String token;
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  final StreamController<Map<String, dynamic>> _events = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _events.stream;

  bool get connected => _socket != null;

  Future<void> connect() async {
    close();
    try {
      final WebSocket socket = await WebSocket.connect(chatSocketUrl(token)).timeout(const Duration(seconds: 15));
      _socket = socket;
      _emit('connected');
      _subscription = socket.listen(_onData, onDone: _onClosed, onError: (Object _) => _onClosed());
    } catch (_) {
      _emit('disconnected');
    }
  }

  void subscribe(String channelId) => _send(<String, dynamic>{'type': 'subscribe', 'channelId': channelId});

  void close() {
    _subscription?.cancel();
    _subscription = null;
    _socket?.close();
    _socket = null;
  }

  void dispose() {
    close();
    _events.close();
  }

  void _onData(Object? raw) {
    if (raw is! String) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final Map<String, dynamic> event = Map<String, dynamic>.from(decoded);
      if (event['type'] == 'message' || event['type'] == 'ready') _events.add(event);
    } catch (_) {
      // Ignore malformed server frames.
    }
  }

  void _onClosed() {
    _socket = null;
    _emit('disconnected');
  }

  void _send(Map<String, dynamic> payload) {
    final WebSocket? socket = _socket;
    if (socket == null) return;
    socket.add(jsonEncode(payload));
  }

  void _emit(String type) {
    if (!_events.isClosed) _events.add(<String, dynamic>{'type': type});
  }
}
