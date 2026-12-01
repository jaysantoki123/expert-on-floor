import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/expert_learner_model.dart';
import '../../providers/expert_learners_provider.dart';
import '../../utils/api_constants.dart';
import '../../utils/chat_navigation_helper.dart';
import 'expert_chat_list_screen.dart';
import 'expert_today_sessions_screen.dart';

class MenteeStudent {
  final String id;
  final int? learnerId;
  final String name;
  final String goal;
  final String avatarUrl;
  final int completedSessions;
  final String nextSession;
  final double roadmapProgress;
  final String lastActive;
  final String status; // 'Active', 'Completed'
  final List<String> completedMilestones;
  final List<String> currentTasks;
  final String mentorNote;

  MenteeStudent({
    required this.id,
    this.learnerId,
    required this.name,
    required this.goal,
    required this.avatarUrl,
    required this.completedSessions,
    required this.nextSession,
    required this.roadmapProgress,
    required this.lastActive,
    required this.status,
    required this.completedMilestones,
    required this.currentTasks,
    required this.mentorNote,
  });

  factory MenteeStudent.fromLearnerItem(ExpertLearnerItem item) {
    return MenteeStudent(
      id: item.id,
      learnerId: item.learnerId > 0 ? item.learnerId : int.tryParse(item.id),
      name: item.name,
      goal: item.goal,
      avatarUrl: ApiConstants.resolveMediaUrl(item.avatarUrl),
      completedSessions: item.completedSessions,
      nextSession: item.nextSession,
      roadmapProgress: item.roadmapProgress.clamp(0.0, 1.0),
      lastActive: item.lastActive,
      status: item.status,
      completedMilestones: item.completedMilestones,
      currentTasks: item.currentTasks,
      mentorNote: item.mentorNote ?? '',
    );
  }
}

class ExpertLearnersScreen extends StatefulWidget {
  const ExpertLearnersScreen({super.key});

  @override
  State<ExpertLearnersScreen> createState() => _ExpertLearnersScreenState();
}

