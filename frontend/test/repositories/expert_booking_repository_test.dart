import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/exceptions/app_exceptions.dart';
import 'package:flutter_application_1/models/session_notes_model.dart';
import 'package:flutter_application_1/repositories/expert_booking_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ExpertBookingRepository Tests', () {
    test('acceptBooking updates status to CONFIRMED on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, contains('/bookings/42/accept'));
        final responseBody = {
          'success': true,
          'data': {
            'id': 42,
            'learnerId': 10,
            'expertId': 5,
            'sessionType': 'Video Call',
            'date': '2026-11-20',
            'timeSlot': '14:00',
            'durationMinutes': 60,
            'bookingStatus': 'CONFIRMED',
            'paymentStatus': 'PAID',
            'amount': 1500.0,
          }
        };
        return http.Response(jsonEncode(responseBody), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertBookingRepository(apiClient: ApiClient.withClient(mockClient));
      final updated = await repo.acceptBooking(42);

      expect(updated.id, 42);
      expect(updated.isConfirmed, isTrue);
    });

    test('acceptBooking throws ConflictException on HTTP 409 conflict/slot clash', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Slot time overlap with another session'}),
          409,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertBookingRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.acceptBooking(42), throwsA(isA<ConflictException>()));
    });

    test('completeBooking completes session on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, contains('/bookings/42/complete'));
        return http.Response(jsonEncode({'success': true, 'message': 'Session completed'}), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertBookingRepository(apiClient: ApiClient.withClient(mockClient));

      await expectLater(repo.completeBooking(42), completes);
    });

    test('saveSessionNotes posts summary and returns successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, contains('/bookings/42/notes'));
        final body = jsonDecode(request.body);
        expect(body['summary'], 'Session went great.');
        return http.Response(jsonEncode({'success': true}), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertBookingRepository(apiClient: ApiClient.withClient(mockClient));
      final notes = SessionNotesModel(
        summary: 'Session went great.',
        privateNote: 'Solid understanding.',
        actionItems: ['Read docs'],
        resources: [],
        menteeRating: 5,
        feedbackTags: ['Prepared'],
      );

      await expectLater(repo.saveSessionNotes(42, notes), completes);
    });

    test('getMeetingLink returns video URL on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/bookings/42/meeting-link'));
        return http.Response(
          jsonEncode({'success': true, 'data': {'meetingLink': 'https://meet.jit.si/sess-42'}}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = ExpertBookingRepository(apiClient: ApiClient.withClient(mockClient));
      final link = await repo.getMeetingLink(42);

      expect(link, 'https://meet.jit.si/sess-42');
    });
  });
}
