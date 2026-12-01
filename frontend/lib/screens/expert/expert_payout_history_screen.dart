import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_earnings_model.dart';
import '../../providers/expert_earnings_provider.dart';
import 'expert_payout_receipt_screen.dart';

class ExpertPayoutHistoryScreen extends StatefulWidget {
  const ExpertPayoutHistoryScreen({super.key});

  @override
  State<ExpertPayoutHistoryScreen> createState() =>
      _ExpertPayoutHistoryScreenState();
}

class _ExpertPayoutHistoryScreenState extends State<ExpertPayoutHistoryScreen> {
  final Color primaryGreen = const Color(0xFF0F8C43);
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertEarningsProvider>().fetchWithdrawalsHistory();
      }
    });
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertEarningsProvider>();
    final all = provider.withdrawalsHistory;
    final filtered = _statusFilter == 'all'
        ? all
        : all
            .where((w) => w.status.toLowerCase() == _statusFilter)
            .toList();

    final totalWithdrawn = all
        .where((w) => w.status.toLowerCase() != 'failed')
        .fold<double>(0.0, (sum, w) => sum + w.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.ink,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Payout History & Receipts',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.line, height: 1),
        ),
      ),
      body: SafeArea(
        child: provider.isLoading && all.isEmpty
            ? Center(child: CircularProgressIndicator(color: primaryGreen))
            : RefreshIndicator(
                color: primaryGreen,
                onRefresh: () => provider.fetchWithdrawalsHistory(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  children: [
                    _buildSummaryBanner(all.length, totalWithdrawn),
                    const SizedBox(height: 16),
                    _buildFilterRow(),
                    const SizedBox(height: 16),
                    if (provider.errorMessage != null && all.isEmpty)
                      Center(
                        child: Column(
                          children: [
                            Text(
                              provider.errorMessage!,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () => provider.fetchWithdrawalsHistory(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.receipt_long_outlined,
                                size: 46, color: AppColors.muted),
                            SizedBox(height: 12),
                            Text(
                              'No payouts found',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'When you withdraw available funds via Razorpay, your payout history and official receipts appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filtered.map(_buildPayoutCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSummaryBanner(int count, double totalAmount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryGreen, const Color(0xFF007A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TOTAL PAYOUTS SETTLED',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  count == 1 ? 'Payout' : 'Payouts',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    const filters = [
      {'key': 'all', 'label': 'All'},
      {'key': 'processed', 'label': 'Processed'},
      {'key': 'processing', 'label': 'Processing'},
      {'key': 'failed', 'label': 'Failed'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _statusFilter == f['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: isSelected,
              label: Text(f['label']!),
              selectedColor: const Color(0xFFE2F3E9),
              labelStyle: TextStyle(
                color: isSelected ? primaryGreen : AppColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
              onSelected: (_) {
                setState(() {
                  _statusFilter = f['key']!;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPayoutCard(WithdrawalResult item) {
    final statusLower = item.status.toLowerCase();
    final Color statusBg;
    final Color statusFg;
    if (statusLower == 'processed') {
      statusBg = const Color(0xFFE2F3E9);
      statusFg = primaryGreen;
    } else if (statusLower == 'failed') {
      statusBg = const Color(0xFFFFEAEA);
      statusFg = const Color(0xFFD32F2F);
    } else {
      statusBg = const Color(0xFFFFF8E1);
      statusFg = Colors.orange[800]!;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₹${item.amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.destination,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatDate(item.requestedAt),
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.receiptNumber != null)
                  Text(
                    'Receipt: ${item.receiptNumber}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                if (item.razorpayPayoutId != null)
                  Text(
                    'Razorpay Ref: ${item.razorpayPayoutId}',
                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                if (item.utr != null)
                  Text(
                    'UTR: ${item.utr}',
                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpertPayoutReceiptScreen(
                      withdrawalId: item.withdrawalId,
                      initialSummary: item,
                    ),
                  ),
                );
              },
              icon: Icon(Icons.receipt_long_rounded,
                  size: 16, color: primaryGreen),
              label: Text(
                'View Official Receipt / Proof',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primaryGreen,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: primaryGreen.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
