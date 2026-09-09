import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../services/community_service.dart';
import '../learner/community_screen.dart';
import '../learner/question_detail_screen.dart';

class CommunityQuestionItem {
  final String id;
  final String title;
  final String body;
  final String askerName;
  final String timeAgo;
  final List<String> tags;
  final int answersCount;
  final int upvotes;
  final bool isAnsweredByMe;
  final bool isLiked;

  CommunityQuestionItem({
    required this.id,
    required this.title,
    required this.body,
    required this.askerName,
    required this.timeAgo,
    required this.tags,
    required this.answersCount,
    required this.upvotes,
    this.isAnsweredByMe = false,
    this.isLiked = false,
  });

  CommunityQuestionItem copyWith({
    String? id,
    String? title,
    String? body,
    String? askerName,
    String? timeAgo,
    List<String>? tags,
    int? answersCount,
    int? upvotes,
    bool? isAnsweredByMe,
    bool? isLiked,
  }) {
    return CommunityQuestionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      askerName: askerName ?? this.askerName,
      timeAgo: timeAgo ?? this.timeAgo,
      tags: tags ?? this.tags,
      answersCount: answersCount ?? this.answersCount,
      upvotes: upvotes ?? this.upvotes,
      isAnsweredByMe: isAnsweredByMe ?? this.isAnsweredByMe,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  factory CommunityQuestionItem.fromJson(Map<String, dynamic> json,
      {String? currentUserId}) {
    final author = json['author'] as Map<String, dynamic>? ?? {};
    final askerName = author['name']?.toString() ?? 'User';

    final String rawQuestion = json['question']?.toString() ?? '';
    final parts = rawQuestion.split('\n\n');
    final title =
        parts.isNotEmpty && parts[0].isNotEmpty ? parts[0] : 'Untitled Question';
    final body = parts.length > 1
        ? parts.sublist(1).join('\n\n')
        : (parts.isNotEmpty ? parts[0] : '');

    String timeAgo = 'Just now';
    final rawDate = json['createdAt'] ?? json['created_at'];
    if (rawDate != null) {
      try {
        final createdAt = DateTime.parse(rawDate.toString());
        final diff = DateTime.now().difference(createdAt);
        if (diff.inDays > 0) {
          timeAgo = '${diff.inDays}d ago';
        } else if (diff.inHours > 0) {
          timeAgo = '${diff.inHours}h ago';
        } else if (diff.inMinutes > 0) {
          timeAgo = '${diff.inMinutes}m ago';
        }
      } catch (_) {}
    }

    List<String> tags = [];
    final rawTag = json['tag'] ?? json['tags'];
    if (rawTag is String) {
      tags = rawTag
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();
    } else if (rawTag is List) {
      tags = rawTag
          .map((t) => t.toString().trim())
          .where((t) => t.isNotEmpty)
          .toList();
    }
    if (tags.isEmpty) tags = ['General'];

    final int answersCount = json['answersCount'] is int
        ? json['answersCount']
        : int.tryParse(json['answersCount']?.toString() ??
                json['answers_count']?.toString() ??
                '0') ??
            0;

    final int upvotes = json['likes'] is int
        ? json['likes']
        : int.tryParse(json['likes']?.toString() ?? '0') ?? 0;

    final List<dynamic> likedBy = json['likedBy'] is List
        ? json['likedBy']
        : (json['liked_by'] is List ? json['liked_by'] : []);
    final bool isLiked = json['isLiked'] == true ||
        (currentUserId != null &&
            (likedBy.contains(currentUserId) ||
                likedBy.contains(int.tryParse(currentUserId)) ||
                likedBy.any((id) => id?.toString() == currentUserId)));

    bool isAnsweredByMe = json['isAnsweredByMe'] == true;
    if (!isAnsweredByMe && currentUserId != null) {
      final answersList = json['answers'];
      if (answersList is List) {
        isAnsweredByMe = answersList.any((a) {
          if (a is Map) {
            final authorId =
                a['authorId'] ?? a['author_id'] ?? a['author']?['id'];
            return authorId?.toString() == currentUserId;
          }
          return false;
        });
      }
    }

    return CommunityQuestionItem(
      id: json['id']?.toString() ?? '',
      title: title,
      body: body,
      askerName: askerName,
      timeAgo: timeAgo,
      tags: tags,
      answersCount: answersCount,
      upvotes: upvotes,
      isAnsweredByMe: isAnsweredByMe,
      isLiked: isLiked,
    );
  }

  CommunityQuestion toCommunityQuestion() {
    return CommunityQuestion(
      id: id,
      title: title,
      body: body,
      authorName: askerName,
      authorRole: 'Learner',
      authorColor: const Color(0xFF6366F1),
      timeAgo: timeAgo,
      answers: answersCount,
      likes: upvotes,
      views: upvotes * 3 + 8,
      tags: tags,
      isAnswered: answersCount > 0,
      isLiked: isLiked,
    );
  }
}

class ExpertCommunityAnswersScreen extends StatefulWidget {
  final CommunityService? communityService;
  final String? currentUserId;