class _ExpertLearnersScreenState extends State<ExpertLearnersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'All';
  final List<String> _filters = [
    'All',
    'Active',
    'Roadmap In-Progress',
    'Completed',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExpertLearnersProvider>().fetchLearners();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final learnersProvider = context.watch<ExpertLearnersProvider>();
    final effectiveStudents = learnersProvider.learners
        .map(MenteeStudent.fromLearnerItem)
        .toList();

    final query = _searchCtrl.text.toLowerCase().trim();
    final filtered = effectiveStudents.where((s) {
      final matchesSearch =
          s.name.toLowerCase().contains(query) ||
          s.goal.toLowerCase().contains(query);
      if (!matchesSearch) return false;

      if (_selectedFilter == 'Active') return s.status == 'Active';
      if (_selectedFilter == 'Completed') return s.status == 'Completed';
      if (_selectedFilter == 'Roadmap In-Progress') {
        return s.roadmapProgress > 0 && s.roadmapProgress < 1.0;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.ink,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My Learners & Mentees',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.ink,
              size: 22,
            ),
            tooltip: 'Messages',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpertChatListScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.line, height: 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Dynamic Stats Row
            _buildStatsHeader(learnersProvider.stats),

            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search mentee name, goal or topic...',
                    hintStyle: TextStyle(
                      color: AppColors.muted,
                      fontSize: 13.5,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.muted,
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ),

            // Filter Tabs
            _buildFilterTabs(),

            // Learners List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    context.read<ExpertLearnersProvider>().fetchLearners(),
                color: AppColors.primary,
                child: _buildBodyContent(learnersProvider, filtered),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBodyContent(
    ExpertLearnersProvider provider,
    List<MenteeStudent> filtered,
  ) {
    if (provider.isLoading && provider.learners.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.errorMessage != null && provider.learners.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          _buildErrorState(provider.errorMessage!),
        ],
      );
    }

    if (filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          _buildEmptyState(hasAnyLearners: provider.learners.isNotEmpty),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildStudentCard(filtered[index]),
    );
  }

  Widget _buildStatsHeader(ExpertLearnerStats stats) {
    final satisfactionText = stats.satisfactionRating > 0
        ? '${stats.satisfactionRating.toStringAsFixed(1)}★'
        : 'New';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatCol(
            '${stats.totalMentees}',
            'Total Mentees',
            Icons.people_outline_rounded,
            AppColors.primary,
          ),
          Container(width: 1, height: 36, color: AppColors.line),
          _buildStatCol(
            '${stats.activeNow}',
            'Active Now',
            Icons.bolt_rounded,
            Colors.orange,
          ),
          Container(width: 1, height: 36, color: AppColors.line),
          _buildStatCol(
            '${stats.totalMilestones}',
            'Milestones',
            Icons.emoji_events_outlined,
            Colors.indigo,
          ),
          Container(width: 1, height: 36, color: AppColors.line),
          _buildStatCol(
            satisfactionText,
            'Satisfaction',
            Icons.star_rounded,
            const Color(0xFFFFB300),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCol(String val, String label, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              val,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterTabs() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final f = _filters[index];
          final isSelected = f == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = f),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.line,
                ),
              ),
              child: Center(
                child: Text(
                  f,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStudentCard(MenteeStudent student) {
    final progressPercent = (student.roadmapProgress * 100).round();

    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showStudentDetailSheet(student),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Avatar, Name, Goal, Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        _LearnerAvatar(
                          name: student.name,
                          avatarUrl: student.avatarUrl,
                          radius: 26,
                        ),
                        if (student.status == 'Active')
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  student.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: student.status == 'Active'
                                      ? AppColors.primarySoft
                                      : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  student.status,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: student.status == 'Active'
                                        ? AppColors.primary
                                        : const Color(0xFF3B82F6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            student.goal,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${student.completedSessions} sessions completed • Active ${student.lastActive}',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.muted.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Roadmap Progress bar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Roadmap Milestone Progress',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '$progressPercent%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: student.roadmapProgress,
                        backgroundColor: const Color(0xFFF1F5F2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Next session pill + CTA button
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_note_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Next Session: ${student.nextSession}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          final targetId =
                              student.learnerId ?? int.tryParse(student.id);
                          if (targetId != null) {
                            openChatWithUser(context, targetId);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 13,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Chat',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStudentDetailSheet(MenteeStudent student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LearnerDetailSheet(student: student),
    );
  }

  Widget _buildErrorState(String errorMessage) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to Load Learners',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<ExpertLearnersProvider>().fetchLearners(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({required bool hasAnyLearners}) {
    return Center(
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
              child: const Icon(
                Icons.people_outline_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasAnyLearners ? 'No Matching Learners' : 'No Learners Yet',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyLearners
                  ? 'Try searching for another name or changing your filter.'
                  : 'Learners who book mentorship sessions with you will appear here automatically.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearnerAvatar extends StatelessWidget {
  final String name;
  final String avatarUrl;
  final double radius;

  const _LearnerAvatar({
    required this.name,
    required this.avatarUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = avatarUrl.trim();
    final hasImage =
        trimmed.isNotEmpty &&
        (trimmed.startsWith('http://') || trimmed.startsWith('https://'));

    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'L';

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      backgroundImage: hasImage ? NetworkImage(trimmed) : null,
      onBackgroundImageError: hasImage ? (_, _) {} : null,
      child: hasImage
          ? null
          : Text(
              initial,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: radius * 0.72,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

class _LearnerDetailSheet extends StatefulWidget {
  final MenteeStudent student;

  const _LearnerDetailSheet({required this.student});

  @override
  State<_LearnerDetailSheet> createState() => _LearnerDetailSheetState();
}

class _LearnerDetailSheetState extends State<_LearnerDetailSheet> {
  late String _mentorNote;
  late List<String> _completedMilestones;
  late List<String> _currentTasks;
  List<Map<String, dynamic>> _recentSessions = [];
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _mentorNote = widget.student.mentorNote;
    _completedMilestones = List<String>.from(
      widget.student.completedMilestones,
    );
    _currentTasks = List<String>.from(widget.student.currentTasks);
    _loadProgressDetails();
  }

  Future<void> _loadProgressDetails() async {
    final targetId = widget.student.learnerId ?? int.tryParse(widget.student.id);
    if (targetId == null || targetId <= 0) return;

    setState(() => _loadingDetails = true);
    final data = await context
        .read<ExpertLearnersProvider>()
        .fetchLearnerProgress(targetId);

    if (!mounted) return;
    setState(() {
      _loadingDetails = false;
      if (data != null) {
        if (data['mentorNote'] != null) {
          _mentorNote = data['mentorNote'].toString();
        }
        if (data['completedMilestones'] is List) {
          _completedMilestones = (data['completedMilestones'] as List)
              .map((e) => e.toString())
              .toList();
        }
        if (data['assignedTasks'] is List) {
          _currentTasks = (data['assignedTasks'] as List)
              .map((e) => e.toString())
              .toList();
        } else if (data['currentTasks'] is List) {
          _currentTasks = (data['currentTasks'] as List)
              .map((e) => e.toString())
              .toList();
        }
        if (data['recentSessions'] is List) {
          _recentSessions = (data['recentSessions'] as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        }
      }
    });
  }

  Future<void> _editNoteAndTasks() async {
    final targetId = widget.student.learnerId ?? int.tryParse(widget.student.id);
    if (targetId == null || targetId <= 0) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EditNoteDialog(
        initialNote: _mentorNote,
        initialTasks: _currentTasks,
      ),
    );

    if (result == null || !mounted) return;

    final updatedNote = result['note'] as String;
    final updatedTasks = result['tasks'] as List<String>;

    final provider = context.read<ExpertLearnersProvider>();
    final ok = await provider.saveMentorNote(
      learnerId: targetId,
      note: updatedNote,
      assignedTasks: updatedTasks,
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _mentorNote = updatedNote;
        _currentTasks = updatedTasks;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mentor notes saved'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to save mentor note'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ListView(
            controller: scrollController,
            children: [
              const SizedBox(height: 12),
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
              const SizedBox(height: 20),

              // Header with mentee info
              Row(
                children: [
                  _LearnerAvatar(
                    name: student.name,
                    avatarUrl: student.avatarUrl,
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          student.goal,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${student.completedSessions} sessions with you',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Action Buttons row
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        final targetId =
                            student.learnerId ?? int.tryParse(student.id);
                        if (targetId != null) {
                          openChatWithUser(context, targetId);
                        }
                      },
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text('Open Chat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ExpertTodaySessionsScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: const Text('Schedule'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Private Mentor Notes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Private Mentor Notes',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _editNoteAndTasks,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(_mentorNote.isEmpty ? 'Add Note' : 'Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.sticky_note_2_outlined,
                      color: Color(0xFFD97706),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _mentorNote.isNotEmpty
                            ? _mentorNote
                            : 'No mentor notes added yet. Tap Edit to record progress observations.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF92400E),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Completed Milestones
              const Text(
                'Completed Milestones',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (_completedMilestones.isEmpty)
                const Text(
                  'No milestones completed yet.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._completedMilestones.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF22C55E),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            m,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),

              // Assigned Tasks
              const Text(
                'Assigned Tasks for Next Session',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (_currentTasks.isEmpty)
                const Text(
                  'No pending tasks assigned.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._currentTasks.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_loadingDetails)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              if (_recentSessions.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Recent Sessions',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ..._recentSessions.take(5).map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.video_call_outlined,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s['topic'] ?? 'Mentorship'} • ${s['date'] ?? ''} ${s['timeSlot'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            (s['status'] ?? '').toString(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }
}

class _EditNoteDialog extends StatefulWidget {
  final String initialNote;
  final List<String> initialTasks;

  const _EditNoteDialog({
    required this.initialNote,
    required this.initialTasks,
  });

  @override
  State<_EditNoteDialog> createState() => _EditNoteDialogState();
}

class _EditNoteDialogState extends State<_EditNoteDialog> {
  late final TextEditingController _noteCtrl;
  late final TextEditingController _tasksCtrl;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController(text: widget.initialNote);
    _tasksCtrl = TextEditingController(text: widget.initialTasks.join('\n'));
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _tasksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text(
        'Edit Mentor Note & Tasks',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Private Mentor Note',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write private mentorship observations...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Assigned Tasks (one per line)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _tasksCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Task 1\nTask 2',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final tasks = _tasksCtrl.text
                .split('\n')
                .map((line) => line.trim())
                .where((line) => line.isNotEmpty)
                .toList();
            Navigator.pop(context, {
              'note': _noteCtrl.text.trim(),
              'tasks': tasks,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
