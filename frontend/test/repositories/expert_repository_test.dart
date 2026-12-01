import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/exceptions/app_exceptions.dart';
import 'package:flutter_application_1/repositories/expert_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ExpertRepository Tests', () {
    test('getDashboard returns ExpertDashboardData on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/experts/dashboard'));
        final responseBody = {
          'success': true,
          'data': {
            'totalEarnings': 12000.0,
            'upcomingSessions': 3,
            'completedSessions': 10,
            'avgRating': 4.9,
            'totalReviews': 15,
            'recentReviews': [],
          }
        };
        return http.Response(jsonEncode(responseBody), 200, headers: {'content-type': 'application/json'});
      });

      final apiClient = ApiClient.withClient(mockClient);
      final repo = ExpertRepository(apiClient: apiClient);

      final data = await repo.getDashboard();

      expect(data.totalEarnings, 12000.0);
      expect(data.upcomingSessions, 3);
      expect(data.avgRating, 4.9);
    });

    test('getTodaySessions returns list on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/experts/today-sessions'));
        final responseBody = {
          'success': true,
          'data': [
            {
              'id': 1,
              'learnerId': 10,
              'expertId': 5,
              'sessionType': '1-on-1',
              'date': '2026-11-20',
              'timeSlot': '10:00',
              'durationMinutes': 45,
              'bookingStatus': 'CONFIRMED',
              'paymentStatus': 'PAID',
              'amount': 1500.0,
            }
          ]
        };
        return http.Response(jsonEncode(responseBody), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertRepository(apiClient: ApiClient.withClient(mockClient));
      final sessions = await repo.getTodaySessions();

      expect(sessions, hasLength(1));
      expect(sessions.first.id, 1);
      expect(sessions.first.isConfirmed, isTrue);
    });

    test('throws ValidationException on HTTP 400', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Invalid input parameters'}),
          400,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getDashboard(), throwsA(isA<ValidationException>()));
    });

    test('throws AuthenticationException on HTTP 401', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Unauthorized token'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getDashboard(), throwsA(isA<AuthenticationException>()));
    });

    test('throws NotFoundException on HTTP 404', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Expert not found'}),
          404,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getDashboard(), throwsA(isA<NotFoundException>()));
    });

    test('throws ServerException on HTTP 500', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Internal Server Error'}),
          500,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getDashboard(), throwsA(isA<ServerException>()));
    });
  });
}
