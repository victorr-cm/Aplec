class ChatUser {
  final int id;
  final String username;
  final String? avatar;
  final UserBadge? badge;

  ChatUser({required this.id, required this.username, this.avatar, this.badge});

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      avatar: json['avatar'],
      badge: json['badge'] != null ? UserBadge.fromJson(json['badge']) : null,
    );
  }
}

class UserBadge {
  final String name;
  final String iconUrl;

  UserBadge({required this.name, required this.iconUrl});

  factory UserBadge.fromJson(Map<String, dynamic> json) {
    return UserBadge(name: json['name'] ?? '', iconUrl: json['icon_url'] ?? '');
  }
}

class ChatMessage {
  final int id;
  final ChatUser user;
  final String content;
  final DateTime createdAt;
  final bool isDeleted;

  ChatMessage({
    required this.id,
    required this.user,
    required this.content,
    required this.createdAt,
    required this.isDeleted,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    // Handle both nested and flattened user formats
    ChatUser user;
    if (json['user'] is Map) {
      user = ChatUser.fromJson(json['user']);
    } else {
      user = ChatUser(
        id: json['user'] ?? 0,
        username: json['user_username'] ?? 'Usuario',
        avatar: json['user_avatar'],
      );
    }

    return ChatMessage(
      id: json['id'],
      user: user,
      content: json['content'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      isDeleted: json['is_deleted'] ?? false,
    );
  }

  ChatMessage copyWith({
    int? id,
    ChatUser? user,
    String? content,
    DateTime? createdAt,
    bool? isDeleted,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      user: user ?? this.user,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

class ChatHistoryResponse {
  final List<ChatMessage> messages;
  final bool hasMore;
  final bool canModerate;

  ChatHistoryResponse({
    required this.messages,
    required this.hasMore,
    required this.canModerate,
  });

  factory ChatHistoryResponse.fromJson(Map<String, dynamic> json) {
    return ChatHistoryResponse(
      messages: (json['messages'] as List)
          .map((m) => ChatMessage.fromJson(m))
          .toList(),
      hasMore: json['has_more'] ?? false,
      canModerate: json['can_moderate'] ?? false,
    );
  }
}
