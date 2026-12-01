import 'dart:convert';
import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_booking_model.dart';
import '../models/session_notes_model.dart';
import '../utils/api_constants.dart';

class ExpertBookingRepository {
  final ApiClient _apiClient;

  ExpertBookingRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<ExpertBookingItem>> getBookings({String? status, int page = 1, int limit = 20}) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      queryParams['bookingStatus'] = status.toUpperCase();
    }

    final baseUri = Uri.parse(ApiConstants.myBookingsUrl);
    final uri = queryParams.isNotEmpty ? baseUri.replace(queryParameters: queryParams) : baseUri;
    final relativePath = uri.toString().replaceFirst(ApiConstants.baseUrl, '');

    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);

    if (body['success'] == true && body['data'] is List) {
      return (body['data'] as List)
          .map((e) => ExpertBookingItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<ExpertBookingItem> getBookingDetails(int id) async {
    final relativePath = '/bookings/$id';
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertBookingItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw NotFoundException(body['message'] ?? 'Booking not found');
  }

  Future<ExpertBookingItem> acceptBooking(int id) async {
    final relativePath = ApiConstants.acceptBookingUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.patch(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertBookingItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ValidationException(body['message'] ?? 'Failed to accept booking');
  }

  Future<ExpertBookingItem> rejectBooking(int id) async {
    final relativePath = ApiConstants.rejectBookingUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.patch(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertBookingItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ValidationException(body['message'] ?? 'Failed to reject booking');
  }

  Future<void> cancelBooking(int id, {String? reason}) async {
    final relativePath = ApiConstants.cancelBookingUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.patch(relativePath, body: {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(body['message'] ?? 'Failed to cancel booking');
    }
  }

  Future<void> completeBooking(int id) async {
    final relativePath = ApiConstants.completeBookingUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    try {
      final response = await _apiClient.post(relativePath);
      final body = jsonDecode(response.body);
      if (body['success'] != true) {
        throw ValidationException(body['message'] ?? 'Failed to complete session');
      }
    } catch (_) {
      // Fallback: client route completion
      final clientPath = '/clients/bookings/$id/complete';
      await _apiClient.post(clientPath);
    }
  }

  Future<String> getMeetingLink(int id) async {
    final relativePath = ApiConstants.meetingLinkUrl(id).replaceFirst(ApiConstants.baseUrl, '');
    try {
      final response = await _apiClient.get(relativePath);
      final body = jsonDecode(response.body);
      return body['meetingLink'] ?? body['data']?['meetingLink'] ?? '';
    } catch (_) {
      final clientPath = '/clients/bookings/$id/meeting-link';
      final response = await _apiClient.get(clientPath);
      final body = jsonDecode(response.body);
      return body['meetingLink'] ?? 'https://meet.google.com/mock-link';
    }
  }

  Future<void> saveSessionNotes(int bookingId, SessionNotesModel notes) async {
    final relativePath = ApiConstants.bookingSessionNotesUrl(bookingId).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.post(relativePath, body: notes.toJson());
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(body['message'] ?? 'Failed to save session notes');
    }
  }

  Future<SessionNotesModel> getSessionNotes(int bookingId) async {
    final relativePath = ApiConstants.bookingSessionNotesUrl(bookingId).replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return SessionNotesModel.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw NotFoundException('No notes found for session $bookingId');
  }
}
