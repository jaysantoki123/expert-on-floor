import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/models/expert_booking_model.dart';
import 'package:flutter_application_1/models/expert_dashboard_model.dart';
import 'package:flutter_application_1/models/expert_earnings_model.dart';
import 'package:flutter_application_1/providers/expert_dashboard_provider.dart';
import 'package:flutter_application_1/providers/expert_earnings_provider.dart';
import 'package:flutter_application_1/repositories/expert_earnings_repository.dart';
import 'package:flutter_application_1/repositories/expert_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_earnings_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_payout_history_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_payout_receipt_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_withdraw_screen.dart';

class _FakeEarningsRepository extends ExpertEarningsRepository {
  final double _totalEarned = 2000.0;
  double _withdrawn = 500.0;
  final List<PayoutMethodItem> _methods = [
    PayoutMethodItem(
      id: 'pm_1',
      type: 'upi',
      upiId: 'expert@okhdfcbank',
      isPrimary: true,
    ),
  ];
  final List<WithdrawalResult> _withdrawals = [];

  @override
  Future<ExpertEarningsData> getEarnings() async {
    final available = (_totalEarned - _withdrawn).clamp(0.0, double.infinity);
    return ExpertEarningsData(
      availableBalance: available,
      totalEarned: _totalEarned,
      withdrawnAmount: _withdrawn,
      pendingPayout: 0.0,
      avgSessionValue: 1000.0,
      currency: 'INR',
      monthlyEarnings: [
        MonthlyEarningsItem(month: 'Nov', amount: _totalEarned),
      ],
      recentTransactions: [
        EarningsTransactionItem(
          id: 'pay_1',
          title: 'VIDEO Session - Jay Santoki',
          type: 'credit',
          amount: 2000.0,
          date: '25 Nov, 2026',
          status: 'completed',
        ),
        ..._withdrawals.map(
          (w) => EarningsTransactionItem(
            id: 'wd_${w.withdrawalId}',
            title: 'Withdrawal to ${w.destination}',
            type: 'debit',
            amount: w.amount,
            date: '25 Nov, 2026',
            status: 'processed',
            razorpayPayoutId: w.razorpayPayoutId,
            utr: w.utr,
          ),
        ),
      ],
    );
  }

  @override
  Future<List<PayoutMethodItem>> getPayoutMethods() async =>
      List<PayoutMethodItem>.from(_methods);

  @override
  Future<List<WithdrawalResult>> getWithdrawalsHistory() async =>
      List<WithdrawalResult>.from(_withdrawals);

  @override
  Future<WithdrawalResult> requestWithdrawal(
    double amount,
    String payoutMethodId,
  ) async {
    final available = _totalEarned - _withdrawn;
    if (amount > available) {
      throw Exception('Insufficient available balance');
    }
    _withdrawn += amount;
    final res = WithdrawalResult(
      withdrawalId: 'wd_99',
      receiptNumber: 'EOF-WD-20261125-0099',
      amount: amount,
      fee: 0.0,
      netAmount: amount,
      status: 'processed',
      destination: 'UPI (expert@okhdfcbank)',
      razorpayPayoutId: 'pout_test_abc123',
      utr: 'RZP1234567890',
      remainingBalance: _totalEarned - _withdrawn,
      requestedAt: DateTime(2026, 11, 25, 10, 30),
    );
    _withdrawals.insert(0, res);
    return res;
  }

  @override
  Future<PayoutReceiptData> getWithdrawalReceipt(String withdrawalId) async {
    return PayoutReceiptData(
      receiptNumber: 'EOF-WD-20261125-0099',
      withdrawalId: withdrawalId,
      status: 'processed',
      currency: 'INR',
      amount: 600.0,
      fee: 0.0,
      netAmount: 600.0,
      destination: 'UPI (expert@okhdfcbank)',
      gateway: 'Razorpay',
      gatewayMode: 'razorpay_test_sandbox',
      razorpayPayoutId: 'pout_test_abc123',
      utr: 'RZP1234567890',
      expertName: 'Vikramaditya Roy',
      expertEmail: 'vikram.roy@example.com',
      requestedAt: DateTime(2026, 11, 25, 10, 30),
    );
  }
}

