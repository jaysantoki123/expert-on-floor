class ExpertCertificateItem {
  final int id;
  final String title;
  final String issuer;
  final String? issueDate;
  final String? expiryDate;
  final String? credentialId;
  final String fileUrl;
  final String status; // 'verified', 'pending', 'rejected'
  final String? rejectionReason;
  final String? createdAt;

  ExpertCertificateItem({
    required this.id,
    required this.title,
    required this.issuer,
    this.issueDate,
    this.expiryDate,
    this.credentialId,
    required this.fileUrl,
    required this.status,
    this.rejectionReason,
    this.createdAt,
  });

  factory ExpertCertificateItem.fromJson(Map<String, dynamic> json) {
    return ExpertCertificateItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? '',
      issuer: json['issuer']?.toString() ?? '',
      issueDate: json['issueDate']?.toString(),
      expiryDate: json['expiryDate']?.toString(),
      credentialId: json['credentialId']?.toString(),
      fileUrl: json['fileUrl']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      rejectionReason: json['rejectionReason']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'issuer': issuer,
    'issueDate': issueDate,
    'expiryDate': expiryDate,
    'credentialId': credentialId,
    'fileUrl': fileUrl,
    'status': status,
    'rejectionReason': rejectionReason,
    'createdAt': createdAt,
  };
}

class ExpertAchievementItem {
  final String id;
  final String title;
  final String description;
  final String category;
  final String year;
  final String? proofUrl;

  ExpertAchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.year,
    this.proofUrl,
  });

  factory ExpertAchievementItem.fromJson(Map<String, dynamic> json) {
    return ExpertAchievementItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Award',
      year: json['year']?.toString() ?? '',
      proofUrl: json['proofUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'year': year,
    'proofUrl': proofUrl,
  };
}

class ExpertIdentityProofItem {
  final String idType;
  final String? idNumberMasked;
  final String? nameOnId;
  final String? documentUrl;
  final String status; // 'verified', 'pending', 'rejected', 'not_submitted'
  final String? submittedAt;

  ExpertIdentityProofItem({
    required this.idType,
    this.idNumberMasked,
    this.nameOnId,
    this.documentUrl,
    required this.status,
    this.submittedAt,
  });

  factory ExpertIdentityProofItem.fromJson(Map<String, dynamic> json) {
    return ExpertIdentityProofItem(
      idType: json['idType']?.toString() ?? 'Aadhaar Card',
      idNumberMasked: json['idNumberMasked']?.toString(),
      nameOnId: json['nameOnId']?.toString(),
      documentUrl: json['documentUrl']?.toString(),
      status: json['status']?.toString() ?? 'verified',
      submittedAt: json['submittedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'idType': idType,
    'idNumberMasked': idNumberMasked,
    'nameOnId': nameOnId,
    'documentUrl': documentUrl,
    'status': status,
    'submittedAt': submittedAt,
  };
}

class ExpertPanCardItem {
  final String? panNumberMasked;
  final String? nameOnPan;
  final String? documentUrl;
  final String status; // 'verified', 'pending', 'rejected', 'not_submitted'
  final String? submittedAt;

  ExpertPanCardItem({
    this.panNumberMasked,
    this.nameOnPan,
    this.documentUrl,
    required this.status,
    this.submittedAt,
  });

  factory ExpertPanCardItem.fromJson(Map<String, dynamic> json) {
    return ExpertPanCardItem(
      panNumberMasked: json['panNumberMasked']?.toString(),
      nameOnPan: json['nameOnPan']?.toString(),
      documentUrl: json['documentUrl']?.toString(),
      status: json['status']?.toString() ?? 'verified',
      submittedAt: json['submittedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'panNumberMasked': panNumberMasked,
    'nameOnPan': nameOnPan,
    'documentUrl': documentUrl,
    'status': status,
    'submittedAt': submittedAt,
  };
}

class VerificationStepItem {
  final String id;
  final String title;
  final String description;
  final String status; // 'verified', 'pending', 'action_required'
  final String? iconName;

  VerificationStepItem({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.iconName,
  });

  factory VerificationStepItem.fromJson(Map<String, dynamic> json) {
    return VerificationStepItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      iconName: json['iconName']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status,
    'iconName': iconName,
  };
}

class ExpertVerificationData {
  final String overallStatus; // 'verified', 'pending', 'rejected'
  final int trustScore;
  final String tierLabel;
  final List<VerificationStepItem> steps;
  final List<ExpertCertificateItem> certificates;
  final List<ExpertAchievementItem> achievements;
  final ExpertIdentityProofItem? identityProof;
  final ExpertPanCardItem? panCard;

  ExpertVerificationData({
    required this.overallStatus,
    this.trustScore = 75,
    this.tierLabel = 'Tier 2 Verified',
    required this.steps,
    this.certificates = const [],
    this.achievements = const [],
    this.identityProof,
    this.panCard,
  });

  factory ExpertVerificationData.fromJson(Map<String, dynamic> json) {
    final stepsList = json['steps'];
    final certsList = json['certificates'];
    final achsList = json['achievements'];
    final idJson = json['identityProof'];
    final panJson = json['panCard'];

    return ExpertVerificationData(
      overallStatus: json['overallStatus']?.toString() ?? 'pending',
      trustScore: (json['trustScore'] as num?)?.toInt() ?? 75,
      tierLabel: json['tierLabel']?.toString() ?? 'Tier 2 Verified',
      steps: stepsList is List
          ? stepsList
              .whereType<Map<String, dynamic>>()
              .map((e) => VerificationStepItem.fromJson(e))
              .toList()
          : [],
      certificates: certsList is List
          ? certsList
              .whereType<Map<String, dynamic>>()
              .map((e) => ExpertCertificateItem.fromJson(e))
              .toList()
          : [],
      achievements: achsList is List
          ? achsList
              .whereType<Map<String, dynamic>>()
              .map((e) => ExpertAchievementItem.fromJson(e))
              .toList()
          : [],
      identityProof: idJson is Map<String, dynamic>
          ? ExpertIdentityProofItem.fromJson(idJson)
          : null,
      panCard: panJson is Map<String, dynamic>
          ? ExpertPanCardItem.fromJson(panJson)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'overallStatus': overallStatus,
    'trustScore': trustScore,
    'tierLabel': tierLabel,
    'steps': steps.map((s) => s.toJson()).toList(),
    'certificates': certificates.map((c) => c.toJson()).toList(),
    'achievements': achievements.map((a) => a.toJson()).toList(),
    'identityProof': identityProof?.toJson(),
    'panCard': panCard?.toJson(),
  };
}
