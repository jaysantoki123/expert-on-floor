import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/models/expert_analytics_model.dart';
import 'package:flutter_application_1/providers/expert_analytics_provider.dart';
import 'package:flutter_application_1/repositories/expert_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_booking_analytics_screen.dart';

class _FakeAnalyticsRepository extends ExpertRepository {
  final Map<String, ExpertBookingAnalyticsData> byRange;
  String? lastRequestedRange;

  _FakeAnalyticsRepository(this.byRange);

  @override
  Future<ExpertBookingAnalyticsData> getBookingAnalytics({
    String range = '30d',
    String? startDate,
    String? endDate,
  }) async {
    lastRequestedRange = range;
    return byRange[range] ?? byRange.values.first;
  }
}

void main() {
  final sample30d = ExpertBookingAnalyticsData.fromJson({
    'range': '30d',
    'startDate': '2026-10-26',
    'endDate': '2026-11-25',
    'summary': {
      'totalBookings': 14,
      'growthPercent': 16.7,
      'acceptanceRate': 92.3,
      'completionRate': 85.7,
      'averageDurationMinutes': 55,
      'totalRevenue': 18500,
      'uniqueLearners': 10,
      'repeatLearners': 3,
      'repeatLearnerRate': 30.0,
    },
    'timeline': [
      {'label': 'Week 1', 'count': 3, 'revenue': 4000, 'isPeak': false},
      {'label': 'Week 2', 'count': 5, 'revenue': 6500, 'isPeak': true},
      {'label': 'Week 3', 'count': 2, 'revenue': 3000, 'isPeak': false},
      {'label': 'Week 4', 'count': 4, 'revenue': 5000, 'isPeak': false},
    ],
    'sessionTypeBreakdown': [
      {'type': 'video', 'label': 'Video Call', 'count': 10, 'percentage': 71.4},
      {'type': 'chat', 'label': 'Chat', 'count': 3, 'percentage': 21.4},
      {'type': 'audio', 'label': 'Audio Call', 'count': 1, 'percentage': 7.2},
    ],
    'statusBreakdown': {
      'completed': 8,
      'confirmed': 3,
      'pending': 1,
      'cancelledOrRejected': 2,
    },
    'insights': {
      'peakTimeSlot': '14:00:00',
      'peakWeekday': 'Wednesday',
      'avgRevenuePerSession': 1321,
    },
  });

  final sample90d = ExpertBookingAnalyticsData.fromJson({
    'range': '90d',
    'summary': {
      'totalBookings': 42,
      'growthPercent': 20.0,
      'acceptanceRate': 95.0,
      'completionRate': 90.0,
      'averageDurationMinutes': 60,
      'totalRevenue': 52000,
      'uniqueLearners': 24,
      'repeatLearners': 8,
      'repeatLearnerRate': 33.3,
    },
    'timeline': [
      {'label': 'Sep', 'count': 12, 'revenue': 14000, 'isPeak': false},
      {'label': 'Oct', 'count': 18, 'revenue': 22000, 'isPeak': true},
      {'label': 'Nov', 'count': 12, 'revenue': 16000, 'isPeak': false},
    ],
    'sessionTypeBreakdown': [
      {'type': 'video', 'label': 'Video Call', 'count': 32, 'percentage': 76.2},
      {'type': 'chat', 'label': 'Chat', 'count': 6, 'percentage': 14.3},
      {'type': 'audio', 'label': 'Audio Call', 'count': 4, 'percentage': 9.5},
    ],
    'statusBreakdown': {
      'completed': 30,
      'confirmed': 6,
      'pending': 2,
      'cancelledOrRejected': 4,
    },
    'insights': {
      'peakTimeSlot': '18:00:00',
      'peakWeekday': 'Saturday',
      'avgRevenuePerSession': 1238,
    },
  });

  test('ExpertBookingAnalyticsData parses backend payload accurately', () {
    expect(sample30d.summary.totalBookings, 14);
    expect(sample30d.summary.acceptanceRate, 92.3);
    expect(sample30d.timeline.length, 4);
    expect(sample30d.timeline[1].isPeak, isTrue);
    expect(sample30d.insights.peakTimeSlot, '14:00:00');
  });

  testWidgets('ExpertBookingAnalyticsScreen renders dynamic metrics and switches range', (tester) async {
    final repo = _FakeAnalyticsRepository({
      '30d': sample30d,
      '90d': sample90d,
    });
    final provider = ExpertAnalyticsProvider(repository: repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<ExpertAnalyticsProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: ExpertBookingAnalyticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify 30d dynamic metrics rendered
    expect(find.text('14'), findsOneWidget);
    expect(find.text('92.3%'), findsOneWidget);
    expect(find.text('55 min'), findsOneWidget);
    expect(find.text('Sessions per Week'), findsOneWidget);
    expect(find.text('Video Call (10)'), findsOneWidget);

    // Switch to Last Quarter
    await tester.tap(find.text('Last Quarter'));
    await tester.pumpAndSettle();

    expect(repo.lastRequestedRange, '90d');
    expect(find.text('42'), findsOneWidget);
    expect(find.text('95%'), findsOneWidget);
    expect(find.text('60 min'), findsOneWidget);
    expect(find.text('Sessions per Month'), findsOneWidget);

    // Open Detailed Insights bottom sheet
    await tester.ensureVisible(find.text('View Detailed Insights'));
    await tester.tap(find.text('View Detailed Insights'));
    await tester.pumpAndSettle();

    expect(find.text('Detailed Performance Insights'), findsOneWidget);
    expect(find.text('₹52000'), findsOneWidget);
    expect(find.text('Saturday'), findsOneWidget);
  });
}
