import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../core/network/api_client.dart';
import '../models/chat_models.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../utils/api_constants.dart';

class ChatProvider with ChangeNotifier {
  final ChatService _chatService = ChatService();
  socket_io.Socket? _socket;

  List<ConversationModel> _conversations = [];
  final Map<String, List<ChatMessage>> _conversationMessages = {};
  List<ChatMessage> _messages = []; // For backward compatibility
  bool _isLoadingConversations = false;
  bool _isLoadingMessages = false;
  String? _error;
  String? _currentUserId;
  String? _currentUserName;
  String? _activeConversationId;
  String? _currentToken;

  // ── WebRTC Call State and Callbacks ───────────
  Map<String, dynamic>? _incomingCallData;
  String? _currentCallId;
  Map<String, dynamic>? get incomingCallData => _incomingCallData;
  String? get currentCallId => _currentCallId;
  String? get currentUserId => _currentUserId;
  String? get currentUserName => _currentUserName;
  String? get activeConversationId => _activeConversationId;

  Function(Map<String, dynamic>)? onCallAnsweredCallback;
  Function(Map<String, dynamic>)? onIceCandidateReceivedCallback;
  Function(Map<String, dynamic>)? onCallRejectedCallback;
  Function(Map<String, dynamic>)? onCallHungupCallback;
  Function(Map<String, dynamic>)? onCallUnavailableCallback;
  Function(Map<String, dynamic>)? onPeerMediaToggledCallback;

  List<ConversationModel> get conversations => _conversations;
  int get totalUnreadCount =>
      _conversations.fold<int>(0, (sum, c) => sum + c.unreadCount);
  List<ChatMessage> get messages =>
      _activeConversationId != null ? messagesFor(_activeConversationId!) : _messages;
  bool get isLoadingConversations => _isLoadingConversations;
  bool get isLoadingMessages => _isLoadingMessages;
  String? get error => _error;
  bool get isConnected => _socket != null && _socket!.connected;
  socket_io.Socket? get socket => _socket;

  List<ChatMessage> messagesFor(String conversationId) {
    return _conversationMessages[conversationId] ?? [];
  }

  // ── Reactive Auth Integration (ProxyProvider) ─

  void updateAuth(AuthProvider auth) async {
    final UserModel? user = auth.user;
    final bool authenticated = auth.isAuthenticated && user != null;

    if (!authenticated) {
      if (_currentUserId != null || _socket != null) {
        debugPrint('🔌 AuthProvider signed out: disconnecting chat socket and resetting state');
        disconnectSocket();
        _currentUserId = null;
        _currentToken = null;
        _conversations.clear();
        _conversationMessages.clear();
        _messages.clear();
        notifyListeners();
      }
      return;
    }

    final String newUserId = user.id.toString();
    _currentUserName = user.name;
    final String? token = await _chatService.getToken();

    if (_currentUserId != newUserId || _currentToken != token || _socket == null || !_socket!.connected) {
      debugPrint('🔌 AuthProvider updated: user $newUserId authenticated');
      _currentUserId = newUserId;
      _currentToken = token;
      if (token != null && token.isNotEmpty) {
        connectSocket(token);
        fetchConversations();
      }
    }
  }

  void setUserId(String userId) {
    _currentUserId = userId;
  }

  void clearIncomingCall() {
    _incomingCallData = null;
    notifyListeners();
  }

  // ── Socket Connection Management ──────────────

  void connectSocket(String token) {
    if (_socket != null) {
      if (_socket!.connected) return;
      _socket!.disconnect();
      _socket = null;
    }

    _currentToken = token;
    debugPrint('🔌 Initializing socket client at ${ApiConstants.socketUrl}');

    _socket = socket_io.io(
      ApiConstants.socketUrl,
      socket_io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('🔌 Socket connected successfully to backend');
      // Re-join active conversation room if one is currently open
      if (_activeConversationId != null) {
        _socket!.emit('join_conversation', _activeConversationId);
      }
      notifyListeners();
    });

    _socket!.onDisconnect((_) {
      debugPrint('🔌 Socket disconnected');
      notifyListeners();
    });

    _socket!.onConnectError((err) {
      debugPrint('🔌 Socket connection error: $err');
    });

