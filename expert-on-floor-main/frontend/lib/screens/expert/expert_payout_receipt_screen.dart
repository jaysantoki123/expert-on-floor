import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_earnings_model.dart';
import '../../providers/expert_earnings_provider.dart';

class ExpertPayoutReceiptScreen extends StatefulWidget {
  final String withdrawalId;
  final WithdrawalResult? initialSummary;

  const ExpertPayoutReceiptScreen({
    super.key,
    required this.withdrawalId,
    this.initialSummary,
  });

  @override
  State<ExpertPayoutReceiptScreen> createState() =>
      _ExpertPayoutReceiptScreenState();
}

class _ExpertPayoutReceiptScreenState extends State<ExpertPayoutReceiptScreen> {
  final Color primaryGreen = const Color(0xFF0F8C43);

  bool _isLoading = true;
  String? _error;
  PayoutReceiptData? _receipt;

  @override
  void initState() {
    super.initState();
    _loadReceipt();
  }

  Future<void> _loadReceipt() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final provider = context.read<ExpertEarningsProvider>();
    final fetched = await provider.fetchWithdrawalReceipt(widget.withdrawalId);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (fetched != null) {
        _receipt = fetched;
      } else {
        _error = provider.errorMessage ?? 'Unable to load payout receipt';
      }
    });
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.initialSummary;
    final receipt = _receipt;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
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
          'Payout Receipt',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (receipt != null)
            IconButton(
              tooltip: 'Copy Receipt Proof',
              icon: Icon(Icons.copy_all_rounded, color: primaryGreen),
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(text: receipt.toFormattedProofText()),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Copied official receipt ${receipt.receiptNumber} to clipboard',
                    ),
                    backgroundColor: primaryGreen,
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: primaryGreen))
            : _error != null && receipt == null && summary == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.receipt_long_outlined,
                              size: 48, color: AppColors.muted),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadReceipt,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryGreen,
                            ),
                            child: const Text('Retry',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildReceiptCard(receipt, summary),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final text = receipt?.toFormattedProofText() ??
                                  'Receipt #${summary?.receiptNumber ?? widget.withdrawalId} - ₹${(summary?.amount ?? 0).toStringAsFixed(2)} to ${summary?.destination ?? ''} (Ref: ${summary?.razorpayPayoutId ?? ''})';
                              Clipboard.setData(ClipboardData(text: text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                      'Official payout proof copied to clipboard!'),
                                  backgroundColor: primaryGreen,
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded,
                                color: Colors.white, size: 18),
                            label: const Text(
                              'Copy Official Settlement Proof',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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

  Widget _buildReceiptCard(
    PayoutReceiptData? receipt,
    WithdrawalResult? summary,
  ) {
    final amount = receipt?.netAmount ?? summary?.netAmount ?? 0.0;
    final grossAmount = receipt?.amount ?? summary?.amount ?? amount;
    final fee = receipt?.fee ?? summary?.fee ?? 0.0;
    final status = (receipt?.status ?? summary?.status ?? 'processed').toUpperCase();
    final receiptNo = receipt?.receiptNumber ??
        summary?.receiptNumber ??
        'EOF-WD-${widget.withdrawalId}';
    final destination = receipt?.destination ?? summary?.destination ?? '';
    final payoutId = receipt?.razorpayPayoutId ?? summary?.razorpayPayoutId;
    final utr = receipt?.utr ?? summary?.utr;
    final mode = receipt?.gatewayMode ?? summary?.gatewayMode ?? 'razorpay_test_sandbox';
    final requestedAt = receipt?.requestedAt ?? summary?.requestedAt;
    final isSuccess = status == 'PROCESSED';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Green Stamp Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryGreen,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(19),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expert on Floor',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Official Payout Settlement Receipt',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSuccess
                                ? Icons.verified_rounded
                                : Icons.schedule_rounded,
                            size: 14,
                            color: isSuccess ? primaryGreen : Colors.orange[800],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isSuccess ? primaryGreen : Colors.orange[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'NET SETTLED AMOUNT',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          // Receipt Details Body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _receiptRow('Receipt Number', receiptNo, isBold: true),
                _receiptRow('Withdrawal ID', '#${widget.withdrawalId}'),
                _receiptRow('Date & Time', _formatDateTime(requestedAt)),
                if (receipt?.expertName != null)
                  _receiptRow('Recipient (Expert)', receipt!.expertName!),
                if (receipt?.expertEmail != null)
                  _receiptRow('Email', receipt!.expertEmail!),
                const Divider(height: 24, color: AppColors.line),
                _receiptRow(
                  'Gross Withdrawal',
                  '₹${grossAmount.toStringAsFixed(2)}',
                ),
                _receiptRow('Platform Transfer Fee', '₹${fee.toStringAsFixed(2)}'),
                _receiptRow(
                  'Net Payout Amount',
                  '₹${amount.toStringAsFixed(2)}',
                  isBold: true,
                ),
                const Divider(height: 24, color: AppColors.line),
                _receiptRow('Destination Account', destination),
                if (receipt?.payoutMethod?.ifscCode != null)
                  _receiptRow('IFSC Code', receipt!.payoutMethod!.ifscCode!),
                _receiptRow(
                  'Settlement Gateway',
                  mode == 'razorpayx_live'
                      ? 'RazorpayX Live'
                      : 'Razorpay (Test Sandbox)',
                ),
                if (payoutId != null && payoutId.isNotEmpty)
                  _receiptRow('Razorpay Payout ID', payoutId),
                if (utr != null && utr.isNotEmpty)
                  _receiptRow('UTR / Bank Reference', utr, isBold: true),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F9F4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 16, color: primaryGreen),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'This digitally generated receipt serves as official proof of payout from Expert on Floor.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
