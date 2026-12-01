import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat_models.dart';
import '../providers/chat_provider.dart';
import '../screens/learner/chat_screen.dart';
import '../services/expert_service.dart';

/// Opens or creates a chat conversation with a specific user (by user-table ID).
/// Never opens ChatScreen with an empty conversation ID.
Future<void> openChatWithUser(BuildContext context, dynamic userId) async {
  if (userId == null) {
    debugPrint('⚠️ openChatWithUser called with null userId');
    return;
  }

  final String targetUserId = userId.toString().trim();
  if (targetUserId.isEmpty) return;

  try {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final ConversationModel? conv =
        await chatProvider.getOrCreateConversationWithUser(targetUserId);

    if (conv != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(conversation: conv),
        ),
      );
    }
  } catch (e) {
    debugPrint('❌ Failed to open chat with user $targetUserId: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open chat: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
}

/// Helper that ensures an expert's user-table ID is resolved before navigating.
/// If [userId] is already known, uses it directly; otherwise fetches from [ExpertService].
Future<void> openChatWithExpert(
  BuildContext context,
  dynamic expertId, {
  String? userId,
}) async {
  String? resolvedUserId = userId;

  if (resolvedUserId == null || resolvedUserId.isEmpty) {
    try {
      final expert = await ExpertService().getExpertById(expertId);
      resolvedUserId = expert.userId;
    } catch (e) {
      debugPrint('⚠️ Could not resolve userId for expert $expertId: $e');
    }
  }

  // Fallback to expertId if user ID could not be resolved separately
  resolvedUserId ??= expertId?.toString();

  if (context.mounted && resolvedUserId != null) {
    await openChatWithUser(context, resolvedUserId);
  }
}
