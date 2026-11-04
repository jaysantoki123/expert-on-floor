import 'package:flutter/material.dart';

class ConversationModel {
  final String id;
  final String? participantId;
  final String name;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final bool isOnline;
  final bool isTyping;
  final Color avatarColor;
  final String? avatarText;
  final bool isSupportChat;
  final String role;
  final String? profileImage;
  final bool hasConfirmedBooking;
  final List<String> allowedModes;

  const ConversationModel({
    required this.id,
    this.participantId,
    required this.name,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
    this.isOnline = false,
    this.isTyping = false,
    required this.avatarColor,
    this.avatarText,
    this.isSupportChat = false,
    required this.role,
    this.profileImage,
    this.hasConfirmedBooking = false,
    this.allowedModes = const [],
  });

  bool get canChat => isSupportChat || allowedModes.contains('chat');
  bool get canAudioCall => isSupportChat || allowedModes.contains('audio');
  bool get canVideoCall => isSupportChat || allowedModes.contains('video');

  ConversationModel copyWith({
    String? id,
    String? participantId,
    String? name,
    String? lastMessage,
    String? time,
    int? unreadCount,
    bool? isOnline,
    bool? isTyping,
    Color? avatarColor,
    String? avatarText,
    bool? isSupportChat,
    String? role,
    String? profileImage,
    bool? hasConfirmedBooking,
    List<String>? allowedModes,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      participantId: participantId ?? this.participantId,
      name: name ?? this.name,
      lastMessage: lastMessage ?? this.lastMessage,
      time: time ?? this.time,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      isTyping: isTyping ?? this.isTyping,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarText: avatarText ?? this.avatarText,
      isSupportChat: isSupportChat ?? this.isSupportChat,
      role: role ?? this.role,
      profileImage: profileImage ?? this.profileImage,
      hasConfirmedBooking: hasConfirmedBooking ?? this.hasConfirmedBooking,
      allowedModes: allowedModes ?? this.allowedModes,
    );
  }

  factory ConversationModel.fromJson(Map<String, dynamic> json, String currentUserId) {
    final participant = json['participant'] ?? {};
    final participantId = participant['id']?.toString();
    final id = json['id']?.toString() ?? '';
    final name = participant['name'] ?? 'User';
    final profileImage = participant['profileImage'];
    final role = participant['role'] ?? 'Member';

    final lastMessageObj = json['lastMessage'] ?? {};
    final lastMessage = lastMessageObj['text'] ?? '';
    final timestamp = lastMessageObj['timestamp'] ?? '';

    String time = 'Just now';
    if (timestamp.isNotEmpty) {
      try {
        final parsed = DateTime.parse(timestamp).toLocal();
        final now = DateTime.now();
        if (parsed.year == now.year && parsed.month == now.month && parsed.day == now.day) {
          final h = parsed.hour > 12 ? parsed.hour - 12 : (parsed.hour == 0 ? 12 : parsed.hour);
          final m = parsed.minute.toString().padLeft(2, '0');
          final period = parsed.hour >= 12 ? 'PM' : 'AM';
          time = '$h:$m $period';
        } else {
          const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
          time = '${parsed.day} ${months[parsed.month - 1]}';
        }
      } catch (_) {}
    }

    final avatarColor = Color((name.hashCode & 0x00FFFFFF) | 0xFF000000);
    final avatarText = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    final rawModes = json['allowedModes'];
    final allowedModes = rawModes is List
        ? rawModes.map((e) => e.toString().toLowerCase()).toList()
        : <String>[];

    return ConversationModel(
      id: id,
      participantId: participantId,
      name: name,
      lastMessage: lastMessage,
      time: time,
      unreadCount: json['unreadCount'] ?? 0,
      isOnline: false,
      isTyping: false,
      avatarColor: avatarColor,
      avatarText: avatarText,
      isSupportChat: role.toString().toLowerCase() == 'admin',
      role: role,
      profileImage: profileImage,
      hasConfirmedBooking: json['hasConfirmedBooking'] == true,
      allowedModes: allowedModes,
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String? clientMessageId;
  final String text;
  final bool isSent;
  final String time;
  final String status; // 'sending' | 'sent' | 'read' | 'delivered' | 'failed'
  final DateTime createdAt;
  final String? senderId;

  ChatMessage({
    required this.id,
    required this.conversationId,
    this.clientMessageId,
    required this.text,
    required this.isSent,
    required this.time,
    required this.status,
    required this.createdAt,
    this.senderId,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json, String currentUserId) {
    final senderIdStr = (json['senderId'] ?? json['sender_id'])?.toString() ?? '';
    final isSent = currentUserId.isNotEmpty && senderIdStr.trim() == currentUserId.trim();
    
    final createdAtStr = json['createdAt'] ?? json['created_at'] ?? '';
    DateTime createdAt = DateTime.now();
    String time = 'Just now';
    if (createdAtStr.isNotEmpty) {
      try {
        createdAt = DateTime.parse(createdAtStr).toLocal();
        final h = createdAt.hour > 12 ? createdAt.hour - 12 : (createdAt.hour == 0 ? 12 : createdAt.hour);
        final m = createdAt.minute.toString().padLeft(2, '0');
        final period = createdAt.hour >= 12 ? 'PM' : 'AM';
        time = '$h:$m $period';
      } catch (_) {}
    }

    final isRead = json['isRead'] == true || json['is_read'] == true;
    final rawStatus = json['status']?.toString();
    final status = isRead ? 'read' : (rawStatus ?? 'sent');

    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: (json['conversationId'] ?? json['conversation_id'])?.toString() ?? '',
      clientMessageId: json['clientMessageId']?.toString(),
      text: json['text'] ?? '',
      isSent: isSent,
      time: time,
      status: status,
      createdAt: createdAt,
      senderId: senderIdStr,
    );
  }

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    String? clientMessageId,
    String? text,
    bool? isSent,
    String? time,
    String? status,
    DateTime? createdAt,
    String? senderId,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      text: text ?? this.text,
      isSent: isSent ?? this.isSent,
      time: time ?? this.time,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      senderId: senderId ?? this.senderId,
    );
  }
}
