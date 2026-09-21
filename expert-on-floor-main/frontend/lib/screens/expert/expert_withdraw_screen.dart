import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_earnings_model.dart';
import '../../providers/expert_dashboard_provider.dart';
import '../../providers/expert_earnings_provider.dart';
import 'expert_payout_history_screen.dart';
import 'expert_payout_methods_screen.dart';
import 'expert_payout_receipt_screen.dart';

class ExpertWithdrawScreen extends StatefulWidget {
  const ExpertWithdrawScreen({super.key});

  @override
  State<ExpertWithdrawScreen> createState() => _ExpertWithdrawScreenState();
}

class _ExpertWithdrawScreenState extends State<ExpertWithdrawScreen> {
  final Color primaryGreen = const Color(0xFF0F8C43);
  final Color bgLight = const Color(0xFFFAFBFA);

  String? _selectedMethodId;
  final TextEditingController _amountController = TextEditingController();
  bool _prefilledInitialAmount = false;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<ExpertEarningsProvider>();
      await provider.fetchEarnings();
      if (!mounted) return;
      _syncDefaultsFromProvider(provider);
    });
  }

  void _syncDefaultsFromProvider(ExpertEarningsProvider provider) {
    final available = provider.earningsData?.availableBalance ?? 0.0;
    if (!_prefilledInitialAmount && available > 0 && _amountController.text.isEmpty) {
      _amountController.text = available.toStringAsFixed(2);
      _prefilledInitialAmount = true;
    }

    final methods = provider.payoutMethods;
    if (methods.isNotEmpty &&
        (_selectedMethodId == null ||
            !methods.any((m) => m.id == _selectedMethodId))) {
      final primary = methods.firstWhere(
        (m) => m.isPrimary,
        orElse: () => methods.first,
      );
      setState(() {
        _selectedMethodId = primary.id;
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertEarningsProvider>();
    final earningsData = provider.earningsData;
    final availableBalance = earningsData?.availableBalance ?? 0.0;
    final grossEarned = earningsData?.totalEarned ?? 0.0;
    final methods = provider.payoutMethods;
    final enteredAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, 'Withdraw Funds', 'Powered by Razorpay Payouts'),
            Expanded(
              child: provider.isLoading && earningsData == null
                  ? Center(
                      child: CircularProgressIndicator(color: primaryGreen),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildBalanceCard(availableBalance, grossEarned),
                          const SizedBox(height: 24),
                          const Text(
                            'Amount to Withdraw',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildAmountInput(availableBalance),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.info_outline,
                                  color: AppColors.muted, size: 14),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  availableBalance > 0
                                      ? '0% platform fee • Instant / IMPS settlement via Razorpay.'
                                      : 'Complete paid learner sessions to accumulate withdrawable revenue.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Payout Method',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (methods.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8E1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Text(
                                'No payout account linked yet. Add a Bank Account or UPI ID below to withdraw.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.ink,
                                ),
                              ),
                            )
                          else
                            ...methods.map(
                              (m) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildPayoutMethodCard(m),
                              ),
                            ),
                          _buildAddNewMethodButton(provider),
                          const SizedBox(height: 24),
                          _buildSummaryCard(enteredAmount, availableBalance),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
            ),
            _buildBottomButton(
              provider,
              availableBalance,
              enteredAmount,
              methods,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(double availableBalance, double grossEarned) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryGreen, const Color(0xFF007A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryGreen.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AVAILABLE BALANCE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${availableBalance.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_outlined,
                      color: Colors.white70, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Gross Revenue: ₹${grossEarned.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Razorpay Secured',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountInput(double availableBalance) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          const Text(
            '₹ ',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                hintText: '0.00',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          GestureDetector(
            onTap: availableBalance > 0
                ? () {
                    setState(() {
                      _amountController.text =
                          availableBalance.toStringAsFixed(2);
                    });
                  }
                : null,
            child: Text(
              'MAX',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: availableBalance > 0 ? primaryGreen : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutMethodCard(PayoutMethodItem method) {
    final isSelected = _selectedMethodId == method.id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMethodId = method.id;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF2F9F4) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                isSelected ? primaryGreen : AppColors.line.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFE2F3E9) : bgLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                method.type == 'upi'
                    ? Icons.qr_code_2_rounded
                    : Icons.account_balance,
                color: isSelected ? primaryGreen : AppColors.muted,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          method.displayTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (method.isPrimary) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: primaryGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'PRIMARY',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    method.displaySubtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? primaryGreen : AppColors.line,
                  width: isSelected ? 6 : 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddNewMethodButton(ExpertEarningsProvider provider) {
    return GestureDetector(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const ExpertPayoutMethodsScreen(),
          ),
        );
        if (mounted) {
          await provider.fetchEarnings();
          if (mounted) _syncDefaultsFromProvider(provider);
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(
          painter: _DashedRectPainter(color: AppColors.line),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_circle_outline, color: primaryGreen, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Add / Manage Payout Methods',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(double enteredAmount, double availableBalance) {
    final validAmount = enteredAmount > 0 ? enteredAmount : 0.0;
    final remainingAfter =
        (availableBalance - validAmount).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Settlement Mode',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              Text(
                'Razorpay Instant / IMPS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transfer Fee',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              Text(
                '₹0.00',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Remaining Balance After',
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              Text(
                '₹${remainingAfter.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withValues(alpha: 0.2), height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'You will receive',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '₹${validAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(
    ExpertEarningsProvider provider,
    double availableBalance,
    double enteredAmount,
    List<PayoutMethodItem> methods,
  ) {
    final isSubmitting = provider.isSubmittingWithdrawal;
    final canSubmit = !isSubmitting &&
        availableBalance > 0 &&
        enteredAmount > 0 &&
        enteredAmount <= availableBalance &&
        methods.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: AppColors.line.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: isSubmitting
              ? null
              : () async {
                  if (methods.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Please add a Bank Account or UPI ID before withdrawing.'),
                      ),
                    );
                    return;
                  }
                  if (enteredAmount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a valid withdrawal amount.'),
                      ),
                    );
                    return;
                  }
                  if (enteredAmount > availableBalance) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Amount exceeds available balance (₹${availableBalance.toStringAsFixed(2)}).',
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final methodId = _selectedMethodId ?? methods.first.id;
                  final result =
                      await provider.requestWithdrawal(enteredAmount, methodId);

                  if (!mounted) return;
                  if (result != null) {
                    context.read<ExpertDashboardProvider>().refresh();
                    await showDialog(
                      context: context,
                      builder: (dlgCtx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        title: Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                color: primaryGreen),
                            const SizedBox(width: 8),
                            const Text('Payout Initiated'),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '₹${result.amount.toStringAsFixed(2)} has been sent to ${result.destination}.',
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 10),
                            if (result.razorpayPayoutId != null)
                              Text(
                                'Razorpay Payout ID: ${result.razorpayPayoutId}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.muted),
                              ),
                            if (result.utr != null)
                              Text(
                                'UTR / Ref: ${result.utr}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.muted),
                              ),
                            if (result.remainingBalance != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Remaining Balance: ₹${result.remainingBalance!.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: primaryGreen,
                                ),
                              ),
                            ],
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dlgCtx);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ExpertPayoutReceiptScreen(
                                    withdrawalId: result.withdrawalId,
                                    initialSummary: result,
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              'View Receipt',
                              style: TextStyle(
                                color: primaryGreen,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryGreen,
                            ),
                            onPressed: () => Navigator.pop(dlgCtx),
                            child: const Text(
                              'Done',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (mounted) Navigator.pop(context, true);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          provider.errorMessage ?? 'Withdrawal request failed',
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor:
                canSubmit ? primaryGreen : primaryGreen.withValues(alpha: 0.45),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : const Text(
                  'Confirm Withdrawal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String title, String subtitle) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.ink,
                size: 18,
              ),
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
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Payout History & Receipts',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ExpertPayoutHistoryScreen(),
                ),
              );
            },
            icon: Icon(Icons.history_rounded, color: primaryGreen),
          ),
        ],
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;

  _DashedRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const double dashWidth = 5, dashSpace = 4;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(12),
    );

    final Path path = Path()..addRRect(rrect);

    final PathMetrics pathMetrics = path.computeMetrics();
    for (final PathMetric pathMetric in pathMetrics) {
      double distance = 0.0;
      while (distance < pathMetric.length) {
        canvas.drawPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
