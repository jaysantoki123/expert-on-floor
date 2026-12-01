import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_review_model.dart';

void main() {
  group('ExpertReviewItem Model Tests', () {
    test('fromJson parses review with likes and nested learner correctly', () {
      final json = {
        'id': 7,
        'bookingId': 12,
        'rating': 5.0,
        'comment': 'Fantastic mentor, gave actionable insights!',
        'likes': 3,
        'likedBy': [1, 5, 9],
        'expertReply': 'Thank you! Keep growing.',
        'createdAt': '2026-10-10T12:00:00.000Z',
        'learner': {
          'id': 1,
          'name': 'Rahul Sharma',
          'email': 'rahul@example.com',
        },
      };

      final review = ExpertReviewItem.fromJson(json, currentUserId: 5);

      expect(review.id, 7);
      expect(review.bookingId, 12);
      expect(review.rating, 5.0);
      expect(review.comment, 'Fantastic mentor, gave actionable insights!');
      expect(review.likes, 3);
      expect(review.likedBy, [1, 5, 9]);
      expect(review.isLikedByMe, isTrue);
      expect(review.expertReply, 'Thank you! Keep growing.');
      expect(review.learner?.name, 'Rahul Sharma');
    });

    test('toJson serializes review correctly', () {
      final review = ExpertReviewItem(
        id: 1,
        rating: 4.5,
        comment: 'Good advice.',
        likes: 0,
        likedBy: [],
      );

      final map = review.toJson();
      expect(map['id'], 1);
      expect(map['rating'], 4.5);
      expect(map['comment'], 'Good advice.');
    });
  });
}
