class ExpertServicePackage {
  final String id;
  final String title;
  final String description;
  final int durationMinutes;
  final double price;
  final String category;
  final bool isActive;
  final List<String> deliverables;

  ExpertServicePackage({
    required this.id,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.price,
    required this.category,
    required this.isActive,
    required this.deliverables,
  });

  ExpertServicePackage copyWith({
    String? id,
    String? title,
    String? description,
    int? durationMinutes,
    double? price,
    String? category,
    bool? isActive,
    List<String>? deliverables,
  }) {
    return ExpertServicePackage(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      price: price ?? this.price,
      category: category ?? this.category,
      isActive: isActive ?? this.isActive,
      deliverables: deliverables ?? this.deliverables,
    );
  }

  factory ExpertServicePackage.fromJson(Map<String, dynamic> json) {
    final deliv = json['deliverables'];
    return ExpertServicePackage(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 45,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      category: json['category']?.toString() ?? 'Mentorship',
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      deliverables: deliv is List ? deliv.map((e) => e.toString()).toList() : [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'durationMinutes': durationMinutes,
        'price': price,
        'category': category,
        'isActive': isActive,
        'deliverables': deliverables,
      };
}

