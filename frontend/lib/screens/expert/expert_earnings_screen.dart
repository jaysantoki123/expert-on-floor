import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_earnings_model.dart';
import '../../providers/expert_dashboard_provider.dart';
import '../../providers/expert_earnings_provider.dart';
import 'expert_payout_history_screen.dart';
import 'expert_payout_methods_screen.dart';
import 'expert_payout_receipt_screen.dart';
import 'expert_withdraw_screen.dart';

class ExpertEarningsScreen extends StatefulWidget {
  const ExpertEarningsScreen({super.key});

  @override
  State<ExpertEarningsScreen> createState() => _ExpertEarningsScreenState();
}

class _ExpertEarningsScreenState extends State<ExpertEarningsScreen> {
  bool _showAllTransactions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertEarningsProvider>().fetchEarnings();
      }
    });
  }

  Future<void> _refreshAll() async {
    await context.read<ExpertEarningsProvider>().fetchEarnings();
    if (mounted) {
      context.read<ExpertDashboardProvider>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertEarningsProvider>();
    final earningsData = provider.earningsData;

    final availableBalance = earningsData != null
        ? '₹${earningsData.availableBalance.toStringAsFixed(2)}'
        : '₹0.00';
    final totalEarned = earningsData != null
        ? '₹${earningsData.totalEarned.toStringAsFixed(2)}'
        : '₹0.00';
    final withdrawnAmount = earningsData != null
        ? '₹${earningsData.withdrawnAmount.toStringAsFixed(2)}'
        : '₹0.00';
    final avgSession = earningsData != null
        ? '₹${earningsData.avgSessionValue.toStringAsFixed(2)}'
        : '₹0.00';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: provider.isLoading && earningsData == null
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppColors.primary),
                      )
                    : provider.errorMessage != null && earningsData == null
                        ? _buildErrorState(provider)
                        : RefreshIndicator(
                            onRefresh: _refreshAll,
                            color: AppColors.primary,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.only(
                                left: 20,
                                right: 20,
                                bottom: 100,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  _buildBalanceCard(
                                    availableBalance,
                                    earningsData?.availableBalance ?? 0.0,
                                  ),
                                  const SizedBox(height: 20),
                                  _buildMetricCard(
                                    icon: Icons.payments_rounded,
                                    title: 'Gross Revenue Earned',
                                    amount: totalEarned,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildMetricCard(
                                    icon: Icons.account_balance_wallet_outlined,
                                    title: 'Total Withdrawn',
                                    amount: withdrawnAmount,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildMetricCard(
                                    icon: Icons.trending_up_rounded,
                                    title: 'Avg. Session Value',
                                    amount: avgSession,
                                  ),
                                  const SizedBox(height: 24),
                                  _buildChartSection(earningsData),
                                  const SizedBox(height: 24),
                                  _buildTransactionsSection(earningsData),
                                ],
                              ),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ExpertEarningsProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.account_balance_wallet_outlined,
                size: 52, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              provider.errorMessage ?? 'Failed to load earnings',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => provider.fetchEarnings(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(String totalBalance, double numericBalance) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Available Balance (Withdrawable)',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            totalBalance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final withdrew = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ExpertWithdrawScreen(),
                      ),
                    );
                    if (withdrew == true && mounted) {
                      await _refreshAll();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    numericBalance > 0 ? 'Withdraw Money' : 'Withdraw Funds',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ExpertPayoutMethodsScreen(),
                    ),
                  );
                  if (mounted) {
                    context.read<ExpertEarningsProvider>().fetchEarnings();
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Payout Info',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String title,
    required String amount,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(ExpertEarningsData? earningsData) {
    final months = earningsData?.monthlyEarnings ?? const [];
    final maxAmount = months.fold<double>(
      0.0,
      (prev, item) => item.amount > prev ? item.amount : prev,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Monthly Earnings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Last 6 Months',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (months.isEmpty || maxAmount <= 0)
            const SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'No session earnings recorded yet',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 150,
              child: Stack(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(4, (index) {
                      return Container(
                        height: 1,
                        color: AppColors.line.withValues(alpha: 0.3),
                      );
                    }),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: months.map((m) {
                      final ratio = maxAmount > 0 ? (m.amount / maxAmount) : 0.0;
                      return _buildChartBar(
                        ratio,
                        m.amount,
                        isPeak: m.amount == maxAmount && m.amount > 0,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: months
                  .map(
                    (m) => Text(
                      m.month,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChartBar(double fillRatio, double amount, {bool isPeak = false}) {
    final barHeight = amount > 0 ? (115 * fillRatio).clamp(8.0, 115.0) : 4.0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (amount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '₹${amount.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isPeak ? FontWeight.w800 : FontWeight.w600,
                color: isPeak ? AppColors.primary : AppColors.muted,
              ),
            ),
          ),
        Container(
          width: 24,
          height: barHeight,
          decoration: BoxDecoration(
            color: isPeak
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.45),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsSection(ExpertEarningsData? earningsData) {
    final allTx = earningsData?.recentTransactions ?? const [];
    final displayedTx = _showAllTransactions ? allTx : allTx.take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExpertPayoutHistoryScreen(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Payout Receipts',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (allTx.length > 5) ...[
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _showAllTransactions = !_showAllTransactions;
                            });
                          },
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _showAllTransactions ? 'Less' : 'All',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
          ),
          const Divider(height: 1, color: AppColors.line),
          if (displayedTx.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(
                child: Text(
                  'No credits or withdrawals yet. Completed paid sessions appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            )
          else
            ...List.generate(displayedTx.length, (idx) {
              final tx = displayedTx[idx];
              final isCredit = tx.type.toLowerCase() == 'credit';
              final withdrawalId = !isCredit && tx.id.startsWith('wd_')
                  ? tx.id.substring(3)
                  : null;
              return Column(
                children: [
                  InkWell(
                    onTap: withdrawalId != null
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ExpertPayoutReceiptScreen(
                                  withdrawalId: withdrawalId,
                                ),
                              ),
                            );
                          }
                        : null,
                    child: _buildTransactionItem(
                      title: tx.title,
                      date: tx.utr != null
                          ? '${tx.date} • UTR: ${tx.utr} • Tap for Receipt'
                          : tx.date,
                      amount:
                          '${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(2)}',
                      isPositive: isCredit,
                      icon: isCredit
                          ? Icons.video_call_rounded
                          : Icons.account_balance_rounded,
                    ),
                  ),
                  if (idx < displayedTx.length - 1)
                    const Divider(
                      height: 1,
                      color: AppColors.line,
                      indent: 20,
                      endIndent: 20,
                    ),
                ],
              );
            }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildTransactionItem({
    required String title,
    required String date,
    required String amount,
    required bool isPositive,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isPositive
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFEF2F2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 18,
              color: isPositive
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFEF4444),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isPositive
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFEF4444),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: Colors.white,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Earnings',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              letterSpacing: -0.4,
            ),
          ),
          Text(
            'Track your income and Razorpay payouts',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
