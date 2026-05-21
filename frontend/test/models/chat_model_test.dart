import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/chat_model.dart';

void main() {
  group('ChatHistoryResponse.fromJson', () {
    test('TC-CHR-01: canModerate is set to true when present', () {
      final json = {'messages': [], 'has_more': false, 'can_moderate': true};

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.canModerate, true);
    });

    test('TC-CHR-02: canModerate defaults to false when absent', () {
      final json = {'messages': [], 'has_more': false};

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.canModerate, false);
    });

    test('TC-CHR-03: canModerate is false when explicitly set to false', () {
      final json = {'messages': [], 'has_more': false, 'can_moderate': false};

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.canModerate, false);
    });

    test('TC-CHR-04: hasMore is parsed correctly', () {
      final json = {'messages': [], 'has_more': true, 'can_moderate': false};

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.hasMore, true);
    });

    test('TC-CHR-05: hasMore defaults to false when absent', () {
      final json = {'messages': []};

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.hasMore, false);
    });

    test('TC-CHR-06: parses messages list correctly', () {
      final json = {
        'messages': [
          {
            'id': 1,
            'user': {
              'id': 10,
              'username': 'testuser',
              'avatar': 'https://example.com/avatar.jpg',
            },
            'content': 'Hello',
            'created_at': '2026-05-21T10:00:00Z',
            'is_deleted': false,
          },
        ],
        'has_more': false,
        'can_moderate': true,
      };

      final response = ChatHistoryResponse.fromJson(json);

      expect(response.messages.length, 1);
      expect(response.messages[0].id, 1);
      expect(response.messages[0].user.username, 'testuser');
      expect(response.messages[0].content, 'Hello');
      expect(response.canModerate, true);
    });
  });
}
