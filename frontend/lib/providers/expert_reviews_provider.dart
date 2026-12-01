import 'package:flutter/foundation.dart';

import '../models/expert_review_model.dart';
import '../repositories/expert_reviews_repository.dart';

class ExpertReviewsProvider extends ChangeNotifier {
  final ExpertReviewsRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  List<ExpertReviewItem> _reviews = [];

  ExpertReviewsProvider({ExpertReviewsRepository? repository})
    : _repository = repository ?? ExpertReviewsRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ExpertReviewItem> get reviews => _reviews;

  Future<void> fetchReviews(String expertId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _reviews = await _repository.getReviews(expertId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleLike(int reviewId) async {
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index != -1) {
      final current = _reviews[index];
      final newIsLiked = !current.isLikedByMe;
      final newLikes = newIsLiked
          ? current.likes + 1
          : (current.likes > 0 ? current.likes - 1 : 0);

      _reviews[index] = ExpertReviewItem(
        id: current.id,
        bookingId: current.bookingId,
        rating: current.rating,
        comment: current.comment,
        likes: newLikes,
        likedBy: current.likedBy,
        isLikedByMe: newIsLiked,
        expertReply: current.expertReply,
        createdAt: current.createdAt,
        learner: current.learner,
      );
      notifyListeners();

      try {
        await _repository.toggleLikeReview(reviewId);
      } catch (_) {}
    }
  }

  Future<bool> replyToReview(int reviewId, String replyText) async {
    try {
      await _repository.replyToReview(reviewId, replyText);
      final index = _reviews.indexWhere((r) => r.id == reviewId);
      if (index != -1) {
        final current = _reviews[index];
        _reviews[index] = ExpertReviewItem(
          id: current.id,
          bookingId: current.bookingId,
          rating: current.rating,
          comment: current.comment,
          likes: current.likes,
          likedBy: current.likedBy,
          isLikedByMe: current.isLikedByMe,
          expertReply: replyText,
          createdAt: current.createdAt,
          learner: current.learner,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