    // Single global listeners
    _socket!.off('new_message');
    _socket!.on('new_message', _handleIncomingMessage);

    _socket!.off('conversation_updated');
    _socket!.on('conversation_updated', _handleConversationUpdated);

    _socket!.off('messages_read');
    _socket!.on('messages_read', _handleMessagesRead);

    _socket!.off('message_delivered');
    _socket!.on('message_delivered', _handleMessageDelivered);

    // ── WebRTC Signaling Events ───────────────────
    _socket!.off('call_received');
    _socket!.on('call_received', _handleCallReceived);

    _socket!.off('call_answered');
    _socket!.on('call_answered', _handleCallAnswered);

    _socket!.off('ice_candidate_received');
    _socket!.on('ice_candidate_received', _handleIceCandidate);

    _socket!.off('call_rejected');
    _socket!.on('call_rejected', _handleCallRejected);

    _socket!.off('call_hungup');
    _socket!.on('call_hungup', _handleCallHungup);

    _socket!.off('call_unavailable');
    _socket!.on('call_unavailable', _handleCallUnavailable);

    _socket!.off('peer_media_toggled');
    _socket!.on('peer_media_toggled', _handlePeerMediaToggled);
  }

  void disconnectSocket() {
    if (_socket != null) {
      _socket!.off('new_message');
      _socket!.off('conversation_updated');
      _socket!.off('messages_read');
      _socket!.off('message_delivered');
      _socket!.off('call_received');
      _socket!.off('call_answered');
      _socket!.off('ice_candidate_received');
      _socket!.off('call_rejected');
      _socket!.off('call_hungup');
      _socket!.off('call_unavailable');
      _socket!.off('peer_media_toggled');

      _socket!.disconnect();
      _socket = null;
    }
    _activeConversationId = null;
    _currentCallId = null;
    onCallAnsweredCallback = null;
    onIceCandidateReceivedCallback = null;
    onCallRejectedCallback = null;
    onCallHungupCallback = null;
    onCallUnavailableCallback = null;
    onPeerMediaToggledCallback = null;
  }

  @override
  void dispose() {
    disconnectSocket();
    super.dispose();
  }

  // ── Conversation Lifecycle & Room Management ──

  void openConversation(dynamic conversationId) {
    if (conversationId == null) return;
    final convId = conversationId.toString();

    if (_activeConversationId != null && _activeConversationId != convId) {
      closeConversation(_activeConversationId!);
    }

    _activeConversationId = convId;
    debugPrint('💬 Opening conversation: $convId');

    if (_socket != null && _socket!.connected) {
      _socket!.emit('join_conversation', convId);
    }

    markConversationAsRead(convId);

    // Reset unread count for this conversation in the local list
    final idx = _conversations.indexWhere((c) => c.id == convId);
    if (idx != -1) {
      _conversations[idx] = _conversations[idx].copyWith(unreadCount: 0);
    }

    // Display existing cache immediately for snappy UI
    if (_conversationMessages.containsKey(convId) && _conversationMessages[convId]!.isNotEmpty) {
      _messages = _conversationMessages[convId]!;
      notifyListeners();
    }
    // Sync with backend to ensure latest message statuses and read receipts
    fetchMessages(convId);
  }

  void markConversationAsRead(String convId) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('mark_read', convId);
    }
    _chatService.markAsRead(convId).catchError((_) => {});
  }

  void closeConversation(dynamic conversationId) {
    if (conversationId == null) return;
    final convId = conversationId.toString();
    debugPrint('💬 Closing conversation: $convId');

    if (_socket != null && _socket!.connected) {
      _socket!.emit('leave_conversation', convId);
    }

    if (_activeConversationId == convId) {
      _activeConversationId = null;
    }
  }

  // Backward compatibility alias
  void joinConversation(dynamic conversationId) => openConversation(conversationId);
  void leaveConversation(dynamic conversationId) => closeConversation(conversationId);

  // ── Fetch Conversations & Messages ────────────

  Future<void> fetchConversations() async {
    _isLoadingConversations = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _chatService.getConversations();
      _conversations = data
          .map((json) => ConversationModel.fromJson(json, _currentUserId ?? ''))
          .toList();
      _isLoadingConversations = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoadingConversations = false;
      notifyListeners();
    }
  }

  Future<void> fetchMessages(dynamic conversationId) async {
    final convId = conversationId.toString();
    _isLoadingMessages = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _chatService.getMessages(convId);
      final List<ChatMessage> loaded = data
          .map((json) => ChatMessage.fromJson(json, _currentUserId ?? ''))
          .toList();

      // Server returns newest first, so reverse to display oldest first
      final reversed = loaded.reversed.toList();

      // Preserve any local 'sending' messages not yet in server list
      final currentList = _conversationMessages[convId] ?? [];
      final pending = currentList
          .where((m) =>
              m.status == 'sending' &&
              !reversed.any((s) =>
                  (s.clientMessageId != null && s.clientMessageId == m.clientMessageId) ||
                  s.id == m.id))
          .toList();

      final combined = [...reversed, ...pending];
      _conversationMessages[convId] = combined;
      if (_activeConversationId == convId) {
        _messages = combined;
      }
      _isLoadingMessages = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoadingMessages = false;
      notifyListeners();
    }
  }

  // ── Get-or-Create Conversation Helper ─────────

  Future<ConversationModel?> getOrCreateConversationWithUser(dynamic userId) async {
    try {
      final data = await _chatService.getOrCreateConversation(userId);
      final conv = ConversationModel.fromJson(data, _currentUserId ?? '');

      final idx = _conversations.indexWhere((c) => c.id == conv.id);
      if (idx != -1) {
        _conversations[idx] = conv;
      } else {
        _conversations.insert(0, conv);
      }
      notifyListeners();
      return conv;
    } catch (e) {
      debugPrint('❌ Error in getOrCreateConversationWithUser: $e');
      rethrow;
    }
  }

  // ── Optimistic Send with Ack, Timeout & Retry ─

  Future<void> sendMessage({
    required dynamic conversationId,
    required String text,
    dynamic recipientId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final convId = conversationId.toString();
    final clientMessageId = 'cmsg_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000000)}';

    // 1. Create optimistic ChatMessage with 'sending' status
    final optimisticMessage = ChatMessage(
      id: clientMessageId,
      conversationId: convId,
      clientMessageId: clientMessageId,
      text: trimmed,
      isSent: true,
      time: 'Just now',
      status: 'sending',
      createdAt: DateTime.now(),
      senderId: _currentUserId,
    );

    _upsertMessage(convId, optimisticMessage);
    _updateConversationLastMessage(
      convId: convId,
      lastText: trimmed,
      timeStr: 'Just now',
      senderId: _currentUserId,
    );
    notifyListeners();

    // 2. Dispatch via Socket.io with ack callback and 8-second timeout
    if (_socket != null && _socket!.connected) {
      debugPrint('💬 Dispatching send_message via Socket ack: clientMessageId=$clientMessageId');
      var ackReceived = false;
      Timer? timeoutTimer;

      void onAck(dynamic response) {
        if (ackReceived) return;
        ackReceived = true;
        timeoutTimer?.cancel();

        if (response is Map && response['success'] == true) {
          final serverData = response['message'] ?? response['data'];
          if (serverData != null) {
            final serverMsg = ChatMessage.fromJson(serverData, _currentUserId ?? '');
            final existing = _findMessage(convId, clientMessageId);
            final statusToKeep = (existing != null && (existing.status == 'read' || existing.status == 'delivered'))
                ? existing.status
                : serverMsg.status;

            _upsertMessage(convId, serverMsg.copyWith(status: statusToKeep, clientMessageId: clientMessageId));
            _updateConversationLastMessage(
              convId: convId,
              lastText: serverMsg.text,
              timeStr: serverMsg.time,
              senderId: _currentUserId,
            );
            notifyListeners();
          }
        } else {
          debugPrint('⚠️ Socket send_message ack returned failure: $response, falling back to REST');
          _fallbackRestSend(convId, trimmed, recipientId, clientMessageId);
        }
      }

      timeoutTimer = Timer(const Duration(seconds: 8), () {
        if (!ackReceived) {
          ackReceived = true;
          debugPrint('⏱️ Socket send_message timed out after 8s, falling back to REST');
          _fallbackRestSend(convId, trimmed, recipientId, clientMessageId);
        }
      });

      try {
        _socket!.emitWithAck(
          'send_message',
          {
            'conversationId': convId,
            'text': trimmed,
            'clientMessageId': clientMessageId,
          },
          ack: onAck,
        );
      } catch (e) {
        timeoutTimer.cancel();
        _fallbackRestSend(convId, trimmed, recipientId, clientMessageId);
      }
    } else {
      debugPrint('💬 Socket disconnected: sending directly via REST fallback');
      await _fallbackRestSend(convId, trimmed, recipientId, clientMessageId);
    }
  }

  Future<void> _fallbackRestSend(
    String convId,
    String text,
    dynamic recipientId,
    String clientMessageId,
  ) async {
    try {
      final data = await _chatService.sendMessage(
        conversationId: convId,
        recipientId: recipientId,
        text: text,
        clientMessageId: clientMessageId,
      );

      final serverMsg = ChatMessage.fromJson(data, _currentUserId ?? '');
      _upsertMessage(convId, serverMsg.copyWith(status: 'sent', clientMessageId: clientMessageId));
      _updateConversationLastMessage(
        convId: convId,
        lastText: serverMsg.text,
        timeStr: serverMsg.time,
        senderId: _currentUserId,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('❌ REST fallback message send failed: $e');
      _updateMessageStatus(convId, clientMessageId, 'failed');
      notifyListeners();
    }
  }

  Future<void> retryMessage(ChatMessage msg) async {
    final convId = msg.conversationId;
    final clientMessageId = msg.clientMessageId ?? msg.id;

    _updateMessageStatus(convId, clientMessageId, 'sending');
    notifyListeners();

    if (_socket != null && _socket!.connected) {
      var ackReceived = false;
      Timer? timeoutTimer;

      void onAck(dynamic response) {
        if (ackReceived) return;
        ackReceived = true;
        timeoutTimer?.cancel();

        if (response is Map && response['success'] == true) {
          final serverData = response['message'] ?? response['data'];
          if (serverData != null) {
            final serverMsg = ChatMessage.fromJson(serverData, _currentUserId ?? '');
            _upsertMessage(convId, serverMsg.copyWith(status: 'sent', clientMessageId: clientMessageId));
            notifyListeners();
          }
        } else {
          _fallbackRestSend(convId, msg.text, null, clientMessageId);
        }
      }

      timeoutTimer = Timer(const Duration(seconds: 8), () {
        if (!ackReceived) {
          ackReceived = true;
          _fallbackRestSend(convId, msg.text, null, clientMessageId);
        }
      });

      _socket!.emitWithAck(
        'send_message',
        {
          'conversationId': convId,
          'text': msg.text,
          'clientMessageId': clientMessageId,
        },
        ack: onAck,
      );
    } else {
      await _fallbackRestSend(convId, msg.text, null, clientMessageId);
    }
  }

  // ── Incoming Message & Conversation Handlers ──

  void _handleIncomingMessage(dynamic data) {
    if (data == null) return;
    final ChatMessage msg = ChatMessage.fromJson(
      Map<String, dynamic>.from(data),
      _currentUserId ?? '',
    );
    final String convId = msg.conversationId;
    if (convId.isEmpty) return;

    _upsertMessage(convId, msg);

    if (!msg.isSent) {
      // 1. Acknowledge delivery
      if (_socket != null && _socket!.connected) {
        _socket!.emit('message_delivered', {
          'conversationId': convId,
          'messageId': msg.id,
          'clientMessageId': msg.clientMessageId,
        });
      }

      // 2. If user is currently looking at this conversation, mark it read immediately
      if (_activeConversationId == convId) {
        markConversationAsRead(convId);
      }
    }

    final shouldIncrement = _activeConversationId != convId && !msg.isSent;
    _updateConversationLastMessage(
      convId: convId,
      lastText: msg.text,
      timeStr: msg.time,
      senderId: msg.senderId,
      incrementUnread: shouldIncrement,
    );

    notifyListeners();
  }

  void _handleMessagesRead(dynamic data) {
    if (data == null) return;
    final map = Map<String, dynamic>.from(data);
    final convId = map['conversationId']?.toString();
    final readerId = map['readerId']?.toString();
    if (convId == null) return;

    // Only update our sent messages if the OTHER participant read them
    if (readerId != null && _currentUserId != null && readerId == _currentUserId) return;

    final list = _conversationMessages[convId];
    if (list != null) {
      bool changed = false;
      for (int i = 0; i < list.length; i++) {
        if (list[i].isSent && list[i].status != 'read') {
          list[i] = list[i].copyWith(status: 'read');
          changed = true;
        }
      }
      if (changed) {
        if (_activeConversationId == convId) {
          _messages = List.from(list);
        }
        notifyListeners();
      }
    }
  }

  void _handleMessageDelivered(dynamic data) {
    if (data == null) return;
    final map = Map<String, dynamic>.from(data);
    final convId = map['conversationId']?.toString();
    final messageId = map['messageId']?.toString();
    final clientMessageId = map['clientMessageId']?.toString();
    final deliveredTo = map['deliveredTo']?.toString();
    if (convId == null) return;

    if (deliveredTo != null && _currentUserId != null && deliveredTo == _currentUserId) return;

    final list = _conversationMessages[convId];
    if (list != null) {
      bool changed = false;
      for (int i = 0; i < list.length; i++) {
        if (list[i].isSent && (list[i].status == 'sent' || list[i].status == 'sending')) {
          if ((messageId != null && list[i].id == messageId) ||
              (clientMessageId != null && list[i].clientMessageId == clientMessageId) ||
              (messageId == null && clientMessageId == null)) {
            list[i] = list[i].copyWith(status: 'delivered');
            changed = true;
          }
        }
      }
      if (changed) {
        if (_activeConversationId == convId) {
          _messages = List.from(list);
        }
        notifyListeners();
      }
    }
  }

  ChatMessage? _findMessage(String convId, String? clientMessageId) {
    if (clientMessageId == null || clientMessageId.isEmpty) return null;
    final list = _conversationMessages[convId];
    if (list == null) return null;
    try {
      return list.firstWhere(
        (m) => m.clientMessageId == clientMessageId || m.id == clientMessageId,
      );
    } catch (_) {
      return null;
    }
  }

  void _handleConversationUpdated(dynamic data) {
    if (data == null) return;
    final map = Map<String, dynamic>.from(data);
    final convId = map['conversationId']?.toString();
    if (convId == null) return;

    final lastMessage = map['lastMessage']?.toString() ?? '';
    final lastMessageAtStr = map['lastMessageAt']?.toString() ?? '';
    final senderId = map['senderId']?.toString();

    String timeStr = 'Just now';
    if (lastMessageAtStr.isNotEmpty) {
      try {
        final parsed = DateTime.parse(lastMessageAtStr).toLocal();
        final now = DateTime.now();
        if (parsed.year == now.year && parsed.month == now.month && parsed.day == now.day) {
          final h = parsed.hour > 12 ? parsed.hour - 12 : (parsed.hour == 0 ? 12 : parsed.hour);
          final m = parsed.minute.toString().padLeft(2, '0');
          final period = parsed.hour >= 12 ? 'PM' : 'AM';
          timeStr = '$h:$m $period';
        } else {
          const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
          timeStr = '${parsed.day} ${months[parsed.month - 1]}';
        }
      } catch (_) {}
    }

    final shouldIncrement = _activeConversationId != convId &&
        _currentUserId != null &&
        senderId != null &&
        senderId != _currentUserId;

    _updateConversationLastMessage(
      convId: convId,
      lastText: lastMessage,
      timeStr: timeStr,
      senderId: senderId,
      incrementUnread: shouldIncrement,
    );

    notifyListeners();
  }

  void _upsertMessage(String convId, ChatMessage message) {
    final list = _conversationMessages.putIfAbsent(convId, () => []);

    // 1. Try match by clientMessageId
    if (message.clientMessageId != null && message.clientMessageId!.isNotEmpty) {
      final cIdx = list.indexWhere((m) => m.clientMessageId == message.clientMessageId);
      if (cIdx != -1) {
        list[cIdx] = message;
        if (_activeConversationId == convId) _messages = list;
        return;
      }
    }

    // 2. Try match by server ID
    if (message.id.isNotEmpty) {
      final idIdx = list.indexWhere((m) => m.id == message.id);
      if (idIdx != -1) {
        list[idIdx] = message;
        if (_activeConversationId == convId) _messages = list;
        return;
      }
    }

    // 3. Append new message
    list.add(message);
    if (_activeConversationId == convId) {
      _messages = list;
    }
  }

  void _updateMessageStatus(String convId, String clientMessageId, String newStatus) {
    final list = _conversationMessages[convId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.clientMessageId == clientMessageId || m.id == clientMessageId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(status: newStatus);
      if (_activeConversationId == convId) {
        _messages = list;
      }
    }
  }

  void _updateConversationLastMessage({
    required String convId,
    required String lastText,
    required String timeStr,
    String? senderId,
    bool incrementUnread = false,
  }) {
    final idx = _conversations.indexWhere((c) => c.id == convId);
    if (idx != -1) {
      final old = _conversations[idx];
      final updated = old.copyWith(
        lastMessage: lastText,
        time: timeStr,
        unreadCount: old.unreadCount + (incrementUnread ? 1 : 0),
      );
      _conversations.removeAt(idx);
      _conversations.insert(0, updated);
    } else {
      // Unknown conversation: refetch to bring it into the list
      fetchConversations();
    }
  }

  // ── WebRTC Signaling Helpers ───────────────────

  Future<List<Map<String, dynamic>>> fetchIceServers() async {
    const fallback = [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
    ];
    try {
      final response = await ApiClient().get('/calls/config');
      final body = jsonDecode(response.body);
      if (body is Map &&
          body['success'] == true &&
          body['data'] is Map &&
          body['data']['iceServers'] is List) {
        final rawList = body['data']['iceServers'] as List;
        final servers = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (servers.isNotEmpty) return servers;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Failed to fetch ICE servers, using STUN fallback: $e');
    }
    return fallback;
  }

  Future<Map<String, dynamic>?> fetchBookingCallAccess(dynamic bookingId) async {
    try {
      final response = await ApiClient().get('/calls/booking/$bookingId/access');
      final body = jsonDecode(response.body);
      if (body is Map && body['success'] == true && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Failed to fetch booking call access: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> fetchCommunicationAccessWithUser(dynamic userId) async {
    try {
      final response = await ApiClient().get('/calls/access-with/$userId');
      final body = jsonDecode(response.body);
      if (body is Map && body['success'] == true && body['data'] is Map) {
        final data = Map<String, dynamic>.from(body['data'] as Map);
        final rawModes = data['allowedModes'];
        final modes = rawModes is List
            ? rawModes.map((e) => e.toString().toLowerCase()).toList()
            : <String>[];
        return {
          'hasConfirmedBooking': data['hasConfirmedBooking'] == true,
          'allowedModes': modes,
          'bookings': data['bookings'] ?? [],
        };
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Failed to fetch communication access: $e');
    }
    return {
      'hasConfirmedBooking': false,
      'allowedModes': <String>[],
      'bookings': const [],
    };
  }

  void _handleCallReceived(dynamic data) {
    if (kDebugMode) debugPrint('📞 Received incoming call event');
    _incomingCallData = data != null ? Map<String, dynamic>.from(data) : null;
    _currentCallId = _incomingCallData?['callId']?.toString();
    notifyListeners();
  }

  void _handleCallAnswered(dynamic data) {
    if (kDebugMode) debugPrint('📞 Received call answered event');
    if (data is Map && data['callId'] != null) {
      _currentCallId = data['callId'].toString();
    }
    if (onCallAnsweredCallback != null && data != null) {
      onCallAnsweredCallback!(Map<String, dynamic>.from(data));
    }
  }

  void _handleIceCandidate(dynamic data) {
    if (onIceCandidateReceivedCallback != null && data != null) {
      onIceCandidateReceivedCallback!(Map<String, dynamic>.from(data));
    }
  }

  void _handleCallRejected(dynamic data) {
    debugPrint('📞 Received call rejected event');
    _incomingCallData = null;
    _currentCallId = null;
    notifyListeners();
    if (onCallRejectedCallback != null && data != null) {
      onCallRejectedCallback!(Map<String, dynamic>.from(data));
    }
  }

  void _handleCallHungup(dynamic data) {
    debugPrint('📞 Received call hungup event');
    _incomingCallData = null;
    _currentCallId = null;
    notifyListeners();
    if (onCallHungupCallback != null && data != null) {
      onCallHungupCallback!(Map<String, dynamic>.from(data));
    }
  }

  void _handleCallUnavailable(dynamic data) {
    debugPrint('📞 Received call unavailable event: $data');
    _incomingCallData = null;
    _currentCallId = null;
    notifyListeners();
    if (onCallUnavailableCallback != null && data != null) {
      onCallUnavailableCallback!(Map<String, dynamic>.from(data));
    }
  }

  void _handlePeerMediaToggled(dynamic data) {
    if (onPeerMediaToggledCallback != null && data != null) {
      onPeerMediaToggledCallback!(Map<String, dynamic>.from(data));
    }
  }

  void emitCallUser({
    required String recipientId,
    String? conversationId,
    dynamic bookingId,
    required String callerName,
    String callType = 'video',
    required Map<String, dynamic> offer,
  }) {
    if (_socket == null || !_socket!.connected) {
      debugPrint('📞 Socket is disconnected, cannot emit call_user');
      onCallUnavailableCallback?.call({'reason': 'disconnected', 'message': 'Not connected to signaling server'});
      return;
    }
    _socket!.emitWithAck(
      'call_user',
      {
        'recipientId': recipientId,
        if (conversationId != null && conversationId.isNotEmpty) 'conversationId': conversationId,
        if (bookingId != null) 'bookingId': bookingId,
        'callerName': callerName,
        'callType': callType,
        'offer': offer,
      },
      ack: (response) {
        if (response is Map) {
          if (response['success'] == true) {
            _currentCallId = response['callId']?.toString();
          } else {
            onCallUnavailableCallback?.call({
              'reason': response['error'] ?? 'unavailable',
              'message': response['message'] ?? 'Recipient unavailable',
            });
          }
        }
      },
    );
  }

  void emitAnswerCall({
    required String callerId,
    required Map<String, dynamic> answer,
    String? callId,
  }) {
    if (_socket == null || !_socket!.connected) return;
    final resolvedCallId = callId ?? _currentCallId;
    _socket!.emit('answer_call', {
      'callerId': callerId,
      if (resolvedCallId != null) 'callId': resolvedCallId,
      'answer': answer,
    });
  }

  void emitIceCandidate({
    required String targetId,
    required Map<String, dynamic> candidate,
    String? callId,
  }) {
    if (_socket == null || !_socket!.connected) return;
    final resolvedCallId = callId ?? _currentCallId;
    _socket!.emit('ice_candidate', {
      'targetId': targetId,
      if (resolvedCallId != null) 'callId': resolvedCallId,
      'candidate': candidate,
    });
  }

  void emitMediaToggle({
    required String targetId,
    required String kind,
    required bool enabled,
    String? callId,
  }) {
    if (_socket == null || !_socket!.connected) return;
    final resolvedCallId = callId ?? _currentCallId;
    _socket!.emit('media_toggle', {
      'targetId': targetId,
      'kind': kind,
      'enabled': enabled,
      if (resolvedCallId != null) 'callId': resolvedCallId,
    });
  }

  void emitRejectCall({required String callerId, String? callId}) {
    if (_socket == null || !_socket!.connected) return;
    final resolvedCallId = callId ?? _currentCallId;
    _socket!.emit('reject_call', {
      'callerId': callerId,
      if (resolvedCallId != null) 'callId': resolvedCallId,
    });
    _incomingCallData = null;
    _currentCallId = null;
    notifyListeners();
  }

  void emitHangup({required String targetId, String? callId}) {
    if (_socket == null || !_socket!.connected) return;
    final resolvedCallId = callId ?? _currentCallId;
    _socket!.emit('hangup', {
      'targetId': targetId,
      if (resolvedCallId != null) 'callId': resolvedCallId,
    });
    _incomingCallData = null;
    _currentCallId = null;
    notifyListeners();
  }
}
