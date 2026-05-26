import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';

enum ChatState { idle, loading, connected, reconnecting, error }

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService;

  ChatProvider({ChatService? chatService})
    : _chatService = chatService ?? ChatService();

  int? _currentEventoId;
  List<ChatMessage> _messages = [];
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _error;
  ChatState _state = ChatState.idle;
  bool _canModerate = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;

  final Map<int, String> _typingUsers = {};
  final Map<int, int> _unreadCounts = {};

  bool _disposed = false;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _state == ChatState.loading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;
  int? get currentEventoId => _currentEventoId;
  Map<int, String> get typingUsers => _typingUsers;
  Map<int, int> get unreadCounts => _unreadCounts;
  ChatState get state => _state;
  bool get canModerate => _canModerate;

  @override
  void dispose() {
    _disposed = true;
    _chatService.closeConnection();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ── Unread Counts ──────────────────────────────────────────────────

  Future<void> loadUnreadCount(int eventoId) async {
    try {
      final count = await _chatService.getUnreadCount(eventoId);
      _unreadCounts[eventoId] = count;
      _notify();
    } catch (e) {
      debugPrint('Error loading unread count for $eventoId: $e');
    }
  }

  void updateUnreadCount(int eventoId, int count) {
    _unreadCounts[eventoId] = count;
    _notify();
  }

  void incrementUnreadCount(int eventoId) {
    _unreadCounts[eventoId] = (_unreadCounts[eventoId] ?? 0) + 1;
    _notify();
  }

  // ── Chat Session ───────────────────────────────────────────────────

  Future<void> enterChat(int eventoId) async {
    if (_currentEventoId == eventoId && _state == ChatState.connected) return;

    await _chatService.closeConnection();

    _currentEventoId = eventoId;
    _messages = [];
    _state = ChatState.loading;
    _error = null;
    _typingUsers.clear();
    _notify();

    try {
      final history = await _chatService.getChatHistory(eventoId);
      _messages = history.messages;
      _hasMore = history.hasMore;
      _canModerate = history.canModerate;

      await _chatService.connectWebSocket(
        eventoId: eventoId,
        onMessage: _handleWebSocketMessage,
        onError: (e) => debugPrint('WebSocket error: $e'),
        onDone: _onWebSocketDone,
      );

      _chatService.sendReadUpdate();
      _unreadCounts[eventoId] = 0;
      _state = ChatState.connected;
      // Reset the reconnect counter only after the connection has been stable
      // for a few seconds. Resetting immediately on handshake success caused
      // an infinite loop: if the server closes right after accepting, onDone
      // fires, the counter was already 0, and the cycle repeats forever.
      Future.delayed(const Duration(seconds: 5), () {
        if (!_disposed &&
            _state == ChatState.connected &&
            _currentEventoId == eventoId) {
          _reconnectAttempts = 0;
        }
      });
    } catch (e) {
      final errorStr = e.toString();
      if (errorStr.contains('403')) {
        _error =
            'Para acceder al chat, primero debes confirmar tu asistencia al evento.';
      } else if (errorStr.contains('404')) {
        _error = 'Este evento no tiene un chat habilitado.';
      } else {
        _error = 'No se pudo conectar al chat. Inténtalo de nuevo.';
      }
      _state = ChatState.error;
    } finally {
      _notify();
    }
  }

  void _onWebSocketDone() {
    _chatService.onConnectionClosed();
    if (_currentEventoId == null) return;
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _state = ChatState.error;
      _error = 'Conexión perdida. Comprueba tu red.';
      _notify();
      return;
    }
    _state = ChatState.reconnecting;
    _notify();
    final delay = Duration(seconds: 1 << _reconnectAttempts);
    _reconnectAttempts++;
    Future.delayed(delay, () {
      if (_currentEventoId != null && _state == ChatState.reconnecting) {
        final id = _currentEventoId!;
        _currentEventoId = null;
        enterChat(id);
      }
    });
  }

  void retryConnection(int eventoId) {
    _reconnectAttempts = 0;
    _state = ChatState.idle;
    _currentEventoId = null;
    enterChat(eventoId);
  }

  Future<void> leaveChat() async {
    _currentEventoId = null;
    await _chatService.closeConnection();
    _messages = [];
    _typingUsers.clear();
    _state = ChatState.idle;
    _notify();
  }

  Future<void> loadMoreMessages() async {
    if (_isLoadingMore ||
        !_hasMore ||
        _currentEventoId == null ||
        _messages.isEmpty) {
      return;
    }

    _isLoadingMore = true;
    _notify();

    try {
      final oldestId = _messages.first.id;
      final history = await _chatService.getChatHistory(
        _currentEventoId!,
        before: oldestId,
      );
      _messages.insertAll(0, history.messages);
      _hasMore = history.hasMore;
    } catch (e) {
      debugPrint('Error loading more messages: $e');
    } finally {
      _isLoadingMore = false;
      _notify();
    }
  }

  void sendMessage(String content) {
    if (content.trim().isEmpty) return;
    if (_state != ChatState.connected) return;
    _chatService.sendMessage(content.trim());
  }

  void sendTypingIndicator(bool isTyping) {
    _chatService.sendTypingIndicator(isTyping);
  }

  Future<void> reportMessage(
    int messageId,
    String reason, {
    String? details,
  }) async {
    await _chatService.reportMessage(messageId, reason, details);
  }

  Future<void> deleteMessage(int messageId) async {
    await _chatService.deleteMessage(messageId);
  }

  @visibleForTesting
  void simulateWsMessage(dynamic data) => _handleWebSocketMessage(data);

  void _handleWebSocketMessage(dynamic data) {
    final type = data['type'];
    switch (type) {
      case 'history':
        if (data['messages'] != null) {
          final List<dynamic> msgs = data['messages'];
          _messages = msgs.map((m) => ChatMessage.fromJson(m)).toList();
          _reconnectAttempts = 0;
          _notify();
        }
        break;
      case 'message':
        final newMessage = ChatMessage.fromJson(data['data']);
        if (!_messages.any((m) => m.id == newMessage.id)) {
          _messages.add(newMessage);
          _notify();
        }
        break;
      case 'typing':
        final int userId = data['user_id'];
        final String username = data['username'];
        final bool isTyping = data['is_typing'];
        if (isTyping) {
          _typingUsers[userId] = username;
        } else {
          _typingUsers.remove(userId);
        }
        _notify();
        break;
      case 'message_deleted':
        final int messageId = data['message_id'];
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(isDeleted: true);
          _notify();
        }
        break;
      case 'error':
        _error = data['message'];
        _notify();
        break;
    }
  }
}