  const ExpertCommunityAnswersScreen({
    super.key,
    this.communityService,
    this.currentUserId,
  });

  @override
  State<ExpertCommunityAnswersScreen> createState() =>
      _ExpertCommunityAnswersScreenState();
}

class _ExpertCommunityAnswersScreenState
    extends State<ExpertCommunityAnswersScreen> {
  late final CommunityService _communityService;
  String? _currentUserId;

  String _selectedTab = 'For You';
  final List<String> _tabs = ['For You', 'Unanswered', 'My Answers'];

  List<CommunityQuestionItem> _questions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? CommunityService();
    _currentUserId = widget.currentUserId;
    if (_currentUserId == null) {
      try {
        final authProvider =
            Provider.of<AuthProvider>(context, listen: false);
        _currentUserId = authProvider.user?.id;
      } catch (_) {}
    }
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rawData = await _communityService.getPosts();
      final items = rawData
          .map((e) {
            if (e is Map<String, dynamic>) {
              return CommunityQuestionItem.fromJson(e,
                  currentUserId: _currentUserId);
            } else if (e is Map) {
              return CommunityQuestionItem.fromJson(
                  Map<String, dynamic>.from(e),
                  currentUserId: _currentUserId);
            }
            return null;
          })
          .whereType<CommunityQuestionItem>()
          .toList();

      if (mounted) {
        setState(() {
          _questions = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Failed to load community questions. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleLike(CommunityQuestionItem q) async {
    final index = _questions.indexWhere((item) => item.id == q.id);
    if (index == -1) return;

    final oldItem = _questions[index];
    final newLiked = !oldItem.isLiked;
    final newUpvotes = newLiked
        ? oldItem.upvotes + 1
        : (oldItem.upvotes > 0 ? oldItem.upvotes - 1 : 0);

    setState(() {
      _questions[index] = oldItem.copyWith(
        isLiked: newLiked,
        upvotes: newUpvotes,
      );
    });

    try {
      final postId = int.tryParse(q.id);
      if (postId != null) {
        final res = await _communityService.toggleLike(postId);
        if (mounted && res.containsKey('likes')) {
          final serverLikes = res['likes'] is int
              ? res['likes'] as int
              : int.tryParse(res['likes']?.toString() ?? '');
          final serverIsLiked = res['isLiked'] as bool?;
          if (serverLikes != null || serverIsLiked != null) {
            final currentIndex =
                _questions.indexWhere((item) => item.id == q.id);
            if (currentIndex != -1) {
              setState(() {
                _questions[currentIndex] = _questions[currentIndex].copyWith(
                  upvotes: serverLikes ?? _questions[currentIndex].upvotes,
                  isLiked: serverIsLiked ?? _questions[currentIndex].isLiked,
                );
              });
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        final currentIndex = _questions.indexWhere((item) => item.id == q.id);
        if (currentIndex != -1) {
          setState(() {
            _questions[currentIndex] = oldItem; // rollback optimistic update
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Failed to update like. Please check your connection.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _questions.where((q) {
      if (_selectedTab == 'Unanswered') return q.answersCount == 0;
      if (_selectedTab == 'My Answers') return q.isAnsweredByMe;
      return true; // 'For You' shows all
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.ink, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Expert Q&A Community',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.line, height: 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Mentor Reputation Card
            _buildReputationBanner(),

            // Filter Tabs
            _buildTabsRow(),

            // Questions List / Loading / Error
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _errorMessage != null && _questions.isEmpty
                      ? _buildErrorState()
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _fetchQuestions,
                          child: filtered.isEmpty
                              ? _buildEmptyState()
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 10, 16, 30),
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount: filtered.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final question = filtered[index];
                                    return _buildQuestionCard(question);
                                  },
                                ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReputationBanner() {
    final answeredCount = _questions.where((q) => q.isAnsweredByMe).length;
    final helpfulVotes = _questions
        .where((q) => q.isAnsweredByMe)
        .fold<int>(0, (sum, q) => sum + q.upvotes);
    final acceptedSolns = answeredCount;
    final reputationScore = (answeredCount * 25) + (helpfulVotes * 10);

    String formatNumber(int n) {
      if (n >= 1000) {
        final thousands = (n / 1000).toStringAsFixed(1);
        return '${thousands.endsWith('.0') ? thousands.substring(0, thousands.length - 2) : thousands}k';
      }
      return '$n';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF009D45), Color(0xFF007A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.workspace_premium_rounded,
                      color: Color(0xFFFFD54F), size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Mentor Reputation Hub',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Top 1% Answerer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'High-quality answers establish your technical authority and directly generate 1-on-1 bookings.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetric('$answeredCount', 'Answered'),
              Container(width: 1, height: 24, color: Colors.white24),
              _buildMetric('$helpfulVotes', 'Helpful Votes'),
              Container(width: 1, height: 24, color: Colors.white24),
              _buildMetric('$acceptedSolns', 'Accepted Solns'),
              Container(width: 1, height: 24, color: Colors.white24),
              _buildMetric(
                reputationScore > 999
                    ? formatNumber(reputationScore)
                    : '$reputationScore',
                'Reputation',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTabsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: _tabs.map((tab) {
          final isSelected = tab == _selectedTab;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = tab),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.line,
                  ),
                ),
                child: Center(
                  child: Text(
                    tab,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuestionCard(CommunityQuestionItem q) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: 'QuestionDetailScreen'),
              builder: (_) =>
                  QuestionDetailScreen(question: q.toCommunityQuestion()),
            ),
          ).then((_) => _fetchQuestions());
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Asker info & time
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.primarySoft,
                      child: Text(
                        q.askerName.isNotEmpty
                            ? q.askerName.substring(0, 1)
                            : 'U',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      q.askerName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('•', style: TextStyle(color: AppColors.muted)),
                    const SizedBox(width: 6),
                    Text(
                      q.timeAgo,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    const Spacer(),
                    if (q.isAnsweredByMe)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF7EF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 12, color: Color(0xFF22C55E)),
                            SizedBox(width: 4),
                            Text(
                              'You Answered',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF22C55E),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Title
                Text(
                  q.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),

                // Body preview
                if (q.body.isNotEmpty) ...[
                  Text(
                    q.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Tags
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: q.tags.map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '#$tag',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Footer row: Upvotes, Answers count, Answer Button
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _toggleLike(q),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 2),
                        child: Row(
                          children: [
                            Icon(
                              q.isLiked
                                  ? Icons.thumb_up_rounded
                                  : Icons.thumb_up_alt_outlined,
                              size: 15,
                              color: q.isLiked
                                  ? AppColors.primary
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${q.upvotes}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: q.isLiked
                                  ? AppColors.primary
                                  : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Row(
                      children: [
                        const Icon(Icons.mode_comment_outlined,
                            size: 15, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Text(
                          '${q.answersCount} answers',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => _openAnswerSheet(q),
                      icon: const Icon(Icons.reply_rounded, size: 15),
                      label: Text(q.isAnsweredByMe
                          ? 'Add Another Answer'
                          : 'Answer Question'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAnswerSheet(CommunityQuestionItem q) {
    final answerCtrl = TextEditingController();
    bool attachConsultationInvite = true;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Write Expert Answer',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        q.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Text Field
                      TextField(
                        controller: answerCtrl,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          hintText:
                              'Provide a thorough technical solution, architectural explanation or code snippet...',
                          fillColor: Color(0xFFF9FAFB),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Promotional toggle: Invite learner to 1:1 mentorship
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF7EF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.stars_rounded,
                                color: AppColors.primary, size: 22),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Attach Mentorship Card',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  Text(
                                    'Allows learner to book 1-on-1 session directly from your answer.',
                                    style: TextStyle(
                                        fontSize: 11, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: attachConsultationInvite,
                              activeThumbColor: AppColors.primary,
                              onChanged: isSubmitting
                                  ? null
                                  : (val) {
                                      setModalState(() {
                                        attachConsultationInvite = val;
                                      });
                                    },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final answerText = answerCtrl.text.trim();
                                  if (answerText.isEmpty) return;

                                  setModalState(() {
                                    isSubmitting = true;
                                  });

                                  try {
                                    final postId = int.tryParse(q.id);
                                    if (postId != null) {
                                      await _communityService.createAnswer(
                                        postId: postId,
                                        answer: answerText,
                                      );
                                    }

                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                    }

                                    if (mounted) {
                                      final idx = _questions.indexWhere(
                                          (item) => item.id == q.id);
                                      if (idx != -1) {
                                        setState(() {
                                          _questions[idx] =
                                              _questions[idx].copyWith(
                                            isAnsweredByMe: true,
                                            answersCount:
                                                _questions[idx].answersCount +
                                                    1,
                                          );
                                        });
                                      }
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Your answer has been published!'),
                                          backgroundColor: AppColors.primary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setModalState(() {
                                      isSubmitting = false;
                                    });
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Failed to post answer. Please try again.'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                },
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            Colors.white),
                                  ),
                                )
                              : const Text('Post Solution'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 40, color: AppColors.error),
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to Load Questions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? 'Something went wrong. Please try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchQuestions,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.forum_outlined,
                          size: 40, color: AppColors.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _selectedTab == 'My Answers'
                          ? 'No Answers Yet'
                          : _selectedTab == 'Unanswered'
                              ? 'No Unanswered Questions'
                              : 'No Questions Found',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _selectedTab == 'My Answers'
                          ? 'Questions you answer will appear here.'
                          : _selectedTab == 'Unanswered'
                              ? 'All questions currently have answers. Great job!'
                              : 'Switch tabs or pull down to check for new questions.',
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
