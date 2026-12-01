import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_booking_model.dart';
import '../../providers/expert_dashboard_provider.dart';
import 'expert_availability_screen.dart';
import 'expert_booking_detail_screen.dart';
import 'expert_bookings_screen.dart';
import 'expert_video_session_screen.dart';

class ExpertTodaySessionsScreen extends StatefulWidget {
  const ExpertTodaySessionsScreen({super.key});

  @override
  State<ExpertTodaySessionsScreen> createState() => _ExpertTodaySessionsScreenState();
}

class _ExpertTodaySessionsScreenState extends State<ExpertTodaySessionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertDashboardProvider>().loadDashboard();
      }
    });
  }

  (String time, String meridian) _formatTimeSlot(String timeSlot) {
    if (timeSlot.trim().isEmpty) return ('--', '--');
    try {
      final start = timeSlot.split('-').first.trim();
      final upper = start.toUpperCase();
      if (upper.contains('AM') || upper.contains('PM')) {
        final isPm = upper.contains('PM');
        final clean = upper.replaceAll('AM', '').replaceAll('PM', '').trim();
        final parts = clean.split(':');
        if (parts.isNotEmpty) {
          final hour = int.tryParse(parts[0]) ?? 0;
          final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
          return ('${hour.toString().padLeft(2, '0')}:$minute', isPm ? 'PM' : 'AM');
        }
        return (clean, isPm ? 'PM' : 'AM');
      }
      final parts = start.split(':');
      if (parts.isNotEmpty) {
        final hour24 = int.tryParse(parts[0]) ?? 0;
        final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
        final period = hour24 >= 12 ? 'PM' : 'AM';
        final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
        return ('${hour12.toString().padLeft(2, '0')}:$minute', period);
      }
    } catch (_) {}
    return (timeSlot, '');
  }

  DateTime? _parseSessionStart(ExpertBookingItem session) {
    try {
      final dateParts = session.date.split('-');
      if (dateParts.length < 3) return null;
      final year = int.tryParse(dateParts[0]) ?? DateTime.now().year;
      final month = int.tryParse(dateParts[1]) ?? DateTime.now().month;
      final day = int.tryParse(dateParts[2]) ?? DateTime.now().day;

      final startSlot = session.timeSlot.split('-').first.trim();
      final upper = startSlot.toUpperCase();
      final isPm = upper.contains('PM');
      final isAm = upper.contains('AM');
      final cleanTime = upper.replaceAll('AM', '').replaceAll('PM', '').trim();
      final timeParts = cleanTime.split(':');
      if (timeParts.isEmpty) return null;

      var hour = int.tryParse(timeParts[0]) ?? 0;
      final minute = timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0;
      if (isPm && hour < 12) hour += 12;
      if (isAm && hour == 12) hour = 0;

      return DateTime(year, month, day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  bool _isSessionOngoing(ExpertBookingItem session, DateTime now) {
    final status = session.bookingStatus.toUpperCase();
    final isConfirmedOrInProgress = session.isConfirmed || status == 'IN_PROGRESS';
    if (!isConfirmedOrInProgress) return false;

    final start = _parseSessionStart(session);
    if (start == null) return false;

    final duration = session.durationMinutes > 0 ? session.durationMinutes : 45;
    final end = start.add(Duration(minutes: duration));

    // Active window: from 5 minutes before scheduled start up to 5 minutes after scheduled end
    final windowStart = start.subtract(const Duration(minutes: 5));
    final windowEnd = end.add(const Duration(minutes: 5));

    return !now.isBefore(windowStart) && !now.isAfter(windowEnd);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpertDashboardProvider>();
    final todaySessions = provider.todaySessions;

    final totalSlotsStr = todaySessions.length.toString().padLeft(2, '0');
    final totalMinutes = todaySessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final totalHours = (totalMinutes / 60.0).toStringAsFixed(1);
    final totalEstEarnings = todaySessions
        .fold<double>(0.0, (sum, s) => sum + s.amount)
        .toStringAsFixed(0);

    final now = DateTime.now();
    ExpertBookingItem? ongoingSession;
    for (final s in todaySessions) {
      if (_isSessionOngoing(s, now)) {
        ongoingSession = s;
        break;
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, "Today's Sessions", 'Manage your daily schedule'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => context.read<ExpertDashboardProvider>().refresh(),
                color: const Color(0xFF0F8C43),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Focus Card
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Today's Focus",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  "Sessions Today",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  totalSlotsStr,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const Text(
                                  "Total Slots",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Hours & Earnings
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.line),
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
                                    "Total Hours",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: "$totalHours ",
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const TextSpan(
                                          text: "hrs",
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.line),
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
                                    "Est. Earnings",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: "₹$totalEstEarnings ",
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const TextSpan(
                                          text: "net",
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Ongoing Session Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Ongoing Session",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          if (ongoingSession != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEAEA),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    "LIVE",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Ongoing Session Card or Fallback Banner
                      if (ongoingSession != null)
                        _buildOngoingSessionCard(context, ongoingSession, now)
                      else
                        _buildNoOngoingSessionCard(),

                      const SizedBox(height: 24),

                      // Today's Schedule Section
                      const Text(
                        "Today's Schedule",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (todaySessions.isNotEmpty) ...[
                        for (final s in todaySessions) ...[
                          Builder(
                            builder: (context) {
                              final (timePart, meridianPart) = _formatTimeSlot(s.timeSlot);
                              return _buildScheduleCard(
                                time: timePart,
                                meridian: meridianPart,
                                name: s.learner?.name ?? 'Learner',
                                topic: s.topic != null && s.topic!.isNotEmpty
                                    ? s.topic!
                                    : s.sessionType,
                                duration: "${s.durationMinutes}m",
                                isLocked: !s.isConfirmed,
                                avatarUrl: s.learner?.profileImage,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ExpertBookingDetailScreen(
                                        data: ExpertBookingData.fromBookingItem(s),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ] else ...[
                        _buildEmptyScheduleState(),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 80), // Padding for bottom button
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ExpertAvailabilityScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              "Schedule New Session",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F8C43),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOngoingSessionCard(
    BuildContext context,
    ExpertBookingItem session,
    DateTime now,
  ) {
    final start = _parseSessionStart(session);
    final isStarted = start != null && now.isAfter(start);
    final timeDiff = start != null
        ? (isStarted ? now.difference(start).inMinutes : start.difference(now).inMinutes)
        : 0;
    final timeText = isStarted
        ? (timeDiff == 0 ? "Started just now" : "Started ${timeDiff}m ago")
        : "Starts in ${timeDiff}m";

    final learnerName = session.learner?.name ?? 'Learner';
    final topic = session.topic != null && session.topic!.isNotEmpty
        ? session.topic!
        : session.sessionType;
    final profileImage = session.learner?.profileImage;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F8C43),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white24,
                backgroundImage: (profileImage != null && profileImage.isNotEmpty)
                    ? NetworkImage(profileImage)
                    : null,
                child: (profileImage == null || profileImage.isEmpty)
                    ? Text(
                        learnerName.isNotEmpty ? learnerName.characters.first.toUpperCase() : 'L',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      learnerName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      topic,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.access_time, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                timeText,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.videocam_outlined, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(
                session.sessionType.isNotEmpty ? session.sessionType.toUpperCase() : "VIDEO HD",
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpertVideoSessionScreen(
                      menteeName: learnerName,
                      sessionTitle: topic,
                      menteeAvatar: profileImage ?? '',
                      bookingId: session.id,
                      participantId: session.learnerId.toString(),
                      isCaller: true,
                      isVideoCall: !session.sessionType
                          .toLowerCase()
                          .contains('audio'),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.videocam_rounded, color: Color(0xFF0F8C43), size: 20),
              label: const Text(
                "Join Now",
                style: TextStyle(
                  color: Color(0xFF0F8C43),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoOngoingSessionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE2F3E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: Color(0xFF0F8C43),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "No Session Currently Ongoing",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  "You have no active appointments right now. Check your schedule below.",
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyScheduleState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFE2F3E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_today_outlined,
              color: Color(0xFF0F8C43),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            "No Sessions Scheduled Today",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "You have no appointments scheduled for today.\nManage your available slots to open more sessions.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard({
    required String time,
    required String meridian,
    required String name,
    required String topic,
    required String duration,
    required bool isLocked,
    String? avatarUrl,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6F4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isLocked ? AppColors.muted : AppColors.ink,
                    ),
                  ),
                  if (meridian.isNotEmpty)
                    Text(
                      meridian,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isLocked ? AppColors.muted : AppColors.ink,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE2F3E9),
              backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                  ? NetworkImage(avatarUrl)
                  : null,
              child: (avatarUrl == null || avatarUrl.isEmpty)
                  ? Text(
                      name.isNotEmpty ? name.characters.first.toUpperCase() : 'L',
                      style: const TextStyle(
                        color: Color(0xFF0F8C43),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isLocked ? AppColors.muted : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    topic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isLocked ? const Color(0xFFF0F0F0) : const Color(0xFFE2F3E9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                duration,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isLocked ? AppColors.muted : const Color(0xFF0F8C43),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isLocked ? Icons.lock_outline : Icons.chevron_right,
              color: AppColors.muted,
              size: 18,
            ),
          ],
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
        ],
      ),
    );
  }
}
