class LearningResourceStats {
  final int totalItems;
  final int totalDownloads;
  final int menteeOnlyCount;

  const LearningResourceStats({
    required this.totalItems,
    required this.totalDownloads,
    required this.menteeOnlyCount,
  });

  const LearningResourceStats.empty()
      : totalItems = 0,
        totalDownloads = 0,
        menteeOnlyCount = 0;

  factory LearningResourceStats.fromJson(Map<String, dynamic> json) {
    return LearningResourceStats(
      totalItems: (json['totalItems'] as num?)?.toInt() ?? 0,
      totalDownloads: (json['totalDownloads'] as num?)?.toInt() ?? 0,
      menteeOnlyCount: (json['menteeOnlyCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class LearningResourceItem {
  final String id;
  final int? resourceId;
  final int expertId;
  final int? bookingId;
  final String title;
  final String description;
  final String category;
  final String fileType; // 'pdf', 'code', 'doc', 'link', 'video'
  final String url;
  final String? publicId;
  final String? fileSizeLabel;
  final int downloads;
  final bool isMenteeOnly;
  final String? createdAt;

  const LearningResourceItem({
    required this.id,
    this.resourceId,
    required this.expertId,
    this.bookingId,
    required this.title,
    required this.description,
    required this.category,
    required this.fileType,
    required this.url,
    this.publicId,
    this.fileSizeLabel,
    required this.downloads,
    required this.isMenteeOnly,
    this.createdAt,
  });

  LearningResourceItem copyWith({
    String? id,
    int? resourceId,
    int? expertId,
    int? bookingId,
    String? title,
    String? description,
    String? category,
    String? fileType,
    String? url,
    String? publicId,
    String? fileSizeLabel,
    int? downloads,
    bool? isMenteeOnly,
    String? createdAt,
  }) {
    return LearningResourceItem(
      id: id ?? this.id,
      resourceId: resourceId ?? this.resourceId,
      expertId: expertId ?? this.expertId,
      bookingId: bookingId ?? this.bookingId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      fileType: fileType ?? this.fileType,
      url: url ?? this.url,
      publicId: publicId ?? this.publicId,
      fileSizeLabel: fileSizeLabel ?? this.fileSizeLabel,
      downloads: downloads ?? this.downloads,
      isMenteeOnly: isMenteeOnly ?? this.isMenteeOnly,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory LearningResourceItem.fromJson(Map<String, dynamic> json) {
    final parsedId = json['id'] is int
        ? json['id'] as int
        : int.tryParse(json['id']?.toString() ?? '');

    return LearningResourceItem(
      id: json['id']?.toString() ?? '',
      resourceId: parsedId,
      expertId: json['expertId'] is int
          ? json['expertId'] as int
          : int.tryParse(json['expertId']?.toString() ?? '0') ?? 0,
      bookingId: json['bookingId'] is int
          ? json['bookingId'] as int
          : int.tryParse(json['bookingId']?.toString() ?? ''),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Other',
      fileType: json['fileType']?.toString() ?? 'link',
      url: json['url']?.toString() ?? '',
      publicId: json['publicId']?.toString(),
      fileSizeLabel: json['fileSizeLabel']?.toString(),
      downloads: (json['downloads'] as num?)?.toInt() ?? 0,
      isMenteeOnly: json['isMenteeOnly'] == true,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'expertId': expertId,
    'bookingId': bookingId,
    'title': title,
    'description': description,
    'category': category,
    'fileType': fileType,
    'url': url,
    'publicId': publicId,
    'fileSizeLabel': fileSizeLabel,
    'downloads': downloads,
    'isMenteeOnly': isMenteeOnly,
    'createdAt': createdAt,
  };
}

class ExpertResourcesBundle {
  final List<LearningResourceItem> resources;
  final LearningResourceStats stats;

  const ExpertResourcesBundle({
    required this.resources,
    required this.stats,
  });
}

class BookingResourcesBundle {
  final int bookingId;
  final int expertId;
  final String topic;
  final String sessionSummary;
  final List<LearningResourceItem> resources;

  const BookingResourcesBundle({
    required this.bookingId,
    required this.expertId,
    required this.topic,
    required this.sessionSummary,
    required this.resources,
  });

  factory BookingResourcesBundle.fromJson(Map<String, dynamic> json) {
    final rawResources = json['resources'];
    final items = rawResources is List
        ? rawResources
              .whereType<Map<String, dynamic>>()
              .map(LearningResourceItem.fromJson)
              .toList()
        : <LearningResourceItem>[];

    return BookingResourcesBundle(
      bookingId: (json['bookingId'] as num?)?.toInt() ?? 0,
      expertId: (json['expertId'] as num?)?.toInt() ?? 0,
      topic: json['topic']?.toString() ?? 'Mentorship Session',
      sessionSummary: json['sessionSummary']?.toString() ?? '',
      resources: items,
    );
  }
}
