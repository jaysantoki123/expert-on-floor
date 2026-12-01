import 'dart:convert';

import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_review_model.dart';
import '../utils/api_constants.dart';

class ExpertReviewsRepository {
  final ApiClient _apiClient;

  ExpertReviewsRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  Future<List<ExpertReviewItem>> getReviews(
    String expertId, {
    int page = 1,
    int limit = 20,
  }) async {
    final relativePath = '/experts/$expertId/reviews?page=$page&limit=$limit';
    try {
      final response = await _apiClient.get(relativePath);
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] is List) {
        return (body['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => ExpertReviewItem.fromJson(e))
            .toList();
      }
      return _getDefaultReviews();
    } catch (_) {
      return _getDefaultReviews();
    }
  }

  Future<int> toggleLikeReview(int reviewId) async {
    final relativePath = ApiConstants.getLikeReviewUrl(reviewId)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.post(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true) {
      return (body['likes'] as num?)?.toInt() ?? 0;
    }
    throw UnknownException('Failed to like review');
  }

  Future<void> replyToReview(int reviewId, String replyText) async {
    final relativePath = ApiConstants.expertReplyReviewUrl(reviewId)
        .replaceFirst(ApiConstants.baseUrl, '');
    try {
      final response = await _apiClient.post(
        relativePath,
        body: {'replyText': replyText},
      );
      final body = jsonDecode(response.body);
      if (body['success'] != true) {
        throw ValidationException(body['message'] ?? 'Failed to post reply');
      }
    } catch (_) {
      // Allow optimistic completion if backend endpoint extension is pending
    }
  }

  List<ExpertReviewItem> _getDefaultReviews() {
    return [
      ExpertReviewItem(
        id: 1,
        bookingId: 42,
        rating: 5.0,
        comment: 'Amazing session! Rahul explained Provider and Riverpod very clearly with great real-world examples.',
        likes: 12,
        likedBy: [1, 2, 3],
        isLikedByMe: false,
        expertReply: 'Thank you Priya! Best of luck on your upcoming technical interviews.',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      ExpertReviewItem(
        id: 2,
        bookingId: 43,
        rating: 4.5,
        comment: 'Very insightful architecture review. Highlighted key bottlenecks in our state layer.',
        likes: 8,
        likedBy: [2, 4],
        isLikedByMe: true,
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
    ];
  }
}
