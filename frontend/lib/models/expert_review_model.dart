import 'expert_dashboard_model.dart';

class ExpertReviewItem {
  final int id;
  final int? bookingId;
  final double rating;
  final String comment;
  final int likes;
  final List<int> likedBy;
  final bool isLikedByMe;
  final String? expertReply;
  final DateTime? createdAt;
  final LearnerSummary? learner;

  ExpertReviewItem({
    required this.id,
    this.bookingId,
    required this.rating,
    required this.comment,
    required this.likes,
    required this.likedBy,
    this.isLikedByMe = false,
    this.expertReply,
    this.createdAt,
    this.learner,
  });

  factory ExpertReviewItem.fromJson(
    Map<String, dynamic> json, {
    int? currentUserId,
  }) {
    final likedList = json['likedBy'];
    final parsedLikedBy = likedList is List
        ? likedList
              .map((e) => int.tryParse(e.toString()) ?? 0)
              .where((e) => e > 0)
              .toList()
        : <int>[];

    final isLiked =
        currentUserId != null && parsedLikedBy.contains(currentUserId);

    return ExpertReviewItem(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      bookingId: json['bookingId'] != null
          ? int.tryParse(json['bookingId'].toString())
          : null,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: json['comment']?.toString() ?? '',
      likes: (json['likes'] as num?)?.toInt() ?? parsedLikedBy.length,
      likedBy: parsedLikedBy,
      isLikedByMe: json['isLiked'] is bool ? json['isLiked'] as bool : isLiked,
      expertReply: json['expertReply']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      learner:
          json['learner'] != null && json['learner'] is Map<String, dynamic>
          ? LearnerSummary.fromJson(json['learner'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookingId': bookingId,
    'rating': rating,
    'comment': comment,
    'likes': likes,
    'likedBy': likedBy,
    'isLiked': isLikedByMe,
    'expertReply': expertReply,
    'createdAt': createdAt?.toIso8601String(),
    'learner': learner?.toJson(),
  };
}
