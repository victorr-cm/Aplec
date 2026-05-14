import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService;

  ChatProvider({ChatService? chatService})
    : _chatService = chatService ?? ChatService();

  // Active Chat State
  int? _currentEventoId;
  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _error;

  // Typing indicators: user_id -> username
  final Map<int, String> _typingUsers = {};

  // Global Unread Counts: eventoId -> count
  final Map<int, int> _unreadCounts = {};

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;
  int? get currentEventoId => _currentEventoId;
  Map<int, String> get typingUsers => _typingUsers;
  Map<int, int> get unreadCounts => _unreadCounts;

  bool _disposed = false;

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
    if (_currentEventoId == eventoId) return;

    // Close previous connection if any
    await _chatService.closeConnection();

    _currentEventoId = eventoId;
    _messages = [];
    _isLoading = true;
    _error = null;
    _typingUsers.clear();
    _notify();

    try {
      // 1. Load History via REST
      final history = await _chatService.getChatHistory(eventoId);
      _messages = history.messages;
      _hasMore = history.hasMore;

      // 2. Connect WebSocket
      await _chatService.connectWebSocket(
        eventoId: eventoId,
        onMessage: _handleWebSocketMessage,
        onError: (e) {
          _error = 'Error de conexión: $e';
          _notify();
        },
        onDone: () {
          debugPrint('WebSocket connection closed');
        },
      );

      // 3. Mark as read
      _chatService.sendReadUpdate();
      _unreadCounts[eventoId] = 0;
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
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<void> leaveChat() async {
    await _chatService.closeConnection();
    _currentEventoId = null;
    _messages = [];
    _typingUsers.clear();
    _notify();
  }

  Future<void> loadMoreMessages() async {
    if (_isLoadingMore ||
        !_hasMore ||
        _currentEventoId == null ||
        _messages.isEmpty)
      return;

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
    // The server will broadcast 'message_deleted', so we handle it in _handleWebSocketMessage
  }

  void _handleWebSocketMessage(dynamic data) {
    final type = data['type'];

    switch (type) {
      case 'history':
        // Optional: The server might send initial history over WS too
        if (data['messages'] != null) {
          final List<dynamic> msgs = data['messages'];
          _messages = msgs.map((m) => ChatMessage.fromJson(m)).toList();
          _notify();
        }
        break;

      case 'message':
        final newMessage = ChatMessage.fromJson(data['data']);
        // Check if message already exists (sometimes history and real-time overlap)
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
        // Reset error after showing it? Or let the UI handle it.
        break;
    }
  }
}
