import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_earnings_model.dart';

void main() {
  group('ExpertEarningsData Model Tests', () {
    test('fromJson parses financial numbers and lists correctly', () {
      final json = {
        'availableBalance': 2450.0,
        'totalEarned': 18500.0,
        'pendingPayout': 500.0,
        'avgSessionValue': 95.0,
        'currency': 'INR',
        'monthlyEarnings': [
          {'month': 'Sep', 'amount': 4000.0},
          {'month': 'Oct', 'amount': 6500.0},
        ],
        'recentTransactions': [
          {
            'id': 'tx_1',
            'title': 'Session Fee',
            'type': 'credit',
            'amount': 1500.0,
            'date': 'Today',
            'status': 'completed',
          },
        ],
      };

      final data = ExpertEarningsData.fromJson(json);

      expect(data.availableBalance, 2450.0);
      expect(data.totalEarned, 18500.0);
      expect(data.pendingPayout, 500.0);
      expect(data.avgSessionValue, 95.0);
      expect(data.currency, 'INR');
      expect(data.monthlyEarnings, hasLength(2));
      expect(data.monthlyEarnings.first.month, 'Sep');
      expect(data.recentTransactions, hasLength(1));
      expect(data.recentTransactions.first.title, 'Session Fee');
    });

    test('WithdrawalResult parses withdrawal response correctly', () {
      final json = {
        'withdrawalId': 'wd_999',
        'amount': 2000.0,
        'fee': 0.0,
        'netAmount': 2000.0,
        'status': 'PROCESSING',
        'destination': 'HDFC Bank •••• 4829',
        'requestedAt': '2026-11-19T10:00:00.000Z',
      };

      final result = WithdrawalResult.fromJson(json);

      expect(result.withdrawalId, 'wd_999');
      expect(result.amount, 2000.0);
      expect(result.fee, 0.0);
      expect(result.netAmount, 2000.0);
      expect(result.status, 'PROCESSING');
      expect(result.destination, 'HDFC Bank •••• 4829');
      expect(result.requestedAt, isNotNull);
    });

    test('toJson serializes earnings correctly', () {
      final data = ExpertEarningsData(
        availableBalance: 1000.0,
        totalEarned: 5000.0,
        pendingPayout: 200.0,
        avgSessionValue: 50.0,
        currency: 'INR',
        monthlyEarnings: [],
        recentTransactions: [],
      );

      final map = data.toJson();
      expect(map['availableBalance'], 1000.0);
      expect(map['currency'], 'INR');
    });
  });
}
