import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/chat_model.dart';
import 'api_service.dart';

class ChatService {
  final ApiService _apiService;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  ChatService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  bool get isConnected => _channel != null;

  // REST API: Get message history
  Future<ChatHistoryResponse> getChatHistory(
    int eventoId, {
    int? before,
    int limit = 50,
  }) async {
    String endpoint = '/chat/$eventoId/messages/?limit=$limit';
    if (before != null) {
      endpoint += '&before=$before';
    }

    final response = await _apiService.get(endpoint, requiresAuth: true);

    if (response.statusCode == 200) {
      return ChatHistoryResponse.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } else {
      throw Exception('Error loading chat history: ${response.statusCode}');
    }
  }

  // REST API: Get unread count
  Future<int> getUnreadCount(int eventoId) async {
    final response = await _apiService.get(
      '/chat/$eventoId/unread-count/',
      requiresAuth: true,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['count'] ?? 0;
    } else {
      throw Exception('Error loading unread count');
    }
  }

  // REST API: Report message
  Future<void> reportMessage(
    int messageId,
    String reason,
    String? details,
  ) async {
    final response = await _apiService.post(
      '/chat/messages/$messageId/report/',
      {'reason': reason, 'details': details ?? ''},
      requiresAuth: true,
    );

    if (response.statusCode != 201) {
      throw Exception('Error reporting message: ${response.statusCode}');
    }
  }

  // REST API: Delete message (moderators)
  Future<void> deleteMessage(int messageId) async {
    final response = await _apiService.delete(
      '/chat/messages/$messageId/',
      requiresAuth: true,
    );

    if (response.statusCode != 200) {
      throw Exception('Error deleting message: ${response.statusCode}');
    }
  }

  // WebSocket: Connect
  Future<void> connectWebSocket({
    required int eventoId,
    required Function(dynamic) onMessage,
    required Function(dynamic) onError,
    required Function() onDone,
  }) async {
    final token = await _apiService.getToken();
    if (token == null) throw Exception('No authentication token found');

    // Derive WS URL from API base URL
    // http://192.168.1.101:8001/api -> ws://192.168.1.101:8001/ws/chat/
    String baseUrl = ApiService.baseUrl;
    String wsBaseUrl = baseUrl
        .replaceFirst('http', 'ws')
        .replaceFirst('/api', '/ws/chat');

    final wsUrl = '$wsBaseUrl/$eventoId/?token=$token';

    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _subscription = _channel!.stream.listen(
        (message) {
          final data = jsonDecode(message);
          onMessage(data);
        },
        onError: onError,
        onDone: onDone,
      );
    } catch (e) {
      onError(e);
    }
  }

  // WebSocket: Send message
  void sendMessage(String content) {
    if (_channel == null) return;
    try {
      _channel!.sink.add(jsonEncode({'type': 'message', 'content': content}));
    } catch (_) {
      onConnectionClosed();
    }
  }

  // WebSocket: Send typing indicator
  void sendTypingIndicator(bool isTyping) {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode({'type': 'typing', 'is_typing': isTyping}));
  }

  // WebSocket: Send read update
  void sendReadUpdate() {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode({'type': 'read'}));
  }

  // WebSocket: Close connection
  Future<void> closeConnection() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _subscription = null;
  }

  void onConnectionClosed() {
    _subscription?.cancel();
    _channel = null;
    _subscription = null;
  }
}
