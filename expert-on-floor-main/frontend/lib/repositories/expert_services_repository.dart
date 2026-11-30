import 'dart:convert';
import '../core/network/api_client.dart';
import '../models/expert_service_model.dart';
import '../utils/api_constants.dart';

class ExpertServicesRepository {
  final ApiClient _apiClient;

  ExpertServicesRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Fetches all service packages for the authenticated expert.
  Future<List<ExpertServicePackage>> getServices() async {
    final relativePath = ApiConstants.expertServicesUrl.replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true) {
      if (body['data'] is List) {
        return (body['data'] as List)
            .map((e) => ExpertServicePackage.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      return [];
    }
    throw Exception(body['message'] ?? 'Failed to load expert services');
  }

  /// Creates a new service package for the authenticated expert.
  Future<ExpertServicePackage> createService(ExpertServicePackage service) async {
    final relativePath = ApiConstants.expertServicesUrl.replaceFirst(ApiConstants.baseUrl, '');
    final payload = service.toJson()..remove('id');
    final response = await _apiClient.post(relativePath, body: payload);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertServicePackage.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    }
    throw Exception(body['message'] ?? 'Failed to create service');
  }

  /// Updates an existing service package owned by the authenticated expert.
  Future<ExpertServicePackage> updateService(ExpertServicePackage service) async {
    final relativePath = ApiConstants.expertServiceItemUrl(service.id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.put(relativePath, body: service.toJson());
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertServicePackage.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    }
    throw Exception(body['message'] ?? 'Failed to update service');
  }

  /// Toggles the active status of a service package.
  Future<void> toggleService(String id) async {
    final relativePath = ApiConstants.expertServiceToggleUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.patch(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to toggle service status');
    }
  }

  /// Deletes a service package.
  Future<void> deleteService(String id) async {
    final relativePath = ApiConstants.expertServiceItemUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.delete(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to delete service');
    }
  }

  /// Publicly fetches active service packages for an expert by ID (resolves profile or user ID).
  Future<List<ExpertServicePackage>> getExpertServices(dynamic expertId) async {
    final relativePath = ApiConstants.expertPublicServicesUrl(expertId).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true) {
      if (body['data'] is List) {
        return (body['data'] as List)
            .map((e) => ExpertServicePackage.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      return [];
    }
    throw Exception(body['message'] ?? 'Failed to load services for expert');
  }
}
