class AnalyticsSummary {
  final int totalBookings;
  final double? growthPercent;
  final double acceptanceRate;
  final double completionRate;
  final int averageDurationMinutes;
  final int totalRevenue;
  final int uniqueLearners;
  final int repeatLearners;
  final double repeatLearnerRate;

  const AnalyticsSummary({
    required this.totalBookings,
    this.growthPercent,
    required this.acceptanceRate,
    required this.completionRate,
    required this.averageDurationMinutes,
    required this.totalRevenue,
    required this.uniqueLearners,
    required this.repeatLearners,
    required this.repeatLearnerRate,
  });

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummary(
      totalBookings: (json['totalBookings'] as num?)?.toInt() ?? 0,
      growthPercent: (json['growthPercent'] as num?)?.toDouble(),
      acceptanceRate: (json['acceptanceRate'] as num?)?.toDouble() ?? 0.0,
      completionRate: (json['completionRate'] as num?)?.toDouble() ?? 0.0,
      averageDurationMinutes:
          (json['averageDurationMinutes'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toInt() ?? 0,
      uniqueLearners: (json['uniqueLearners'] as num?)?.toInt() ?? 0,
      repeatLearners: (json['repeatLearners'] as num?)?.toInt() ?? 0,
      repeatLearnerRate:
          (json['repeatLearnerRate'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AnalyticsTimelinePoint {
  final String label;
  final int count;
  final int revenue;
  final bool isPeak;

  const AnalyticsTimelinePoint({
    required this.label,
    required this.count,
    required this.revenue,
    required this.isPeak,
  });

  factory AnalyticsTimelinePoint.fromJson(Map<String, dynamic> json) {
    return AnalyticsTimelinePoint(
      label: json['label']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toInt() ?? 0,
      isPeak: json['isPeak'] == true,
    );
  }
}

class SessionTypeBreakdownItem {
  final String type;
  final String label;
  final int count;
  final double percentage;

  const SessionTypeBreakdownItem({
    required this.type,
    required this.label,
    required this.count,
    required this.percentage,
  });

  factory SessionTypeBreakdownItem.fromJson(Map<String, dynamic> json) {
    return SessionTypeBreakdownItem(
      type: json['type']?.toString() ?? 'video',
      label: json['label']?.toString() ?? 'Video Call',
      count: (json['count'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class StatusBreakdown {
  final int completed;
  final int confirmed;
  final int pending;
  final int cancelledOrRejected;

  const StatusBreakdown({
    required this.completed,
    required this.confirmed,
    required this.pending,
    required this.cancelledOrRejected,
  });

  factory StatusBreakdown.fromJson(Map<String, dynamic> json) {
    return StatusBreakdown(
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      confirmed: (json['confirmed'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      cancelledOrRejected:
          (json['cancelledOrRejected'] as num?)?.toInt() ?? 0,
    );
  }
}

class AnalyticsInsights {
  final String? peakTimeSlot;
  final String? peakWeekday;
  final int avgRevenuePerSession;

  const AnalyticsInsights({
    this.peakTimeSlot,
    this.peakWeekday,
    required this.avgRevenuePerSession,
  });

  factory AnalyticsInsights.fromJson(Map<String, dynamic> json) {
    return AnalyticsInsights(
      peakTimeSlot: json['peakTimeSlot']?.toString(),
      peakWeekday: json['peakWeekday']?.toString(),
      avgRevenuePerSession:
          (json['avgRevenuePerSession'] as num?)?.toInt() ?? 0,
    );
  }
}

class ExpertBookingAnalyticsData {
  final String range;
  final String? startDate;
  final String? endDate;
  final AnalyticsSummary summary;
  final List<AnalyticsTimelinePoint> timeline;
  final List<SessionTypeBreakdownItem> sessionTypeBreakdown;
  final StatusBreakdown statusBreakdown;
  final AnalyticsInsights insights;

  const ExpertBookingAnalyticsData({
    required this.range,
    this.startDate,
    this.endDate,
    required this.summary,
    required this.timeline,
    required this.sessionTypeBreakdown,
    required this.statusBreakdown,
    required this.insights,
  });

  factory ExpertBookingAnalyticsData.fromJson(Map<String, dynamic> json) {
    final timelineList = json['timeline'];
    final typesList = json['sessionTypeBreakdown'];

    return ExpertBookingAnalyticsData(
      range: json['range']?.toString() ?? '30d',
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      summary: AnalyticsSummary.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? const {},
      ),
      timeline: timelineList is List
          ? timelineList
              .whereType<Map<String, dynamic>>()
              .map(AnalyticsTimelinePoint.fromJson)
              .toList()
          : const [],
      sessionTypeBreakdown: typesList is List
          ? typesList
              .whereType<Map<String, dynamic>>()
              .map(SessionTypeBreakdownItem.fromJson)
              .toList()
          : const [],
      statusBreakdown: StatusBreakdown.fromJson(
        (json['statusBreakdown'] as Map<String, dynamic>?) ?? const {},
      ),
      insights: AnalyticsInsights.fromJson(
        (json['insights'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}
