import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat_model.dart';
import '../providers/chat_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

class ChatScreen extends StatefulWidget {
  final int eventoId;
  final String eventoTitulo;

  const ChatScreen({
    super.key,
    required this.eventoId,
    required this.eventoTitulo,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _typingTimer;
  bool _isTyping = false;
  bool _showNewMessagesButton = false;
  int _newMessagesCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ChatProvider>(
        context,
        listen: false,
      ).enterChat(widget.eventoId);
    });
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.hasClients) {
      final threshold = _scrollController.position.maxScrollExtent - 100;
      if (_scrollController.position.pixels >= threshold) {
        if (_showNewMessagesButton) {
          setState(() {
            _showNewMessagesButton = false;
            _newMessagesCount = 0;
          });
        }
      }

      // Check if we need to load more messages
      if (_scrollController.position.pixels <= 100) {
        Provider.of<ChatProvider>(context, listen: false).loadMoreMessages();
      }
    }
  }

  void _onTextChanged(String text) {
    _typingTimer?.cancel();

    if (text.isNotEmpty) {
      if (!_isTyping) {
        _isTyping = true;
        Provider.of<ChatProvider>(
          context,
          listen: false,
        ).sendTypingIndicator(true);
      }

      _typingTimer = Timer(const Duration(seconds: 3), () {
        _isTyping = false;
        Provider.of<ChatProvider>(
          context,
          listen: false,
        ).sendTypingIndicator(false);
      });
    } else {
      if (_isTyping) {
        _isTyping = false;
        Provider.of<ChatProvider>(
          context,
          listen: false,
        ).sendTypingIndicator(false);
      }
    }
  }

  void _handleSendMessage() {
    final content = _textController.text.trim();
    if (content.isEmpty) return;

    Provider.of<ChatProvider>(context, listen: false).sendMessage(content);
    _textController.clear();
    _onTextChanged('');

    // Auto scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    setState(() {
      _showNewMessagesButton = false;
      _newMessagesCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(widget.eventoTitulo),
            if (chatProvider.typingUsers.isNotEmpty)
              Text(
                '${chatProvider.typingUsers.values.join(", ")} ${chatProvider.typingUsers.length > 1 ? "están escribiendo..." : "está escribiendo..."}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              // Show event info or chat settings
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: chatProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : chatProvider.error != null && chatProvider.messages.isEmpty
                ? _buildErrorView(chatProvider.error!)
                : chatProvider.messages.isEmpty
                ? _buildEmptyView()
                : Stack(
                    children: [
                      ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            chatProvider.messages.length +
                            (chatProvider.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (chatProvider.isLoadingMore && index == 0) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }

                          final msgIndex = chatProvider.isLoadingMore
                              ? index - 1
                              : index;
                          final message = chatProvider.messages[msgIndex];
                          final isMe = message.user.id == currentUserId;

                          return MessageBubble(
                            message: message,
                            isMe: isMe,
                            onLongPress: () => _showMessageOptions(message),
                          );
                        },
                      ),
                      if (_showNewMessagesButton)
                        Positioned(
                          bottom: 16,
                          right: 16,
                          child: FloatingActionButton.small(
                            onPressed: _scrollToBottom,
                            child: Badge(
                              label: Text('$_newMessagesCount'),
                              isLabelVisible: _newMessagesCount > 0,
                              child: const Icon(Icons.arrow_downward),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No hay mensajes aún',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '¡Sé el primero en saludar!',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text(
              'Acceso restringido',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Volver al evento'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () => Provider.of<ChatProvider>(
                    context,
                    listen: false,
                  ).enterChat(widget.eventoId),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.add_circle_outline,
                color: AppColors.primary,
              ),
              onPressed: () {
                // Placeholder for attachments
              },
            ),
            Expanded(
              child: TextField(
                controller: _textController,
                onChanged: _onTextChanged,
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Escribe un mensaje...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _handleSendMessage,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessageOptions(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Reportar mensaje'),
                onTap: () {
                  Navigator.pop(context);
                  _showReportDialog(message.id);
                },
              ),
              // Only show delete if user has permissions (this logic should be refined based on backend data)
              // For now, let's assume we can try to delete and the backend will reject if no permission
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Eliminar mensaje',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(message.id);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showReportDialog(int messageId) {
    String? selectedReason;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reportar mensaje'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Por qué quieres reportar este mensaje?'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                items: const [
                  DropdownMenuItem(value: 'spam', child: Text('Spam')),
                  DropdownMenuItem(value: 'offensive', child: Text('Ofensivo')),
                  DropdownMenuItem(value: 'harassment', child: Text('Acoso')),
                  DropdownMenuItem(
                    value: 'inappropriate',
                    child: Text('Inapropiado'),
                  ),
                  DropdownMenuItem(value: 'other', child: Text('Otro')),
                ],
                onChanged: (value) => selectedReason = value,
                decoration: const InputDecoration(
                  labelText: 'Razón',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedReason != null) {
                  Navigator.pop(context);
                  try {
                    await Provider.of<ChatProvider>(
                      context,
                      listen: false,
                    ).reportMessage(messageId, selectedReason!);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Mensaje reportado')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                }
              },
              child: const Text('Reportar'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(int messageId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar mensaje'),
          content: const Text(
            '¿Estás seguro de que quieres eliminar este mensaje?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await Provider.of<ChatProvider>(
                    context,
                    listen: false,
                  ).deleteMessage(messageId);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }
}

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final VoidCallback onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) _buildAvatar(),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: isMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            message.user.username,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                          if (message.user.badge != null) ...[
                            const SizedBox(width: 4),
                            CachedNetworkImage(
                              imageUrl: message.user.badge!.iconUrl,
                              width: 14,
                              height: 14,
                            ),
                          ],
                        ],
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: message.isDeleted
                          ? Colors.grey[200]
                          : (isMe ? AppColors.primary : Colors.grey[200]),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 0),
                        bottomRight: Radius.circular(isMe ? 0 : 16),
                      ),
                    ),
                    child: Text(
                      message.isDeleted
                          ? '[Mensaje eliminado]'
                          : message.content,
                      style: TextStyle(
                        color: message.isDeleted
                            ? Colors.grey[500]
                            : (isMe ? Colors.white : Colors.black87),
                        fontStyle: message.isDeleted
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                    child: Text(
                      DateFormat('HH:mm').format(message.createdAt),
                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isMe) _buildAvatar(),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 16,
      backgroundColor: Colors.grey[300],
      backgroundImage:
          message.user.avatar != null && message.user.avatar!.isNotEmpty
          ? CachedNetworkImageProvider(message.user.avatar!)
          : null,
      child: message.user.avatar == null || message.user.avatar!.isEmpty
          ? Text(
              message.user.username[0].toUpperCase(),
              style: const TextStyle(fontSize: 12, color: Colors.white),
            )
          : null,
    );
  }
}
