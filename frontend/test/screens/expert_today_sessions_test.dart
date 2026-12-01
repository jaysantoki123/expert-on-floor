import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/models/expert_booking_model.dart';
import 'package:flutter_application_1/models/expert_dashboard_model.dart';
import 'package:flutter_application_1/providers/expert_dashboard_provider.dart';
import 'package:flutter_application_1/repositories/expert_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_availability_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_booking_detail_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_today_sessions_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_video_session_screen.dart';

class TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

class FakeExpertRepository extends Fake implements ExpertRepository {
  final List<ExpertBookingItem> todaySessions;
  final ExpertDashboardData? dashboardData;
  int loadCount = 0;

  FakeExpertRepository({
    this.todaySessions = const [],
    this.dashboardData,
  });

  @override
  Future<ExpertDashboardData> getDashboard() async {
    loadCount++;
    return dashboardData ??
        ExpertDashboardData(
          totalEarnings: 0,
          upcomingSessions: todaySessions.length,
          completedSessions: 0,
          avgRating: 5.0,
          totalReviews: 0,
          recentReviews: [],
        );
  }

  @override
  Future<List<ExpertBookingItem>> getTodaySessions({String? date}) async {
    return todaySessions;
  }
}

Finder findRichText(String text) {
  return find.byWidgetPredicate((widget) {
    if (widget is RichText) {
      return widget.text.toPlainText().contains(text);
    }
    return false;
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExpertTodaySessionsScreen Tests', () {
    testWidgets('Empty state displays default metrics and elegant fallback banners without fake data', (tester) async {
      final fakeRepo = FakeExpertRepository(todaySessions: []);
      final provider = ExpertDashboardProvider(repository: fakeRepo);
      await provider.loadDashboard();

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: provider,
            child: const ExpertTodaySessionsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Top metrics should evaluate to '00', '0.0 hrs', '₹0 net'
      expect(find.text('00'), findsOneWidget);
      expect(findRichText('0.0 hrs'), findsOneWidget);
      expect(findRichText('₹0 net'), findsOneWidget);

      // Verify no fake dummy data is present
      expect(find.text('Sarah Jenkins'), findsNothing);
      expect(find.text('Strategic Marketing Review'), findsNothing);
      expect(find.text('Michael Chen'), findsNothing);
      expect(find.text('Amanda Lopez'), findsNothing);
      expect(find.text('Team Sync'), findsNothing);
      expect(find.text('08'), findsNothing);
      expect(findRichText('6.5 hrs'), findsNothing);
      expect(findRichText('₹420 net'), findsNothing);

      // Verify elegant fallback banners
      expect(find.text('No Session Currently Ongoing'), findsOneWidget);
      expect(
        find.text('You have no active appointments right now. Check your schedule below.'),
        findsOneWidget,
      );
      expect(find.text('No Sessions Scheduled Today'), findsOneWidget);
      expect(
        find.text('You have no appointments scheduled for today.\nManage your available slots to open more sessions.'),
        findsOneWidget,
      );
    });

    testWidgets('Renders ongoing confirmed session with Join Now button navigating to ExpertVideoSessionScreen', (tester) async {
      final now = DateTime.now();
      final todayDateStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final startTime = now.subtract(const Duration(minutes: 10));
      final timeSlotStr =
          '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}';

      final ongoingSessionItem = ExpertBookingItem(
        id: 101,
        learnerId: 42,
        expertId: 1,
        sessionType: 'video',
        date: todayDateStr,
        timeSlot: timeSlotStr,
        durationMinutes: 60,
        topic: 'Advanced System Architecture',
        bookingStatus: 'CONFIRMED',
        paymentStatus: 'PAID',
        amount: 2500.0,
        createdAt: now.subtract(const Duration(days: 1)),
        learner: LearnerSummary(
          id: 42,
          name: 'Devon Miles',
          email: 'devon@example.com',
          profileImage: '',
        ),
      );

      final fakeRepo = FakeExpertRepository(todaySessions: [ongoingSessionItem]);
      final provider = ExpertDashboardProvider(repository: fakeRepo);
      await provider.loadDashboard();

      final navObserver = TestNavigatorObserver();

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navObserver],
          home: ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: provider,
            child: const ExpertTodaySessionsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Metrics
      expect(find.text('01'), findsOneWidget);
      expect(findRichText('1.0 hrs'), findsOneWidget);
      expect(findRichText('₹2500 net'), findsOneWidget);

      // LIVE badge and learner details
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Devon Miles'), findsAtLeastNWidgets(1));
      expect(find.text('Advanced System Architecture'), findsAtLeastNWidgets(1));
      expect(find.text('Started 10m ago'), findsOneWidget);
      expect(find.text('Join Now'), findsOneWidget);

      // Tap 'Join Now' button
      await tester.tap(find.text('Join Now'));

      expect(navObserver.pushedRoutes.length, 2);
      final pushedRoute = navObserver.pushedRoutes.last as MaterialPageRoute;
      final targetWidget = pushedRoute.builder(tester.element(find.byType(ExpertTodaySessionsScreen)));
      expect(targetWidget, isA<ExpertVideoSessionScreen>());
      final videoScreen = targetWidget as ExpertVideoSessionScreen;
      expect(videoScreen.menteeName, 'Devon Miles');
      expect(videoScreen.sessionTitle, 'Advanced System Architecture');
    });

    testWidgets('Tapping schedule card navigates to ExpertBookingDetailScreen with item data', (tester) async {
      final now = DateTime.now();
      final todayDateStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final scheduledItem = ExpertBookingItem(
        id: 202,
        learnerId: 55,
        expertId: 1,
        sessionType: '1-on-1 Mentorship',
        date: todayDateStr,
        timeSlot: '14:30', // 02:30 PM
        durationMinutes: 45,
        topic: 'Career Growth Strategy',
        bookingStatus: 'CONFIRMED',
        paymentStatus: 'PAID',
        amount: 1500.0,
        createdAt: now.subtract(const Duration(days: 2)),
        learner: LearnerSummary(
          id: 55,
          name: 'Sophia Wang',
          email: 'sophia@example.com',
          profileImage: '',
        ),
      );

      final fakeRepo = FakeExpertRepository(todaySessions: [scheduledItem]);
      final provider = ExpertDashboardProvider(repository: fakeRepo);
      await provider.loadDashboard();

      final navObserver = TestNavigatorObserver();

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navObserver],
          home: ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: provider,
            child: const ExpertTodaySessionsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Formatted 12-hour time in schedule card
      expect(find.text('02:30'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);
      expect(find.text('Sophia Wang'), findsOneWidget);
      expect(find.text('Career Growth Strategy'), findsOneWidget);
      expect(find.text('45m'), findsOneWidget);

      // Tap on schedule card
      await tester.tap(find.text('Sophia Wang'));

      expect(navObserver.pushedRoutes.length, 2);
      final pushedRoute = navObserver.pushedRoutes.last as MaterialPageRoute;
      final targetWidget = pushedRoute.builder(tester.element(find.byType(ExpertTodaySessionsScreen)));
      expect(targetWidget, isA<ExpertBookingDetailScreen>());
      final detailScreen = targetWidget as ExpertBookingDetailScreen;
      expect(detailScreen.data.learnerName, 'Sophia Wang');
      expect(detailScreen.data.topic, 'Career Growth Strategy');
      expect(detailScreen.data.amount, 1500.0);
    });

    testWidgets('Tapping Schedule New Session button navigates to ExpertAvailabilityScreen', (tester) async {
      final fakeRepo = FakeExpertRepository(todaySessions: []);
      final provider = ExpertDashboardProvider(repository: fakeRepo);
      await provider.loadDashboard();

      final navObserver = TestNavigatorObserver();

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navObserver],
          home: ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: provider,
            child: const ExpertTodaySessionsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Find FloatingActionButton
      expect(find.text('Schedule New Session'), findsOneWidget);
      await tester.tap(find.text('Schedule New Session'));

      expect(navObserver.pushedRoutes.length, 2);
      final pushedRoute = navObserver.pushedRoutes.last as MaterialPageRoute;
      final targetWidget = pushedRoute.builder(tester.element(find.byType(ExpertTodaySessionsScreen)));
      expect(targetWidget, isA<ExpertAvailabilityScreen>());
    });

    testWidgets('Post-frame callback in initState triggers loadDashboard on provider', (tester) async {
      final fakeRepo = FakeExpertRepository(todaySessions: []);
      final provider = ExpertDashboardProvider(repository: fakeRepo);
      expect(fakeRepo.loadCount, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ExpertDashboardProvider>.value(
            value: provider,
            child: const ExpertTodaySessionsScreen(),
          ),
        ),
      );

      // Initial pump triggers postFrameCallback
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(fakeRepo.loadCount, greaterThanOrEqualTo(1));
    });
  });
}
