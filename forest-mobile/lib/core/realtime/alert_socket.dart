import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../utils/app_logger.dart';
import 'alert_event.dart';

/// Klien WebSocket tahan putus untuk `/ws/alerts` (Fase 2).
///
/// - Token JWT dikirim sebagai query `?token=` (batasan handshake WebSocket).
/// - Reconnect otomatis dengan backoff 2s → 5s → 10s → 20s → 30s → 60s.
/// - Stream broadcast sehingga beberapa widget/controller bisa mendengarkan.
class AlertSocket {
  AlertSocket({required this.baseUrl, required this.tokenProvider});

  final String baseUrl;
  final Future<String?> Function() tokenProvider;

  final StreamController<AlertEvent> _events =
      StreamController<AlertEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  int _attempt = 0;
  bool _connecting = false;
  bool _disposed = false;

  Stream<AlertEvent> get events => _events.stream;

  bool get isConnected => _channel != null;

  Future<void> connect() async {
    if (_disposed || _connecting || _channel != null) return;
    _connecting = true;
    _reconnectTimer?.cancel();
    try {
      final token = await tokenProvider();
      if (token == null || token.isEmpty) {
        _scheduleReconnect();
        return;
      }
      final channel = WebSocketChannel.connect(_socketUri(token));
      _channel = channel;
      await channel.ready;
      _attempt = 0;
      _subscription = channel.stream.listen(
        _onData,
        onError: (Object error, StackTrace stackTrace) {
          AppLogger.log.w('Alert socket error: $error');
          _scheduleReconnect();
        },
        onDone: () {
          if (!_disposed) _scheduleReconnect();
        },
        cancelOnError: true,
      );
      AppLogger.log.i('Alert socket connected.');
    } catch (error) {
      AppLogger.log.w('Alert socket connect failed: $error');
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _onData(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _events.add(AlertEvent.fromEnvelope(decoded));
      }
    } catch (error) {
      AppLogger.log.w('Invalid realtime alert payload: $error');
    }
  }

  Uri _socketUri(String token) {
    final base = Uri.parse(baseUrl);
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    final path = base.path.endsWith('/')
        ? '${base.path}ws/alerts'
        : '${base.path}/ws/alerts';
    return base.replace(
      scheme: scheme,
      path: path,
      queryParameters: {'token': token},
    );
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _teardownChannel();
    const delays = [2, 5, 10, 20, 30, 60];
    final delay = Duration(
      seconds: delays[_attempt.clamp(0, delays.length - 1)],
    );
    _attempt += 1;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, connect);
  }

  void _teardownChannel() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _teardownChannel();
    _events.close();
  }
}
