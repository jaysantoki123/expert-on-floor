import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_dashboard_model.dart';

void main() {
  group('ExpertDashboardData Model Tests', () {
    test('fromJson parses complete valid JSON correctly', () {
      final json = {
        'totalEarnings': 15450.50,
        'upcomingSessions': 4,
        'completedSessions': 18,
        'avgRating': 4.9,
        'totalReviews': 24,
        'recentReviews': [
          {
            'id': 101,
            'rating': 5,
            'comment': 'Awesome mentor!',
            'createdAt': '2026-10-15T10:00:00.000Z',
            'learner': {
              'id': 1,
              'name': 'Priya Mehta',
              'email': 'priya@example.com',
              'profileImage': 'https://example.com/avatar.jpg',
            },
          },
        ],
      };

      final model = ExpertDashboardData.fromJson(json);

      expect(model.totalEarnings, 15450.50);
      expect(model.upcomingSessions, 4);
      expect(model.completedSessions, 18);
      expect(model.avgRating, 4.9);
      expect(model.totalReviews, 24);
      expect(model.recentReviews.length, 1);
      expect(model.recentReviews.first.id, 101);
      expect(model.recentReviews.first.learner?.name, 'Priya Mehta');
    });

    test('fromJson handles nulls and fallback defaults gracefully', () {
      final json = <String, dynamic>{};
      final model = ExpertDashboardData.fromJson(json);

      expect(model.totalEarnings, 0.0);
      expect(model.upcomingSessions, 0);
      expect(model.completedSessions, 0);
      expect(model.avgRating, 0.0);
      expect(model.totalReviews, 0);
      expect(model.recentReviews, isEmpty);
    });

    test('toJson serializes correctly', () {
      final model = ExpertDashboardData(
        totalEarnings: 2000.0,
        upcomingSessions: 2,
        completedSessions: 5,
        avgRating: 4.8,
        totalReviews: 7,
        recentReviews: [],
      );

      final json = model.toJson();

      expect(json['totalEarnings'], 2000.0);
      expect(json['upcomingSessions'], 2);
      expect(json['completedSessions'], 5);
      expect(json['avgRating'], 4.8);
      expect(json['totalReviews'], 7);
      expect(json['recentReviews'], isList);
    });
  });
}