class _FakeDashboardRepository extends ExpertRepository {
  @override
  Future<ExpertDashboardData> getDashboard() async {
    return ExpertDashboardData(
      totalEarnings: 1500.0,
      grossEarnings: 2000.0,
      withdrawnAmount: 500.0,
      upcomingSessions: 1,
      completedSessions: 2,
      avgRating: 4.9,
      totalReviews: 10,
      recentReviews: const [],
    );
  }

  @override
  Future<List<ExpertBookingItem>> getTodaySessions({String? date}) async => [];
}

void main() {
  test('ExpertEarningsProvider deducts available balance on withdrawal', () async {
    final repo = _FakeEarningsRepository();
    final provider = ExpertEarningsProvider(repository: repo);
    await provider.fetchEarnings();

    expect(provider.earningsData?.availableBalance, 1500.0);
    expect(provider.earningsData?.totalEarned, 2000.0);

    final res = await provider.requestWithdrawal(400.0, 'pm_1');
    expect(res, isNotNull);
    expect(res!.razorpayPayoutId, 'pout_test_abc123');
    expect(provider.earningsData?.availableBalance, 1100.0);
    expect(provider.earningsData?.withdrawnAmount, 900.0);
  });

  testWidgets('ExpertEarningsScreen displays live INR balances & transactions', (tester) async {
    final earningsProvider =
        ExpertEarningsProvider(repository: _FakeEarningsRepository());
    final dashProvider =
        ExpertDashboardProvider(repository: _FakeDashboardRepository());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpertEarningsProvider>.value(
            value: earningsProvider,
          ),
          ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: dashProvider,
          ),
        ],
        child: const MaterialApp(home: ExpertEarningsScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('₹1500.00'), findsOneWidget);
    expect(find.text('₹2000.00'), findsOneWidget);
    expect(find.text('₹500.00'), findsOneWidget);
    expect(find.text('VIDEO Session - Jay Santoki'), findsOneWidget);
    expect(find.text('+₹2000.00'), findsOneWidget);
  });

  testWidgets('ExpertWithdrawScreen executes dynamic withdrawal and shows Razorpay ref', (tester) async {
    final earningsProvider =
        ExpertEarningsProvider(repository: _FakeEarningsRepository());
    final dashProvider =
        ExpertDashboardProvider(repository: _FakeDashboardRepository());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpertEarningsProvider>.value(
            value: earningsProvider,
          ),
          ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: dashProvider,
          ),
        ],
        child: const MaterialApp(home: ExpertWithdrawScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('₹1500.00'), findsWidgets);
    expect(find.text('UPI (expert@okhdfcbank)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '300');
    await tester.pump();
    expect(find.text('₹300.00'), findsOneWidget);
    expect(find.text('₹1200.00'), findsOneWidget);

    await tester.tap(find.text('Confirm Withdrawal'));
    await tester.pumpAndSettle();

    expect(find.text('Payout Initiated'), findsOneWidget);
    expect(find.textContaining('pout_test_abc123'), findsOneWidget);
    expect(earningsProvider.earningsData?.availableBalance, 1200.0);
  });

  testWidgets('ExpertPayoutHistoryScreen & ExpertPayoutReceiptScreen render official proof', (tester) async {
    final repo = _FakeEarningsRepository();
    await repo.requestWithdrawal(600.0, 'pm_1');
    final earningsProvider = ExpertEarningsProvider(repository: repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<ExpertEarningsProvider>.value(
        value: earningsProvider,
        child: const MaterialApp(home: ExpertPayoutHistoryScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Payout History & Receipts'), findsOneWidget);
    expect(find.text('₹600.00'), findsWidgets);
    expect(find.text('Receipt: EOF-WD-20261125-0099'), findsOneWidget);

    await tester.tap(find.text('View Official Receipt / Proof'));
    await tester.pumpAndSettle();

    expect(find.byType(ExpertPayoutReceiptScreen), findsOneWidget);
    expect(find.text('Official Payout Settlement Receipt'), findsOneWidget);
    expect(find.text('EOF-WD-20261125-0099'), findsOneWidget);
    expect(find.text('Vikramaditya Roy'), findsOneWidget);
    expect(find.text('RZP1234567890'), findsOneWidget);
  });
}
