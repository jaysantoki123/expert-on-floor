import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/chat_models.dart';

void main() {
  group('Phase 2 Data Layer: Chat Models & Invariants', () {
    test('ConversationModel.copyWith preserves participantId and all attributes', () {
      const original = ConversationModel(
        id: '10',
        participantId: '42',
        name: 'Dr. John Doe',
        lastMessage: 'Hello!',
        time: '10:30 AM',
        unreadCount: 3,
        isOnline: true,
        isTyping: false,
        avatarColor: Colors.blue,
        avatarText: 'J',
        isSupportChat: false,
        role: 'Expert',
        profileImage: 'https://example.com/avatar.jpg',
      );

      // Copy with updated last message and time (simulating message received update)
      final updated = original.copyWith(
        lastMessage: 'See you tomorrow!',
        time: '11:00 AM',
        unreadCount: 4,
      );

      // Verify participantId is strictly preserved (Fix for Issue G)
      expect(updated.participantId, equals('42'));
      expect(updated.id, equals('10'));
      expect(updated.name, equals('Dr. John Doe'));
      expect(updated.role, equals('Expert'));
      expect(updated.profileImage, equals('https://example.com/avatar.jpg'));
      expect(updated.avatarColor, equals(Colors.blue));
      expect(updated.lastMessage, equals('See you tomorrow!'));
      expect(updated.time, equals('11:00 AM'));
      expect(updated.unreadCount, equals(4));
    });

    test('ChatMessage.fromJson correctly computes isSent with string/int ID comparison', () {
      // Current user is integer 17 as string "17"
      const currentUserId = '17';

      // Message sent by user 17
      final myMsgJson = {
        'id': 101,
        'conversationId': 5,
        'senderId': 17, // Integer in backend payload
        'text': 'Hello from me!',
        'createdAt': DateTime.now().toIso8601String(),
        'isRead': false,
      };

      final myMsg = ChatMessage.fromJson(myMsgJson, currentUserId);
      expect(myMsg.isSent, isTrue, reason: 'Sender ID 17 should match current user 17');
      expect(myMsg.conversationId, equals('5'));
      expect(myMsg.id, equals('101'));
      expect(myMsg.status, equals('sent'));

      // Message sent by another user (e.g. 18)
      final otherMsgJson = {
        'id': 102,
        'conversation_id': '5',
        'sender_id': '18',
        'text': 'Reply from expert',
        'createdAt': DateTime.now().toIso8601String(),
        'isRead': true,
      };

      final otherMsg = ChatMessage.fromJson(otherMsgJson, currentUserId);
      expect(otherMsg.isSent, isFalse, reason: 'Sender ID 18 should NOT match current user 17');
      expect(otherMsg.conversationId, equals('5'));
      expect(otherMsg.status, equals('read'));
    });

    test('ChatMessage.copyWith supports status transitions and clientMessageId preservation', () {
      final optimistic = ChatMessage(
        id: 'client_temp_123',
        conversationId: '5',
        clientMessageId: 'client_temp_123',
        text: 'Optimistic message',
        isSent: true,
        time: 'Just now',
        status: 'sending',
        createdAt: DateTime.now(),
      );

      expect(optimistic.status, equals('sending'));

      // Transition to sent when ack arrives with server ID
      final confirmed = optimistic.copyWith(
        id: '999', // Real server ID
        status: 'sent',
      );

      expect(confirmed.id, equals('999'));
      expect(confirmed.clientMessageId, equals('client_temp_123'));
      expect(confirmed.status, equals('sent'));
      expect(confirmed.isSent, isTrue);

      // Transition to failed on error
      final failed = optimistic.copyWith(status: 'failed');
      expect(failed.status, equals('failed'));
      expect(failed.clientMessageId, equals('client_temp_123'));
    });

    test('Message de-duplication simulation matches both clientMessageId and server ID', () {
      final List<ChatMessage> messages = [];

      void upsert(ChatMessage msg) {
        if (msg.clientMessageId != null && msg.clientMessageId!.isNotEmpty) {
          final idx = messages.indexWhere((m) => m.clientMessageId == msg.clientMessageId);
          if (idx != -1) {
            messages[idx] = msg;
            return;
          }
        }
        if (msg.id.isNotEmpty) {
          final idx = messages.indexWhere((m) => m.id == msg.id);
          if (idx != -1) {
            messages[idx] = msg;
            return;
          }
        }
        messages.add(msg);
      }

      // Step 1: Add optimistic message
      final optimistic = ChatMessage(
        id: 'cmsg_1',
        conversationId: '10',
        clientMessageId: 'cmsg_1',
        text: 'Hello world',
        isSent: true,
        time: 'Just now',
        status: 'sending',
        createdAt: DateTime.now(),
      );
      upsert(optimistic);
      expect(messages.length, equals(1));
      expect(messages.first.status, equals('sending'));

      // Step 2: Server ack arrives with server ID 500 and clientMessageId 'cmsg_1'
      final serverAck = ChatMessage(
        id: '500',
        conversationId: '10',
        clientMessageId: 'cmsg_1',
        text: 'Hello world',
        isSent: true,
        time: '10:00 AM',
        status: 'sent',
        createdAt: DateTime.now(),
      );
      upsert(serverAck);
      expect(messages.length, equals(1), reason: 'Should replace optimistic message in-place');
      expect(messages.first.id, equals('500'));
      expect(messages.first.status, equals('sent'));

      // Step 3: Duplicate socket broadcast arrives with server ID 500
      final duplicateBroadcast = ChatMessage(
        id: '500',
        conversationId: '10',
        clientMessageId: 'cmsg_1',
        text: 'Hello world',
        isSent: true,
        time: '10:00 AM',
        status: 'sent',
        createdAt: DateTime.now(),
      );
      upsert(duplicateBroadcast);
      expect(messages.length, equals(1), reason: 'Duplicate broadcast must not create second message');
    });
    test('ChatMessage supports complete status indicator transitions (sent -> delivered -> read)', () {
      final msg = ChatMessage(
        id: 'msg_1',
        conversationId: '10',
        clientMessageId: 'cmsg_1',
        text: 'Checking indicator ticks',
        isSent: true,
        time: '10:00 AM',
        status: 'sent', // Single tick
        createdAt: DateTime.now(),
      );

      expect(msg.status, equals('sent'));

      // Transitions to delivered (Double grey tick)
      final delivered = msg.copyWith(status: 'delivered');
      expect(delivered.status, equals('delivered'));

      // Transitions to read (Double blue tick)
      final read = delivered.copyWith(status: 'read');
      expect(read.status, equals('read'));

      // fromJson with isRead: true always sets status to read
      final fromJsonRead = ChatMessage.fromJson({
        'id': 201,
        'conversation_id': 10,
        'sender_id': 17,
        'text': 'Read by other',
        'is_read': true,
        'created_at': DateTime.now().toIso8601String(),
      }, '17');
      expect(fromJsonRead.status, equals('read'));
    });
  });
}
