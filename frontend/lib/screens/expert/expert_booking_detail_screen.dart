import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/expert_bookings_provider.dart';
import 'expert_bookings_screen.dart'; // Needed for ExpertBookingData
import 'expert_video_session_screen.dart';
import 'expert_session_notes_screen.dart';
import '../../utils/chat_navigation_helper.dart';

class ExpertBookingDetailScreen extends StatelessWidget {
  final ExpertBookingData data;

  const ExpertBookingDetailScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF0F8C43);
    const bgLight = Color(0xFFFAFBFA);

    return Scaffold(
      backgroundColor: bgLight,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, 'Booking Details', 'Review learner request'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    // Profile Card
                    _buildProfileCard(context, primaryGreen),
                    const SizedBox(height: 16),

                    // Topic Details Card
                    _buildTopicCard(primaryGreen),
                    const SizedBox(height: 16),

                    // Schedule Card
                    _buildScheduleCard(primaryGreen),
                    const SizedBox(height: 16),

                    // Financial Summary Card
                    _buildFinancialCard(primaryGreen),
                    const SizedBox(height: 24),

                    // Action Buttons
                    _buildActionButtons(context, primaryGreen),
                    const SizedBox(height: 24),

                    // Footer Guidance Note
                    const Text(
                      "By accepting, you agree to show up 5 minutes early.\nDeclining multiple sessions within 24 hours may affect your ranking.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, Color primaryGreen) {
    final avatarUrl = data.avatarUrl;
    final hasValidAvatar = avatarUrl.isNotEmpty && !avatarUrl.contains('example.com');
    final initialLetter = data.learnerName.isNotEmpty
        ? data.learnerName[0].toUpperCase()
        : 'L';

    return Container(
      width: double.infinity,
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
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line, width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: hasValidAvatar
                      ? Image.network(
                          avatarUrl,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => Center(
                            child: Text(
                              initialLetter,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: primaryGreen,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initialLetter,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: primaryGreen,
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                bottom: -10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8E6C9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    "Learner",
                    style: TextStyle(
                      color: Color(0xFF2E7D32),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            data.learnerName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          if (data.learnerEmail != null && data.learnerEmail!.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.email_outlined,
                  color: AppColors.muted,
                  size: 13,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    data.learnerEmail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '1-on-1 ${data.sessionType.toUpperCase()} Mentorship',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                if (data.learnerId != null) {
                  openChatWithUser(context, data.learnerId!);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Learner chat ID unavailable.')),
                  );
                }
              },
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: Colors.white,
                size: 17,
              ),
              label: Text(
                "Message ${data.learnerName}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                elevation: 0,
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

  Widget _buildTopicCard(Color primaryGreen) {
    Color statusBgColor = Colors.white.withValues(alpha: 0.2);
    Color statusTextColor = Colors.white;
    String statusDisplay = data.status.toUpperCase();

    if (data.status.toUpperCase() == 'PENDING') {
      statusBgColor = const Color(0xFFF59E0B).withValues(alpha: 0.25);
      statusTextColor = const Color(0xFFFDE68A);
      statusDisplay = 'PENDING APPROVAL';
    } else if (data.status.toUpperCase() == 'PAYMENT_PENDING') {
      statusBgColor = const Color(0xFFF59E0B).withValues(alpha: 0.25);
      statusTextColor = const Color(0xFFFDE68A);
      statusDisplay = 'AWAITING PAYMENT';
    } else if (data.status.toUpperCase() == 'CONFIRMED') {
      statusBgColor = const Color(0xFF22C55E).withValues(alpha: 0.25);
      statusTextColor = const Color(0xFFBBF7D0);
      statusDisplay = 'CONFIRMED';
    } else if (data.status.toUpperCase() == 'COMPLETED') {
      statusBgColor = const Color(0xFF3B82F6).withValues(alpha: 0.25);
      statusTextColor = const Color(0xFFBFDBFE);
      statusDisplay = 'COMPLETED';
    }

    final topicText = data.topic.isNotEmpty
        ? data.topic
        : '${data.sessionType.toUpperCase()} Mentorship Session';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "STATUS: $statusDisplay",
                  style: TextStyle(
                    color: statusTextColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  data.sessionType.toLowerCase() == 'video'
                      ? Icons.videocam_rounded
                      : (data.sessionType.toLowerCase() == 'audio'
                          ? Icons.call_rounded
                          : Icons.chat_rounded),
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            topicText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "1-on-1 ${data.sessionType} session • ${data.durationMinutes} minutes dedicated mentorship.",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                data.status.toUpperCase() == 'CONFIRMED'
                    ? Icons.check_circle_outline_rounded
                    : Icons.link_rounded,
                color: Colors.white.withValues(alpha: 0.8),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                data.status.toUpperCase() == 'CONFIRMED'
                    ? "Live video room ready for call"
                    : (data.status.toUpperCase() == 'PENDING'
                        ? "Meeting link activated upon acceptance"
                        : (data.status.toUpperCase() == 'PAYMENT_PENDING'
                            ? "Meeting link activated upon learner payment"
                            : "Session status: ${data.status.toLowerCase()}")),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(Color primaryGreen) {
    // Parse Date
    String monthShort = 'DATE';
    String dayNumber = '';
    String weekdayName = 'Scheduled';
    String relativeInfo = 'Upcoming session';

    try {
      final parsedDate = DateTime.parse(data.date);
      const months = [
        'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
        'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
      ];
      const weekdays = [
        'Monday', 'Tuesday', 'Wednesday', 'Thursday',
        'Friday', 'Saturday', 'Sunday'
      ];

      monthShort = months[parsedDate.month - 1];
      dayNumber = parsedDate.day.toString();
      weekdayName = weekdays[parsedDate.weekday - 1];

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final sessionDay = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
      final differenceDays = sessionDay.difference(today).inDays;

      if (differenceDays == 0) {
        relativeInfo = 'Scheduled for today';
      } else if (differenceDays == 1) {
        relativeInfo = 'Scheduled for tomorrow';
      } else if (differenceDays > 1 && differenceDays <= 7) {
        relativeInfo = 'In $differenceDays days';
      } else {
        relativeInfo = 'Scheduled on ${parsedDate.day} ${months[parsedDate.month - 1]}';
      }
    } catch (_) {
      monthShort = 'SES';
      dayNumber = 'DAY';
      weekdayName = data.date;
    }

    // Parse Time Range
    String timeRangeDisplay = data.time;
    try {
      final parts = data.time.split(':');
      if (parts.length >= 2) {
        final startH = int.tryParse(parts[0]) ?? 0;
        final startM = int.tryParse(parts[1]) ?? 0;

        final totalStartMinutes = startH * 60 + startM;
        final totalEndMinutes = totalStartMinutes + data.durationMinutes;

        final endH = (totalEndMinutes ~/ 60) % 24;
        final endM = totalEndMinutes % 60;

        String formatTimePart(int h, int m) {
          final period = h >= 12 ? 'PM' : 'AM';
          final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
          final displayM = m.toString().padLeft(2, '0');
          return '$displayH:$displayM $period';
        }

        timeRangeDisplay = '${formatTimePart(startH, startM)} - ${formatTimePart(endH, endM)}';
      }
    } catch (_) {}

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      monthShort,
                      style: TextStyle(
                        color: primaryGreen,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      dayNumber,
                      style: TextStyle(
                        color: primaryGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weekdayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    relativeInfo,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: AppColors.ink,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeRangeDisplay,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F3E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${data.durationMinutes} min",
                    style: TextStyle(
                      color: primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialCard(Color primaryGreen) {
    final fee = data.amount;
    final platformFee = fee * 0.10;
    final netEarnings = fee - platformFee;

    return Container(
      width: double.infinity,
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
            "Financial Summary",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Session Fee (Expert Rate)",
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              Text(
                "₹${fee.toStringAsFixed(0)}",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Platform Fee (10%)",
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              Text(
                "-₹${platformFee.toStringAsFixed(0)}",
                style: const TextStyle(fontSize: 13, color: Colors.red),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "NET EARNINGS",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Estimated payout upon\ncompletion",
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                "₹${netEarnings.toStringAsFixed(0)}",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, Color primaryGreen) {
    final bookingId = int.tryParse(data.id) ?? 0;
    final isPending = data.status.toUpperCase() == 'PENDING';
    final isPaymentPending = data.status.toUpperCase() == 'PAYMENT_PENDING';
    final isConfirmed = data.status.toUpperCase() == 'CONFIRMED';
    final isCompleted = data.status.toUpperCase() == 'COMPLETED';

    return Column(
      children: [
        if (isPaymentPending) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFFD97706),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Awaiting Learner Payment',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'You have accepted this session. Once the learner completes payment, the session will be confirmed and the meeting room will be activated.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB45309),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (isPending) ...[
          // Accept Session Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () async {
                final success = await context.read<ExpertBookingsProvider>().acceptBooking(bookingId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Session accepted successfully!' : 'Failed to accept session'),
                      backgroundColor: success ? primaryGreen : Colors.red,
                    ),
                  );
                  if (success) Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              label: const Text(
                "Accept Session",
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        if (isConfirmed) ...[
          // Join Video / Voice Session button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                final isAudio = data.sessionType.toLowerCase().contains('audio');
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpertVideoSessionScreen(
                      menteeName: data.learnerName,
                      sessionTitle: data.topic,
                      menteeAvatar: data.avatarUrl,
                      bookingId: int.tryParse(data.id),
                      participantId: data.learnerId?.toString(),
                      isCaller: true,
                      isVideoCall: !isAudio,
                    ),
                  ),
                );
              },
              icon: Icon(
                data.sessionType.toLowerCase().contains('audio')
                    ? Icons.call_rounded
                    : Icons.videocam_rounded,
                color: Colors.white,
                size: 20,
              ),
              label: Text(
                data.sessionType.toLowerCase().contains('audio')
                    ? "Join Live Voice Call"
                    : "Join Live Video Call",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Complete Session Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                final success = await context.read<ExpertBookingsProvider>().completeBooking(bookingId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Session marked as completed!' : 'Failed to complete session'),
                      backgroundColor: success ? primaryGreen : Colors.red,
                    ),
                  );
                  if (success) Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.task_alt_rounded, color: Colors.white, size: 18),
              label: const Text(
                "Complete Session",
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Session Notes button
        if (isConfirmed || isCompleted) ...[
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpertSessionNotesScreen(
                      menteeName: data.learnerName,
                      sessionTitle: data.topic,
                      sessionDate: '${data.date} at ${data.time}',
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.note_alt_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              label: const Text(
                "Post-Session Summary & Notes",
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Decline / Cancel Button
        if (!isCompleted && data.status.toUpperCase() != 'CANCELLED' && data.status.toUpperCase() != 'REJECTED')
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    title: Text(isPending ? 'Decline Session?' : 'Cancel Session?'),
                    content: Text(
                        'Are you sure you want to ${isPending ? "decline" : "cancel"} the session with ${data.learnerName}?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Back',
                            style: TextStyle(color: AppColors.muted)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final provider = context.read<ExpertBookingsProvider>();
                          final success = isPending
                              ? await provider.rejectBooking(bookingId)
                              : await provider.cancelBooking(bookingId);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success
                                    ? 'Session ${isPending ? "declined" : "cancelled"} successfully.'
                                    : 'Operation failed. Please try again.'),
                              ),
                            );
                            if (success) Navigator.pop(context);
                          }
                        },
                        child: Text(isPending ? 'Decline' : 'Cancel'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(
                Icons.cancel_outlined,
                color: AppColors.muted,
                size: 18,
              ),
              label: Text(
                isPending ? "Decline Booking" : "Cancel Session",
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.line, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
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
}
