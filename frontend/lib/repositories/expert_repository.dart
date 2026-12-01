import 'dart:convert';

import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_analytics_model.dart';
import '../models/expert_dashboard_model.dart';
import '../models/expert_booking_model.dart';
import '../models/expert_model.dart';
import '../utils/api_constants.dart';

class ExpertRepository {
  final ApiClient _apiClient;

  ExpertRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  Future<ExpertDashboardData> getDashboard() async {
    final relativePath = ApiConstants.expertDashboardUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);

    if (body['success'] == true && body['data'] != null) {
      return ExpertDashboardData.fromJson(body['data'] as Map<String, dynamic>);
    } else {
      throw ServerException(
        body['message'] ?? 'Failed to load expert dashboard',
      );
    }
  }

  Future<List<ExpertBookingItem>> getTodaySessions({String? date}) async {
    final localDate = date ?? DateTime.now().toIso8601String().split('T').first;
    final baseRelative = ApiConstants.expertTodaySessionsUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final relativePath = '$baseRelative?date=$localDate';
    try {
      final response = await _apiClient.get(relativePath);
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] is List) {
        return (body['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => ExpertBookingItem.fromJson(e))
            .toList();
      }
      return [];
    } catch (_) {
      // Fallback: query bookings from today onward
      final fallbackPath =
          '${ApiConstants.myBookingsUrl.replaceFirst(ApiConstants.baseUrl, '')}?status=upcoming';
      try {
        final fallbackRes = await _apiClient.get(fallbackPath);
        final body = jsonDecode(fallbackRes.body);
        if (body['data'] is List) {
          final allBookings = (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((e) => ExpertBookingItem.fromJson(e))
              .where((b) => b.isConfirmed || b.isPending || b.isPaymentPending)
              .toList();

          final todayList =
              allBookings.where((b) => b.date == localDate).toList();
          if (todayList.isNotEmpty) return todayList;

          final futureList =
              allBookings.where((b) => b.date.compareTo(localDate) > 0).toList();
          futureList.sort((a, b) {
            final cmp = a.date.compareTo(b.date);
            if (cmp != 0) return cmp;
            return a.timeSlot.compareTo(b.timeSlot);
          });
          return futureList;
        }
      } catch (_) {}
      return [];
    }
  }

  Future<ExpertModel> getProfile(String id) async {
    final relativePath = '/experts/$id';
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertModel.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw NotFoundException(body['message'] ?? 'Expert not found');
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final relativePath = ApiConstants.expertProfileUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.put(relativePath, body: updates);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(body['message'] ?? 'Failed to update profile');
    }
  }

  Future<List<Map<String, dynamic>>> getSkills() async {
    final relativePath = ApiConstants.expertSkillsUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    try {
      final response = await _apiClient.get(relativePath);
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] is List) {
        return (body['data'] as List).map((item) {
          if (item is Map) {
            return Map<String, dynamic>.from(item);
          } else {
            return {'name': item.toString(), 'level': 'Intermediate'};
          }
        }).toList();
      }
      return [];
    } catch (_) {
      try {
        final profilePath = ApiConstants.expertProfileUrl.replaceFirst(
          ApiConstants.baseUrl,
          '',
        );
        final res = await _apiClient.get(profilePath);
        final body = jsonDecode(res.body);
        if (body['success'] == true && body['data']?['skills'] is List) {
          return (body['data']['skills'] as List).map((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            } else {
              return {'name': item.toString(), 'level': 'Intermediate'};
            }
          }).toList();
        }
      } catch (_) {}
      return [];
    }
  }

  Future<void> updateSkills(List<Map<String, String>> skills) async {
    final relativePath = ApiConstants.expertSkillsUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    try {
      final response = await _apiClient.put(
        relativePath,
        body: {'skills': skills},
      );
      final body = jsonDecode(response.body);
      if (body['success'] != true) {
        throw ValidationException(body['message'] ?? 'Failed to update skills');
      }
    } catch (_) {
      // Fallback: update via profile endpoint
      final profilePath = ApiConstants.expertProfileUrl.replaceFirst(
        ApiConstants.baseUrl,
        '',
      );
      final res = await _apiClient.put(
        profilePath,
        body: {'skills': skills},
      );
      final body = jsonDecode(res.body);
      if (body['success'] != true) {
        throw ValidationException(body['message'] ?? 'Failed to update skills');
      }
    }
  }

  Future<Map<String, dynamic>> getMyAvailability() async {
    final relativePath = ApiConstants.expertMyAvailabilityUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true) {
      return (body['data'] as Map<String, dynamic>?) ?? {};
    }
    throw ServerException(
      body['message'] ?? 'Failed to load availability',
    );
  }

  Future<Map<String, dynamic>> getAvailability(String expertId) async {
    final relativePath = ApiConstants.expertAvailabilityUrl(expertId)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true) {
      return (body['data'] as Map<String, dynamic>?) ?? {};
    }
    throw ServerException(
      body['message'] ?? 'Failed to load availability',
    );
  }

  Future<Map<String, dynamic>> saveAvailability(
    Map<String, dynamic> availability, {
    String? expertId,
  }) async {
    final relativePath = ApiConstants.expertMyAvailabilityUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.put(
      relativePath,
      body: availability,
    );
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to save availability',
      );
    }
    return (body['data'] as Map<String, dynamic>?) ?? availability;
  }

  Future<void> toggleVacationMode(bool vacationMode) async {
    final relativePath = ApiConstants.expertVacationModeUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.patch(
      relativePath,
      body: {'vacationMode': vacationMode},
    );
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to update vacation mode',
      );
    }
  }

  Future<Map<String, dynamic>> blockDate(String date) async {
    final relativePath = ApiConstants.expertBlockDateUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.post(
      relativePath,
      body: {'date': date},
    );
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to block date',
      );
    }
    return (body['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<Map<String, dynamic>> unblockDate(String date) async {
    final relativePath = ApiConstants.expertUnblockDateUrl(date)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.delete(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to unblock date',
      );
    }
    return (body['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<ExpertBookingAnalyticsData> getBookingAnalytics({
    String range = '30d',
    String? startDate,
    String? endDate,
  }) async {
    final baseRelative = ApiConstants.expertAnalyticsUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final queryParams = <String, String>{'range': range};
    if (startDate != null && startDate.isNotEmpty) {
      queryParams['startDate'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      queryParams['endDate'] = endDate;
    }
    final uri = Uri(path: baseRelative, queryParameters: queryParams);
    final response = await _apiClient.get(uri.toString());
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return ExpertBookingAnalyticsData.fromJson(
        body['data'] as Map<String, dynamic>,
      );
    }
    throw ServerException(
      body['message'] ?? 'Failed to load booking analytics',
    );
  }
}
