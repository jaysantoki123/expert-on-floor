import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_booking_model.dart';
import 'package:flutter_application_1/models/expert_dashboard_model.dart';

void main() {
  group('ExpertBookingItem Model Tests', () {
    test('fromJson parses booking details and status correctly', () {
      final json = {
        'id': 42,
        'learnerId': 10,
        'expertId': 5,
        'sessionType': 'Video Call',
        'date': '2026-11-20',
        'timeSlot': '14:00',
        'durationMinutes': 60,
        'topic': 'Cloud Architecture',
        'bookingStatus': 'CONFIRMED',
        'paymentStatus': 'PAID',
        'amount': 1500.0,
        'meetingLink': 'https://meet.jit.si/session-42',
        'createdAt': '2026-11-19T08:30:00.000Z',
        'learner': {
          'id': 10,
          'name': 'Amit Verma',
          'email': 'amit@example.com',
          'profileImage': null,
        },
      };

      final item = ExpertBookingItem.fromJson(json);

      expect(item.id, 42);
      expect(item.learnerId, 10);
      expect(item.expertId, 5);
      expect(item.sessionType, 'Video Call');
      expect(item.date, '2026-11-20');
      expect(item.durationMinutes, 60);
      expect(item.topic, 'Cloud Architecture');
      expect(item.isConfirmed, isTrue);
      expect(item.isPending, isFalse);
      expect(item.isCompleted, isFalse);
      expect(item.isCancelled, isFalse);
      expect(item.meetingLink, 'https://meet.jit.si/session-42');
      expect(item.learner?.name, 'Amit Verma');
    });

    test('status getters work accurately for pending and cancelled', () {
      final pendingItem = ExpertBookingItem(
        id: 1,
        learnerId: 2,
        expertId: 3,
        sessionType: '1-on-1',
        date: '2026-11-20',
        timeSlot: '10:00',
        durationMinutes: 45,
        bookingStatus: 'PENDING',
        paymentStatus: 'PENDING',
        amount: 999.0,
      );
      expect(pendingItem.isPending, isTrue);
      expect(pendingItem.isConfirmed, isFalse);

      final cancelledItem = ExpertBookingItem(
        id: 2,
        learnerId: 2,
        expertId: 3,
        sessionType: '1-on-1',
        date: '2026-11-20',
        timeSlot: '11:00',
        durationMinutes: 45,
        bookingStatus: 'CANCELLED',
        paymentStatus: 'REFUNDED',
        amount: 999.0,
      );
      expect(cancelledItem.isCancelled, isTrue);

      final rejectedItem = ExpertBookingItem(
        id: 3,
        learnerId: 2,
        expertId: 3,
        sessionType: '1-on-1',
        date: '2026-11-20',
        timeSlot: '12:00',
        durationMinutes: 45,
        bookingStatus: 'REJECTED',
        paymentStatus: 'REFUNDED',
        amount: 999.0,
      );
      expect(rejectedItem.isCancelled, isTrue);

      final paymentPendingItem = ExpertBookingItem(
        id: 45,
        learnerId: 17,
        expertId: 22,
        sessionType: 'video',
        date: '2026-11-27',
        timeSlot: '14:00',
        durationMinutes: 60,
        bookingStatus: 'PAYMENT_PENDING',
        paymentStatus: 'UNPAID',
        amount: 2000.0,
      );
      expect(paymentPendingItem.isPaymentPending, isTrue);
      expect(paymentPendingItem.isPending, isFalse);
      expect(paymentPendingItem.isConfirmed, isFalse);
    });

    test('toJson produces valid serializable map', () {
      final item = ExpertBookingItem(
        id: 10,
        learnerId: 20,
        expertId: 30,
        sessionType: 'Mock Interview',
        date: '2026-11-22',
        timeSlot: '16:00',
        durationMinutes: 60,
        topic: 'Dart & Flutter Testing',
        bookingStatus: 'COMPLETED',
        paymentStatus: 'PAID',
        amount: 2500.0,
        learner: LearnerSummary(id: 20, name: 'Sneha'),
      );

      final map = item.toJson();

      expect(map['id'], 10);
      expect(map['bookingStatus'], 'COMPLETED');
      expect(map['amount'], 2500.0);
      expect(map['learner']['name'], 'Sneha');
    });
  });
}
