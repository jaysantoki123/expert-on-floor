import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_storage.dart';
import '../models/learning_resource_model.dart';
import '../utils/api_constants.dart';

class LearningResourcesRepository {
  final ApiClient _apiClient;
  final SecureStorage _secureStorage;

  LearningResourcesRepository({
    ApiClient? apiClient,
    SecureStorage? secureStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _secureStorage = secureStorage ?? SecureStorage();

  Future<ExpertResourcesBundle> fetchMyResources({String? category}) async {
    final baseRelative = ApiConstants.expertResourcesUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final endpoint =
        (category != null &&
            category.trim().isNotEmpty &&
            category.toLowerCase() != 'all')
        ? '$baseRelative?${Uri(queryParameters: {'category': category.trim()}).query}'
        : baseRelative;

    final response = await _apiClient.get(endpoint);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw UnknownException('Unexpected response format from server');
    }
    if (response.statusCode >= 400 || decoded['success'] != true) {
      throw UnknownException(
        decoded['message']?.toString() ?? 'Failed to fetch resources',
        statusCode: response.statusCode,
      );
    }

    final rawList = decoded['data'];
    final resources = rawList is List
        ? rawList
              .whereType<Map<String, dynamic>>()
              .map(LearningResourceItem.fromJson)
              .toList()
        : <LearningResourceItem>[];

    final rawStats = decoded['stats'];
    final stats = rawStats is Map<String, dynamic>
        ? LearningResourceStats.fromJson(rawStats)
        : LearningResourceStats(
            totalItems: resources.length,
            totalDownloads: resources.fold(0, (sum, r) => sum + r.downloads),
            menteeOnlyCount: resources.where((r) => r.isMenteeOnly).length,
          );

    return ExpertResourcesBundle(resources: resources, stats: stats);
  }

  Future<Map<String, dynamic>> uploadResourceFile(File file) async {
    final token = await _secureStorage.getToken();
    if (token == null || token.isEmpty) {
      throw AuthenticationException('Authentication token not found');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw UnknownException('Selected file is empty');
    }

    final filename = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'resource.pdf';

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiConstants.expertResourceUploadUrl),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes('resourceFile', bytes, filename: filename),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic> &&
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded['success'] == true &&
        decoded['data'] is Map<String, dynamic>) {
      return decoded['data'] as Map<String, dynamic>;
    }

    throw UnknownException(
      (decoded is Map ? decoded['message']?.toString() : null) ??
          'Failed to upload resource file',
      statusCode: response.statusCode,
    );
  }

  Future<LearningResourceItem> createResource({
    required String title,
    required String description,
    required String category,
    required String fileType,
    required String url,
    String? publicId,
    String? fileSizeLabel,
    bool isMenteeOnly = false,
    int? bookingId,
    String? sessionSummary,
  }) async {
    final relativePath = ApiConstants.expertResourcesUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );

    final body = <String, dynamic>{
      'title': title,
      'description': description,
      'category': category,
      'fileType': fileType,
      'url': url,
      'isMenteeOnly': isMenteeOnly,
      'publicId': ?publicId,
      'fileSizeLabel': ?fileSizeLabel,
      'bookingId': ?bookingId,
      'sessionSummary': ?sessionSummary,
    };

    final response = await _apiClient.post(relativePath, body: body);
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> &&
        response.statusCode < 400 &&
        decoded['success'] == true &&
        decoded['data'] is Map<String, dynamic>) {
      return LearningResourceItem.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    }

    throw UnknownException(
      (decoded is Map ? decoded['message']?.toString() : null) ??
          'Failed to publish learning resource',
      statusCode: response.statusCode,
    );
  }

  Future<LearningResourceItem> updateResource({
    required dynamic id,
    String? title,
    String? description,
    String? category,
    String? fileType,
    String? url,
    bool? isMenteeOnly,
  }) async {
    final relativePath = ApiConstants.expertResourceByIdUrl(id).replaceFirst(
      ApiConstants.baseUrl,
      '',
    );

    final body = <String, dynamic>{
      'title': ?title,
      'description': ?description,
      'category': ?category,
      'fileType': ?fileType,
      'url': ?url,
      'isMenteeOnly': ?isMenteeOnly,
    };

    final response = await _apiClient.put(relativePath, body: body);
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> &&
        response.statusCode < 400 &&
        decoded['success'] == true &&
        decoded['data'] is Map<String, dynamic>) {
      return LearningResourceItem.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    }

    throw UnknownException(
      (decoded is Map ? decoded['message']?.toString() : null) ??
          'Failed to update learning resource',
      statusCode: response.statusCode,
    );
  }

  Future<void> deleteResource(dynamic id) async {
    final relativePath = ApiConstants.expertResourceByIdUrl(id).replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.delete(relativePath);
    final decoded = jsonDecode(response.body);
    if (response.statusCode >= 400 ||
        (decoded is Map && decoded['success'] != true)) {
      throw UnknownException(
        (decoded is Map ? decoded['message']?.toString() : null) ??
            'Failed to delete learning resource',
        statusCode: response.statusCode,
      );
    }
  }

  Future<BookingResourcesBundle> fetchBookingResources(int bookingId) async {
    final relativePath = ApiConstants.bookingResourcesUrl(bookingId)
        .replaceFirst(ApiConstants.baseUrl, '');

    final response = await _apiClient.get(relativePath);
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> &&
        response.statusCode < 400 &&
        decoded['success'] == true &&
        decoded['data'] is Map<String, dynamic>) {
      return BookingResourcesBundle.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    }

    throw UnknownException(
      (decoded is Map ? decoded['message']?.toString() : null) ??
          'Failed to load session resources',
      statusCode: response.statusCode,
    );
  }

  Future<LearningResourceItem> recordDownload(dynamic resourceId) async {
    final relativePath = ApiConstants.expertResourceDownloadUrl(resourceId)
        .replaceFirst(ApiConstants.baseUrl, '');

    final response = await _apiClient.post(relativePath);
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> &&
        response.statusCode < 400 &&
        decoded['success'] == true &&
        decoded['data'] is Map<String, dynamic>) {
      return LearningResourceItem.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    }

    throw UnknownException(
      (decoded is Map ? decoded['message']?.toString() : null) ??
          'Failed to record download',
      statusCode: response.statusCode,
    );
  }
}
