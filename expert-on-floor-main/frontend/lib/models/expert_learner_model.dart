class ExpertLearnerStats {
  final int totalMentees;
  final int activeNow;
  final int totalMilestones;
  final double satisfactionRating;

  const ExpertLearnerStats({
    required this.totalMentees,
    required this.activeNow,
    required this.totalMilestones,
    required this.satisfactionRating,
  });

  const ExpertLearnerStats.empty()
      : totalMentees = 0,
        activeNow = 0,
        totalMilestones = 0,
        satisfactionRating = 0.0;

  factory ExpertLearnerStats.fromJson(Map<String, dynamic> json) {
    return ExpertLearnerStats(
      totalMentees: (json['totalMentees'] as num?)?.toInt() ?? 0,
      activeNow: (json['activeNow'] as num?)?.toInt() ?? 0,
      totalMilestones: (json['totalMilestones'] as num?)?.toInt() ?? 0,
      satisfactionRating: (json['satisfactionRating'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ExpertLearnersResponse {
  final List<ExpertLearnerItem> learners;
  final ExpertLearnerStats stats;

  const ExpertLearnersResponse({
    required this.learners,
    required this.stats,
  });
}

class ExpertLearnerItem {
  final String id;
  final int learnerId;
  final String name;
  final String? email;
  final String goal;
  final String? avatarUrl;
  final int completedSessions;
  final int upcomingSessions;
  final int totalSessions;
  final String nextSession;
  final double roadmapProgress;
  final String lastActive;
  final String status;
  final List<String> completedMilestones;
  final List<String> currentTasks;
  final String? mentorNote;

  ExpertLearnerItem({
    required this.id,
    required this.learnerId,
    required this.name,
    this.email,
    required this.goal,
    this.avatarUrl,
    required this.completedSessions,
    this.upcomingSessions = 0,
    this.totalSessions = 0,
    required this.nextSession,
    required this.roadmapProgress,
    required this.lastActive,
    required this.status,
    required this.completedMilestones,
    required this.currentTasks,
    this.mentorNote,
  });

  ExpertLearnerItem copyWith({
    String? id,
    int? learnerId,
    String? name,
    String? email,
    String? goal,
    String? avatarUrl,
    int? completedSessions,
    int? upcomingSessions,
    int? totalSessions,
    String? nextSession,
    double? roadmapProgress,
    String? lastActive,
    String? status,
    List<String>? completedMilestones,
    List<String>? currentTasks,
    String? mentorNote,
  }) {
    return ExpertLearnerItem(
      id: id ?? this.id,
      learnerId: learnerId ?? this.learnerId,
      name: name ?? this.name,
      email: email ?? this.email,
      goal: goal ?? this.goal,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      completedSessions: completedSessions ?? this.completedSessions,
      upcomingSessions: upcomingSessions ?? this.upcomingSessions,
      totalSessions: totalSessions ?? this.totalSessions,
      nextSession: nextSession ?? this.nextSession,
      roadmapProgress: roadmapProgress ?? this.roadmapProgress,
      lastActive: lastActive ?? this.lastActive,
      status: status ?? this.status,
      completedMilestones: completedMilestones ?? this.completedMilestones,
      currentTasks: currentTasks ?? this.currentTasks,
      mentorNote: mentorNote ?? this.mentorNote,
    );
  }

  factory ExpertLearnerItem.fromJson(Map<String, dynamic> json) {
    final miles = json['completedMilestones'];
    final tasks = json['currentTasks'] ?? json['assignedTasks'];

    return ExpertLearnerItem(
      id: json['id']?.toString() ?? '',
      learnerId: json['learnerId'] is int
          ? json['learnerId'] as int
          : int.tryParse(json['learnerId']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      goal: json['goal']?.toString() ?? '',
      avatarUrl: json['avatarUrl']?.toString(),
      completedSessions: (json['completedSessions'] as num?)?.toInt() ?? 0,
      upcomingSessions: (json['upcomingSessions'] as num?)?.toInt() ?? 0,
      totalSessions: (json['totalSessions'] as num?)?.toInt() ?? 0,
      nextSession: json['nextSession']?.toString() ?? 'None scheduled',
      roadmapProgress: (json['roadmapProgress'] as num?)?.toDouble() ?? 0.0,
      lastActive: json['lastActive']?.toString() ?? 'Recently',
      status: json['status']?.toString() ?? 'Active',
      completedMilestones: miles is List
          ? miles.map((e) => e.toString()).toList()
          : [],
      currentTasks: tasks is List
          ? tasks.map((e) => e.toString()).toList()
          : [],
      mentorNote: json['mentorNote']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'learnerId': learnerId,
    'name': name,
    'email': email,
    'goal': goal,
    'avatarUrl': avatarUrl,
    'completedSessions': completedSessions,
    'upcomingSessions': upcomingSessions,
    'totalSessions': totalSessions,
    'nextSession': nextSession,
    'roadmapProgress': roadmapProgress,
    'lastActive': lastActive,
    'status': status,
    'completedMilestones': completedMilestones,
    'currentTasks': currentTasks,
    'mentorNote': mentorNote,
  };
}
