import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_analytics_model.dart';
import '../../providers/expert_analytics_provider.dart';

class ExpertBookingAnalyticsScreen extends StatefulWidget {
  const ExpertBookingAnalyticsScreen({super.key});

  @override
  State<ExpertBookingAnalyticsScreen> createState() =>
      _ExpertBookingAnalyticsScreenState();
}

class _ExpertBookingAnalyticsScreenState
    extends State<ExpertBookingAnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertAnalyticsProvider>().fetchAnalytics();
      }
    });
  }

  Future<void> _pickCustomRange(ExpertAnalyticsProvider provider) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365 * 2)),
      lastDate: now.add(const Duration(days: 90)),
      initialDateRange: provider.customDateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 29)),
            end: now,
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryDark,
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      await provider.setCustomDateRange(picked);
    }
  }

  String _formatSlotDisplay(String? slot) {
    if (slot == null || slot.isEmpty) return 'N/A';
    final parts = slot.split(':');
    if (parts.length < 2) return slot;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts[1];
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$displayH:$m $period';
  }

  void _showDetailedInsightsSheet(ExpertBookingAnalyticsData data) {
    final summary = data.summary;
    final status = data.statusBreakdown;
    final insights = data.insights;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Detailed Performance Insights',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data.startDate != null && data.endDate != null
                    ? 'Period: ${data.startDate} to ${data.endDate}'
                    : 'All-time performance breakdown',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              _insightRow(
                Icons.currency_rupee_rounded,
                'Total Revenue (Paid)',
                '₹${summary.totalRevenue}',
                AppColors.primaryDark,
              ),
              _insightRow(
                Icons.payments_outlined,
                'Avg Revenue per Session',
                '₹${insights.avgRevenuePerSession}',
                AppColors.primary,
              ),
              _insightRow(
                Icons.people_outline_rounded,
                'Unique / Repeat Learners',
                '${summary.uniqueLearners} unique • ${summary.repeatLearners} repeat (${summary.repeatLearnerRate.toStringAsFixed(0)}%)',
                Colors.indigo,
              ),
              _insightRow(
                Icons.task_alt_rounded,
                'Session Completion Rate',
                '${summary.completionRate.toStringAsFixed(1)}%',
                const Color(0xFF0F8C43),
              ),
              _insightRow(
                Icons.schedule_rounded,
                'Peak Booking Time',
                _formatSlotDisplay(insights.peakTimeSlot),
                Colors.orange[800]!,
              ),
              _insightRow(
                Icons.calendar_view_week_rounded,
                'Busiest Day of Week',
                insights.peakWeekday ?? 'N/A',
                Colors.teal,
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.line),
              const SizedBox(height: 14),
              const Text(
                'Status Distribution',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _statusMiniPill(
                      'Completed', status.completed, const Color(0xFFE2F3E9), AppColors.primaryDark),
                  const SizedBox(width: 8),
                  _statusMiniPill(
                      'Confirmed', status.confirmed, const Color(0xFFE3F2FD), Colors.blue[800]!),
                  const SizedBox(width: 8),
                  _statusMiniPill(
                      'Pending', status.pending, const Color(0xFFFFF8E1), Colors.orange[800]!),
                  const SizedBox(width: 8),
                  _statusMiniPill(
                      'Cancelled', status.cancelledOrRejected, const Color(0xFFFFEAEA), const Color(0xFFD32F2F)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _insightRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusMiniPill(String label, int count, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertAnalyticsProvider>();
    final data = provider.analyticsData;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, 'Booking Analytics', 'View your session metrics'),
            Expanded(
              child: provider.isLoading && data == null
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryDark,
                      ),
                    )
                  : provider.errorMessage != null && data == null
                      ? _buildErrorState(provider)
                      : RefreshIndicator(
                          color: AppColors.primaryDark,
                          onRefresh: () => provider.fetchAnalytics(),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (provider.errorMessage != null)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFEAEA),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      provider.errorMessage!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFFD32F2F),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Optimize your availability and track your\nperformance growth.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.muted,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _buildRangeControls(provider, data),
                                const SizedBox(height: 24),
                                if (data != null) ...[
                                  _buildSummaryCards(data),
                                  const SizedBox(height: 24),
                                  _buildBarChartCard(data),
                                  const SizedBox(height: 24),
                                  _buildSessionTypeCard(data),
                                ],
                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ExpertAnalyticsProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.analytics_outlined, size: 52, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              provider.errorMessage ?? 'Failed to load analytics',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => provider.fetchAnalytics(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeControls(
    ExpertAnalyticsProvider provider,
    ExpertBookingAnalyticsData? data,
  ) {
    final is30d = provider.selectedRange == '30d';
    final is90d = provider.selectedRange == '90d';
    final isCustom = provider.selectedRange == 'custom';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 42,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => provider.setRange('30d'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: is30d
                                ? AppColors.primaryDark
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Last 30 Days',
                            style: TextStyle(
                              color: is30d ? Colors.white : AppColors.muted,
                              fontWeight:
                                  is30d ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => provider.setRange('90d'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: is90d
                                ? AppColors.primaryDark
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Last Quarter',
                            style: TextStyle(
                              color: is90d ? Colors.white : AppColors.muted,
                              fontWeight:
                                  is90d ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _pickCustomRange(provider),
              child: Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: isCustom ? AppColors.primaryDark : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCustom ? AppColors.primaryDark : AppColors.line,
                  ),
                ),
                child: Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: isCustom ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ],
        ),
        if (isCustom && data?.startDate != null && data?.endDate != null) ...[
          const SizedBox(height: 8),
          Text(
            'Custom Range: ${data!.startDate} to ${data.endDate}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCards(ExpertBookingAnalyticsData data) {
    final summary = data.summary;
    final growth = summary.growthPercent;
    String growthText;
    Color growthColor = AppColors.primaryDark;
    if (growth == null) {
      growthText = summary.totalBookings > 0
          ? '${summary.uniqueLearners} unique learners'
          : 'No bookings in this period';
      growthColor = AppColors.muted;
    } else if (growth > 0) {
      growthText = '↗ +${growth.toStringAsFixed(1)}% vs previous period';
    } else if (growth < 0) {
      growthText = '↘ ${growth.toStringAsFixed(1)}% vs previous period';
      growthColor = const Color(0xFFC62828);
    } else {
      growthText = '→ No change vs previous period';
      growthColor = AppColors.muted;
    }

    final accRate = summary.acceptanceRate;
    String accBadge;
    Color accColor = AppColors.primaryDark;
    if (summary.totalBookings == 0) {
      accBadge = 'No decided requests yet';
      accColor = AppColors.muted;
    } else if (accRate >= 85) {
      accBadge = 'Industry High • ${summary.completionRate.toStringAsFixed(0)}% completed';
    } else if (accRate >= 65) {
      accBadge = 'Healthy • ${summary.completionRate.toStringAsFixed(0)}% completed';
    } else {
      accBadge = 'Review pending requests';
      accColor = Colors.orange[800]!;
    }

    return Column(
      children: [
        _buildMetricCard(
          icon: Icons.calendar_today,
          iconBgColor: const Color(0xFFC8E6C9),
          iconColor: AppColors.primaryDark,
          title: 'Total Bookings',
          value: '${summary.totalBookings}',
          subtitleText: growthText,
          subtitleColor: growthColor,
        ),
        const SizedBox(height: 16),
        _buildMetricCard(
          icon: Icons.verified_outlined,
          iconBgColor: const Color(0xFF69F0AE),
          iconColor: Colors.black87,
          title: 'Acceptance Rate',
          value: '${accRate.toStringAsFixed(accRate % 1 == 0 ? 0 : 1)}%',
          subtitleText: accBadge,
          subtitleColor: accColor,
          subtitleIcon: Icons.check_circle_outline,
        ),
        const SizedBox(height: 16),
        _buildMetricCard(
          icon: Icons.timer_outlined,
          iconBgColor: const Color(0xFFFFCDD2),
          iconColor: const Color(0xFFC62828),
          title: 'Average Duration',
          value: '${summary.averageDurationMinutes} min',
          subtitleText: summary.totalRevenue > 0
              ? '₹${summary.totalRevenue} earned in period'
              : 'Optimized for value',
          subtitleColor: AppColors.muted,
          subtitleIcon: Icons.info_outline,
        ),
      ],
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
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitleText,
    required Color subtitleColor,
    IconData? subtitleIcon,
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
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (subtitleIcon != null) ...[
                      Icon(subtitleIcon, color: subtitleColor, size: 12),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: subtitleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard(ExpertBookingAnalyticsData data) {
    final timeline = data.timeline;
    final maxCount = timeline.fold<int>(
      0,
      (prev, item) => item.count > prev ? item.count : prev,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
              Text(
                data.range == '90d'
                    ? 'Sessions per Month'
                    : 'Sessions per Week',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              GestureDetector(
                onTap: () => _showDetailedInsightsSheet(data),
                child: const Icon(Icons.more_horiz, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (timeline.isEmpty || maxCount == 0)
            SizedBox(
              height: 140,
              child: Center(
                child: Text(
                  'No session activity recorded in this window',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            )
          else
            SizedBox(
              height: 170,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: timeline.map((pt) {
                  final barHeight = maxCount > 0
                      ? ((pt.count / maxCount) * 110).clamp(10.0, 110.0)
                      : 10.0;
                  return _buildBar(
                    pt.label,
                    pt.count,
                    pt.count == 0 ? 6.0 : barHeight,
                    pt.isPeak,
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBar(String label, int count, double height, bool isActive) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive ? AppColors.primaryDark : AppColors.muted,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 40,
          height: height,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primaryDark : const Color(0xFFC8E6C9),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(6),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.muted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSessionTypeCard(ExpertBookingAnalyticsData data) {
    final items = data.sessionTypeBreakdown;
    final colors = {
      'video': AppColors.primaryDark,
      'audio': const Color(0xFF81C784),
      'chat': const Color(0xFF64B5F6),
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          const Text(
            'Session Format Breakdown',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 20),
          ...items.map((item) {
            final pctFraction = (item.percentage / 100.0).clamp(0.0, 1.0);
            final pctDisplay = item.percentage % 1 == 0
                ? '${item.percentage.toInt()}%'
                : '${item.percentage.toStringAsFixed(1)}%';
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildBreakdownRow(
                '${item.label} (${item.count})',
                pctDisplay,
                pctFraction,
                colors[item.type] ?? AppColors.primaryDark,
              ),
            );
          }),
          const SizedBox(height: 4),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => _showDetailedInsightsSheet(data),
            child: const Row(
              children: [
                Text(
                  'View Detailed Insights',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(
    String title,
    String percentage,
    double fraction,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            Text(
              percentage,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              height: 6,
              width: constraints.maxWidth,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F0F0),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: constraints.maxWidth * fraction,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
