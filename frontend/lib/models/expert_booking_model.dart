import 'expert_dashboard_model.dart';

class ExpertBookingItem {
  final int id;
  final int learnerId;
  final int expertId;
  final String sessionType;
  final String date;
  final String timeSlot;
  final int durationMinutes;
  final String? topic;
  final String bookingStatus;
  final String paymentStatus;
  final double amount;
  final String? meetingLink;
  final DateTime? createdAt;
  final LearnerSummary? learner;

  ExpertBookingItem({
    required this.id,
    required this.learnerId,
    required this.expertId,
    required this.sessionType,
    required this.date,
    required this.timeSlot,
    required this.durationMinutes,
    this.topic,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.amount,
    this.meetingLink,
    this.createdAt,
    this.learner,
  });

  bool get isPending => bookingStatus.toUpperCase() == 'PENDING';
  bool get isPaymentPending => bookingStatus.toUpperCase() == 'PAYMENT_PENDING';
  bool get isConfirmed => bookingStatus.toUpperCase() == 'CONFIRMED';
  bool get isCompleted => bookingStatus.toUpperCase() == 'COMPLETED';
  bool get isCancelled =>
      bookingStatus.toUpperCase() == 'CANCELLED' ||
      bookingStatus.toUpperCase() == 'REJECTED';

  factory ExpertBookingItem.fromJson(Map<String, dynamic> json) {
    return ExpertBookingItem(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      learnerId: json['learnerId'] is int
          ? json['learnerId']
          : int.tryParse(json['learnerId']?.toString() ?? '0') ?? 0,
      expertId: json['expertId'] is int
          ? json['expertId']
          : int.tryParse(json['expertId']?.toString() ?? '0') ?? 0,
      sessionType: json['sessionType']?.toString() ?? 'video',
      date: json['date']?.toString() ?? '',
      timeSlot: json['timeSlot']?.toString() ?? '',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 45,
      topic: json['topic']?.toString(),
      bookingStatus:
          json['bookingStatus']?.toString() ??
          (json['status']?.toString().toUpperCase() ?? 'PENDING'),
      paymentStatus: json['paymentStatus']?.toString() ?? 'UNPAID',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      meetingLink: json['meetingLink']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      learner:
          json['learner'] != null && json['learner'] is Map
          ? LearnerSummary.fromJson(Map<String, dynamic>.from(json['learner'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'learnerId': learnerId,
    'expertId': expertId,
    'sessionType': sessionType,
    'date': date,
    'timeSlot': timeSlot,
    'durationMinutes': durationMinutes,
    'topic': topic,
    'bookingStatus': bookingStatus,
    'paymentStatus': paymentStatus,
    'amount': amount,
    'meetingLink': meetingLink,
    'createdAt': createdAt?.toIso8601String(),
    'learner': learner?.toJson(),
  };
}
