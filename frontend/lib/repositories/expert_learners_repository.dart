import 'dart:convert';

import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_learner_model.dart';
import '../utils/api_constants.dart';

class ExpertLearnersRepository {
  final ApiClient _apiClient;

  ExpertLearnersRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  Future<ExpertLearnersResponse> fetchLearnersWithStats({
    String? filter,
    String? search,
  }) async {
    final baseRelative = ApiConstants.expertLearnersUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );

    final queryParams = <String, String>{};
    if (filter != null && filter.isNotEmpty && filter.toLowerCase() != 'all') {
      queryParams['filter'] = filter;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final endpoint = queryParams.isEmpty
        ? baseRelative
        : '$baseRelative?${Uri(queryParameters: queryParams).query}';

    final response = await _apiClient.get(endpoint);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw UnknownException('Unexpected response format from server');
    }

    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw UnknownException(
        decoded['message']?.toString() ?? 'Failed to fetch learners',
        statusCode: response.statusCode,
      );
    }

    final rawList = decoded['data'];
    final learners = rawList is List
        ? rawList
              .whereType<Map<String, dynamic>>()
              .map(ExpertLearnerItem.fromJson)
              .toList()
        : <ExpertLearnerItem>[];

    final rawStats = decoded['stats'];
    final stats = rawStats is Map<String, dynamic>
        ? ExpertLearnerStats.fromJson(rawStats)
        : ExpertLearnerStats(
            totalMentees: learners.length,
            activeNow: learners.where((l) => l.status == 'Active').length,
            totalMilestones: learners.fold(
              0,
              (sum, l) => sum + l.completedMilestones.length,
            ),
            satisfactionRating: 0.0,
          );

    return ExpertLearnersResponse(learners: learners, stats: stats);
  }

  Future<List<ExpertLearnerItem>> getLearners({String? filter}) async {
    final result = await fetchLearnersWithStats(filter: filter);
    return result.learners;
  }

  Future<Map<String, dynamic>> getLearnerProgress(int learnerId) async {
    final relativePath = ApiConstants.expertLearnerProgressUrl(learnerId)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body is Map<String, dynamic> &&
        response.statusCode < 400 &&
        body['success'] == true &&
        body['data'] is Map<String, dynamic>) {
      return body['data'] as Map<String, dynamic>;
    }
    throw UnknownException(
      (body is Map ? body['message']?.toString() : null) ??
          'Failed to load learner progress',
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> saveMentorNote({
    required int learnerId,
    required String note,
    List<String>? assignedTasks,
  }) async {
    final relativePath = ApiConstants.expertLearnerNoteUrl(learnerId)
        .replaceFirst(ApiConstants.baseUrl, '');

    final payload = <String, dynamic>{
      'note': note,
      'assignedTasks': ?assignedTasks,
    };

    final response = await _apiClient.put(relativePath, body: payload);
    final body = jsonDecode(response.body);
    if (body is Map<String, dynamic> &&
        response.statusCode < 400 &&
        body['success'] == true &&
        body['data'] is Map<String, dynamic>) {
      return body['data'] as Map<String, dynamic>;
    }
    throw UnknownException(
      (body is Map ? body['message']?.toString() : null) ??
          'Failed to save mentor note',
      statusCode: response.statusCode,
    );
  }
}
