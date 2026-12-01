import 'package:flutter/material.dart';

class ExpertModel {
  final String id;
  final String? userId;
  final String name;
  final String role;
  final String? profileImage;
  final String experience;
  final double rating;
  final int price;
  final List<String> skills;
  final String bio;
  // New fields for ExpertProfileScreen
  final Color avatarColor;
  final bool isOnline;
  final String title;
  final String company;
  final int reviews;
  final int pricePerHour;
  final String location;
  final List<String> services;
  final Map<String, List<String>> availability;
  final List<String> blockedDates;
  final Map<String, List<String>> dateOverrides;
  final bool vacationMode;

  ExpertModel({
    required this.id,
    this.userId,
    required this.name,
    required this.role,
    this.profileImage,
    required this.experience,
    required this.rating,
    required this.price,
    required this.skills,
    required this.bio,
    // Default values for new fields
    this.avatarColor = const Color(0xFF0F9D58),
    this.isOnline = true,
    required this.title,
    this.company = 'Company',
    this.reviews = 120,
    required this.pricePerHour,
    this.location = 'San Francisco, CA',
    this.services = const ['1:1 Session', 'Code Review', 'Project Consultation'],
    this.availability = const {},
    this.blockedDates = const [],
    this.dateOverrides = const {},
    this.vacationMode = false,
  });

  // Compatibility getters
  String get category => title; // Use title as category fallback
  double get avgRating => rating;
  int get expertId => int.tryParse(id) ?? 0;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'role': role,
      'profileImage': profileImage,
      'experience': experience,
      'rating': rating,
      'price': price,
      'skills': skills,
      'bio': bio,
      'avatarColor': avatarColor.toARGB32(),
      'isOnline': isOnline,
      'title': title,
      'company': company,
      'reviews': reviews,
      'pricePerHour': pricePerHour,
      'location': location,
      'services': services,
      'availability': availability,
      'blockedDates': blockedDates,
      'dateOverrides': dateOverrides,
      'vacationMode': vacationMode,
    };
  }

  static Map<String, List<String>> _parseStringListMap(dynamic jsonVal) {
    if (jsonVal == null || jsonVal is! Map) return const {};
    final Map<String, List<String>> result = {};
    jsonVal.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value.map((e) => e.toString()).toList();
      }
    });
    return result;
  }

  static Map<String, List<String>> _parseAvailability(dynamic jsonVal) {
    if (jsonVal == null || jsonVal is! Map) return const {};
    try {
      final Map<String, dynamic> map = Map<String, dynamic>.from(jsonVal);
      if (map['weeklySchedule'] is Map) {
        return _parseStringListMap(map['weeklySchedule']);
      }
      final Map<String, List<String>> flat = {};
      map.forEach((key, value) {
        if (value is List) {
          flat[key] = value.map((e) => e.toString()).toList();
        }
      });
      return flat;
    } catch (_) {
      return const {};
    }
  }

  static List<String> _parseBlockedDates(dynamic jsonVal) {
    if (jsonVal is! Map) return const [];
    final raw = jsonVal['blockedDates'];
    if (raw is List) {
      return raw.map((e) => e.toString().split('T').first).toList();
    }
    return const [];
  }

  static Map<String, List<String>> _parseDateOverrides(dynamic jsonVal) {
    if (jsonVal is! Map) return const {};
    return _parseStringListMap(jsonVal['dateOverrides']);
  }

  static bool _parseVacationMode(dynamic jsonVal, bool parsedIsOnline) {
    if (jsonVal is Map && jsonVal['vacationMode'] is bool) {
      return jsonVal['vacationMode'] as bool;
    }
    return !parsedIsOnline;
  }

  factory ExpertModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'])
        : null;

    final parsedName = json['name'] ?? userMap?['name'] ?? 'Unknown';
    final parsedProfileImage = json['profileImage'] ??
        json['profile_image'] ??
        userMap?['profileImage'] ??
        userMap?['profile_image'];

    final parsedTitle = json['title'] ?? json['category'] ?? 'Expert';
    final parsedRole = json['role'] ?? json['title'] ?? json['category'] ?? 'Expert';

    String parsedExperience;
    if (json['experience'] != null && json['experience'].toString().trim().isNotEmpty) {
      parsedExperience = json['experience'].toString();
    } else if (json['experienceYears'] != null) {
      parsedExperience = '${json['experienceYears']}+ yrs exp';
    } else {
      parsedExperience = 'New Expert';
    }

    final rawPrice = json['pricePerHour'] ?? json['price'] ?? 0;
    final parsedPrice = rawPrice is num
        ? rawPrice.toInt()
        : (int.tryParse(rawPrice.toString()) ?? 0);

    final rawRating = json['avgRating'] ?? json['rating'] ?? 0.0;
    final parsedRating = rawRating is num
        ? rawRating.toDouble()
        : (double.tryParse(rawRating.toString()) ?? 0.0);

    final rawReviews = json['totalReviews'] ?? json['reviews'] ?? 0;
    final parsedReviews = rawReviews is num
        ? rawReviews.toInt()
        : (int.tryParse(rawReviews.toString()) ?? 0);

    final rawOnline = json['isOnline'] ?? json['isAvailable'] ?? true;
    final parsedIsOnline = rawOnline is bool ? rawOnline : true;

    return ExpertModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ??
          json['user_id']?.toString() ??
          userMap?['id']?.toString(),
      name: parsedName,
      role: parsedRole,
      profileImage: parsedProfileImage,
      experience: parsedExperience,
      rating: parsedRating,
      price: parsedPrice,
      skills: (json['skills'] is List)
          ? (json['skills'] as List).map((s) {
              if (s is Map) return s['name']?.toString() ?? '';
              return s?.toString() ?? '';
            }).where((s) => s.isNotEmpty).toList()
          : [],
      bio: json['bio'] ?? '',
      avatarColor: json['avatarColor'] != null
          ? Color(int.parse(json['avatarColor'].toString()))
          : const Color(0xFF0F9D58),
      isOnline: parsedIsOnline,
      title: parsedTitle,
      company: json['company'] ?? 'ExpertMentor',
      reviews: parsedReviews,
      pricePerHour: parsedPrice,
      location: json['location'] ?? 'Remote',
      services: List<String>.from(json['services'] ??
          ['1:1 Session', 'Code Review', 'Project Consultation']),
      availability: _parseAvailability(json['availability']),
      blockedDates: _parseBlockedDates(json['availability']),
      dateOverrides: _parseDateOverrides(json['availability']),
      vacationMode: _parseVacationMode(json['availability'], parsedIsOnline),
    );
  }
}
