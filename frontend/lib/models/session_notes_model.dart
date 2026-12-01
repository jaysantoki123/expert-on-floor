class SessionNotesModel {
  final String summary;
  final String privateNote;
  final List<String> actionItems;
  final List<String> resources;
  final int menteeRating;
  final List<String> feedbackTags;

  SessionNotesModel({
    required this.summary,
    required this.privateNote,
    required this.actionItems,
    required this.resources,
    required this.menteeRating,
    required this.feedbackTags,
  });

  factory SessionNotesModel.fromJson(Map<String, dynamic> json) {
    final actions = json['actionItems'];
    final res = json['resources'];
    final tags = json['feedbackTags'];

    return SessionNotesModel(
      summary: json['summary']?.toString() ?? '',
      privateNote: json['privateNote']?.toString() ?? '',
      actionItems: actions is List
          ? actions.map((e) => e.toString()).toList()
          : [],
      resources: res is List ? res.map((e) => e.toString()).toList() : [],
      menteeRating: (json['menteeRating'] as num?)?.toInt() ?? 5,
      feedbackTags: tags is List ? tags.map((e) => e.toString()).toList() : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'summary': summary,
    'privateNote': privateNote,
    'actionItems': actionItems,
    'resources': resources,
    'menteeRating': menteeRating,
    'feedbackTags': feedbackTags,
  };
}
