import 'expert_booking_model.dart';

class ExpertRecentReview {
  final int id;
  final int rating;
  final String comment;
  final DateTime? createdAt;
  final LearnerSummary? learner;

  ExpertRecentReview({
    required this.id,
    required this.rating,
    required this.comment,
    this.createdAt,
    this.learner,
  });

  factory ExpertRecentReview.fromJson(Map<String, dynamic> json) {
    return ExpertRecentReview(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      rating: json['rating'] is int
          ? json['rating']
          : int.tryParse(json['rating']?.toString() ?? '0') ?? 0,
      comment: json['comment']?.toString() ?? '',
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
    'rating': rating,
    'comment': comment,
    'createdAt': createdAt?.toIso8601String(),
    'learner': learner?.toJson(),
  };
}

class LearnerSummary {
  final int id;
  final String name;
  final String? email;
  final String? profileImage;

  LearnerSummary({
    required this.id,
    required this.name,
    this.email,
    this.profileImage,
  });

  factory LearnerSummary.fromJson(Map<String, dynamic> json) {
    return LearnerSummary(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? 'Learner',
      email: json['email']?.toString(),
      profileImage: json['profileImage']?.toString() ??
          json['profile_image']?.toString() ??
          json['avatar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'profileImage': profileImage,
  };
}

class ExpertDashboardData {
  final double totalEarnings;
  final double grossEarnings;
  final double withdrawnAmount;
  final int upcomingSessions;
  final int completedSessions;
  final double avgRating;
  final int totalReviews;
  final List<ExpertRecentReview> recentReviews;
  final Map<String, dynamic>? availability;
  final ExpertBookingItem? nextSession;

  ExpertDashboardData({
    required this.totalEarnings,
    this.grossEarnings = 0.0,
    this.withdrawnAmount = 0.0,
    required this.upcomingSessions,
    required this.completedSessions,
    required this.avgRating,
    required this.totalReviews,
    required this.recentReviews,
    this.availability,
    this.nextSession,
  });

  factory ExpertDashboardData.fromJson(Map<String, dynamic> json) {
    final recentList = json['recentReviews'];
    final totalEarned = (json['totalEarnings'] as num?)?.toDouble() ?? 0.0;
    return ExpertDashboardData(
      totalEarnings: totalEarned,
      grossEarnings: (json['grossEarnings'] as num?)?.toDouble() ?? totalEarned,
      withdrawnAmount: (json['withdrawnAmount'] as num?)?.toDouble() ?? 0.0,
      upcomingSessions: (json['upcomingSessions'] as num?)?.toInt() ?? 0,
      completedSessions: (json['completedSessions'] as num?)?.toInt() ?? 0,
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
      recentReviews: recentList is List
          ? recentList
                .whereType<Map<String, dynamic>>()
                .map((e) => ExpertRecentReview.fromJson(e))
                .toList()
          : [],
      availability: json['availability'] is Map<String, dynamic>
          ? json['availability'] as Map<String, dynamic>
          : null,
      nextSession: json['nextSession'] != null && json['nextSession'] is Map<String, dynamic>
          ? ExpertBookingItem.fromJson(json['nextSession'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'totalEarnings': totalEarnings,
    'upcomingSessions': upcomingSessions,
    'completedSessions': completedSessions,
    'avgRating': avgRating,
    'totalReviews': totalReviews,
    'recentReviews': recentReviews.map((r) => r.toJson()).toList(),
    'availability': availability,
    'nextSession': nextSession?.toJson(),
  };
}
