import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/chat_models.dart';
import 'package:flutter_application_1/providers/chat_provider.dart';
import 'package:flutter_application_1/models/expert_earnings_model.dart';
import 'package:flutter/material.dart';

void main() {
  group('Expert Profile Dynamic Data Tests', () {
    test('ChatProvider calculates totalUnreadCount across conversations dynamically', () {
      final chatProvider = ChatProvider();

      // Initially 0
      expect(chatProvider.totalUnreadCount, 0);

      // Total unread count should sum all unreadCount from conversation list
      final c1 = const ConversationModel(
        id: 'conv_1',
        name: 'Learner 1',
        lastMessage: 'Hi',
        time: '10:00 AM',
        unreadCount: 3,
        avatarColor: Colors.blue,
        role: 'learner',
      );
      final c2 = const ConversationModel(
        id: 'conv_2',
        name: 'Learner 2',
        lastMessage: 'Hello',
        time: '11:00 AM',
        unreadCount: 4,
        avatarColor: Colors.green,
        role: 'learner',
      );

      // Simulate conversations loaded in provider
      chatProvider.conversations.addAll([c1, c2]);
      expect(chatProvider.totalUnreadCount, 7);
    });

    test('ExpertEarningsData properly parses and holds current revenue (e.g. 1500)', () {
      final json = {
        'availableBalance': 1500,
        'totalEarned': 1500,
        'withdrawnAmount': 0,
        'pendingPayout': 0,
        'avgSessionValue': 1500,
        'currency': 'INR',
        'monthlyEarnings': [
          {'month': 'Nov', 'amount': 1500}
        ],
        'recentTransactions': [],
      };

      final data = ExpertEarningsData.fromJson(json);
      expect(data.totalEarned, 1500.0);
      expect(data.availableBalance, 1500.0);
      expect(data.withdrawnAmount, 0.0);
    });

    test('Currency formatters produce dynamic ₹1,500 and ₹1.5K for 1500 revenue', () {
      String formatCurrency(double amount) {
        final intVal = amount.round();
        final str = intVal.toString();
        final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
        final formatted = str.replaceAllMapped(reg, (Match m) => '${m[1]},');
        return '₹$formatted';
      }

      String formatCurrencyCompact(double amount) {
        if (amount >= 100000) {
          final val = (amount / 100000).toStringAsFixed(1);
          return '₹${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}L';
        } else if (amount >= 1000) {
          final val = (amount / 1000).toStringAsFixed(1);
          return '₹${val.endsWith('.0') ? val.substring(0, val.length - 2) : val}K';
        } else {
          return '₹${amount.toStringAsFixed(0)}';
        }
      }

      // For current revenue of 1500:
      expect(formatCurrency(1500), '₹1,500');
      expect('${formatCurrency(1500)} total earned', '₹1,500 total earned');
      expect(formatCurrencyCompact(1500), '₹1.5K');

      // For 24500:
      expect(formatCurrency(24500), '₹24,500');
      expect(formatCurrencyCompact(24500), '₹24.5K');

      // For 0:
      expect(formatCurrency(0), '₹0');
      expect(formatCurrencyCompact(0), '₹0');
    });
  });
}
