import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/models/expert_booking_model.dart';
import 'package:flutter_application_1/providers/expert_bookings_provider.dart';
import 'package:flutter_application_1/repositories/expert_booking_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_bookings_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_booking_detail_screen.dart';

class FakeExpertBookingRepository extends Fake implements ExpertBookingRepository {
  final List<ExpertBookingItem> bookings;
  FakeExpertBookingRepository(this.bookings);

  @override
  Future<List<ExpertBookingItem>> getBookings({String? status, int page = 1, int limit = 20}) async {
    return bookings;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PAYMENT_PENDING Expert Screens Tests', () {
    final booking45Json = {
      'id': 45,
      'learnerId': 17,
      'expertId': 22,
      'sessionType': 'video',
      'date': '2026-11-27',
      'timeSlot': '14:00',
      'durationMinutes': 60,
      'topic': 'Session with Vikramaditya Roy',
      'bookingStatus': 'PAYMENT_PENDING',
      'paymentStatus': 'UNPAID',
      'amount': 2000.0,
      'createdAt': '2026-11-20T11:37:03.000Z',
      'learner': {
        'id': 17,
        'name': 'Jay Santokiiii',
        'email': 'jaysantoki786@gmail.com',
        'profileImage': null,
      },
    };

    testWidgets('PAYMENT_PENDING booking appears in Upcoming tab with banner in ExpertBookingsScreen', (tester) async {
      final bookingItem = ExpertBookingItem.fromJson(booking45Json);
      final fakeRepo = FakeExpertBookingRepository([bookingItem]);
      final provider = ExpertBookingsProvider(repository: fakeRepo);
      await provider.fetchBookings();

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ExpertBookingsProvider>.value(
            value: provider,
            child: const ExpertBookingsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check upcoming tab and badge count is 1
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Past'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);

      // Check booking card fields
      expect(find.text('Jay Santokiiii'), findsOneWidget);
      expect(find.text('Session with Vikramaditya Roy'), findsOneWidget);
      expect(find.text('Payment Pending'), findsOneWidget);

      // Check action banner for PAYMENT_PENDING
      expect(find.text('Accepted • Awaiting Learner Payment'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);

      // Ensure Accept/Reject buttons are NOT shown for PAYMENT_PENDING
      expect(find.text('Accept'), findsNothing);
      expect(find.text('Reject'), findsNothing);
    });

    testWidgets('PAYMENT_PENDING details screen displays status chip, link text, and informative banner', (tester) async {
      final bookingItem = ExpertBookingItem.fromJson(booking45Json);
      final bookingData = ExpertBookingData.fromBookingItem(bookingItem);
      final fakeRepo = FakeExpertBookingRepository([bookingItem]);
      final provider = ExpertBookingsProvider(repository: fakeRepo);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ExpertBookingsProvider>.value(
            value: provider,
            child: ExpertBookingDetailScreen(data: bookingData),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check status chip displays STATUS: AWAITING PAYMENT
      expect(find.text('STATUS: AWAITING PAYMENT'), findsOneWidget);

      // Check meeting link text
      expect(find.text('Meeting link activated upon learner payment'), findsOneWidget);

      // Check informative banner
      expect(find.text('Awaiting Learner Payment'), findsOneWidget);
      expect(
        find.text(
          'You have accepted this session. Once the learner completes payment, the session will be confirmed and the meeting room will be activated.',
        ),
        findsOneWidget,
      );

      // Check Cancel Session button exists
      expect(find.text('Cancel Session'), findsOneWidget);

      // Check Accept button does not exist (since already accepted)
      expect(find.text('Accept Session'), findsNothing);
    });

    test('ExpertBookingItem model correctly handles PAYMENT_PENDING flags', () {
      final item = ExpertBookingItem.fromJson(booking45Json);
      expect(item.id, 45);
      expect(item.isPaymentPending, isTrue);
      expect(item.isPending, isFalse);
      expect(item.isConfirmed, isFalse);
      expect(item.isCompleted, isFalse);
      expect(item.isCancelled, isFalse);
    });

    test('Filter logic correctly places PAYMENT_PENDING in upcoming tab', () {
      final item = ExpertBookingItem.fromJson(booking45Json);
      final data = ExpertBookingData.fromBookingItem(item);

      final all = [data];

      final upcoming = all.where((b) {
        final s = b.status.toUpperCase();
        return s == 'CONFIRMED' || s == 'PENDING' || s == 'PAYMENT_PENDING';
      }).toList();

      final past = all.where((b) {
        return b.status.toUpperCase() == 'COMPLETED';
      }).toList();

      final cancelled = all.where((b) {
        final s = b.status.toUpperCase();
        return s == 'CANCELLED' || s == 'REJECTED';
      }).toList();

      expect(upcoming.length, 1);
      expect(past.length, 0);
      expect(cancelled.length, 0);
      expect(upcoming.first.status, 'PAYMENT_PENDING');
    });
  });
}
