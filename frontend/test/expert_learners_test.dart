import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/providers/expert_learners_provider.dart';
import 'package:flutter_application_1/repositories/expert_learners_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_learners_screen.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super.withClient(http.Client());

  http.Response Function(String endpoint)? onGet;
  http.Response Function(String endpoint, Object? body)? onPut;

  @override
  Future<http.Response> get(String path, {Map<String, String>? headers}) async {
    if (onGet != null) return onGet!(path);
    return http.Response('{"success":true,"data":[]}', 200);
  }

  @override
  Future<http.Response> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    if (onPut != null) return onPut!(path, body);
    return http.Response('{"success":true,"data":{}}', 200);
  }
}

void main() {
  group('ExpertLearnersRepository & Provider dynamic tests', () {
    test('fetchLearnersWithStats parses learners & header stats without fake defaults', () async {
      final apiClient = _FakeApiClient()
        ..onGet = (endpoint) {
          expect(endpoint, '/experts/learners');
          return http.Response(
            jsonEncode({
              'success': true,
              'stats': {
                'totalMentees': 7,
                'activeNow': 4,
                'totalMilestones': 12,
                'satisfactionRating': 4.7,
              },
              'data': [
                {
                  'id': '101',
                  'learnerId': 101,
                  'name': 'Karan Joshi',
                  'goal': 'Backend Scalability',
                  'avatarUrl': null,
                  'completedSessions': 3,
                  'upcomingSessions': 1,
                  'nextSession': '2026-11-26, 11:00',
                  'roadmapProgress': 0.65,
                  'lastActive': '1 hour ago',
                  'status': 'Active',
                  'completedMilestones': ['SQL Indexing', 'Caching'],
                  'currentTasks': ['Design rate limiter'],
                  'mentorNote': 'Making fast progress.',
                },
              ],
            }),
            200,
          );
        };

      final repo = ExpertLearnersRepository(apiClient: apiClient);
      final result = await repo.fetchLearnersWithStats();

      expect(result.stats.totalMentees, 7);
      expect(result.stats.activeNow, 4);
      expect(result.stats.totalMilestones, 12);
      expect(result.stats.satisfactionRating, 4.7);
      expect(result.learners.length, 1);
      expect(result.learners.first.name, 'Karan Joshi');
      expect(result.learners.first.mentorNote, 'Making fast progress.');
    });

    test('fetchLearners exposes error instead of returning hardcoded mock students', () async {
      final apiClient = _FakeApiClient()
        ..onGet = (_) => http.Response(
          jsonEncode({'success': false, 'message': 'Server unavailable'}),
          500,
        );

      final provider = ExpertLearnersProvider(
        repository: ExpertLearnersRepository(apiClient: apiClient),
      );

      await provider.fetchLearners();

      expect(provider.learners, isEmpty);
      expect(provider.errorMessage, contains('Server unavailable'));
    });

    test('saveMentorNote persists note & assignedTasks and updates provider state', () async {
      final apiClient = _FakeApiClient()
        ..onGet = (_) {
          return http.Response(
            jsonEncode({
              'success': true,
              'stats': {
                'totalMentees': 1,
                'activeNow': 1,
                'totalMilestones': 1,
                'satisfactionRating': 5.0,
              },
              'data': [
                {
                  'id': '101',
                  'learnerId': 101,
                  'name': 'Karan Joshi',
                  'goal': 'Backend Scalability',
                  'completedSessions': 2,
                  'nextSession': 'None scheduled',
                  'roadmapProgress': 0.5,
                  'lastActive': 'Today',
                  'status': 'Active',
                  'completedMilestones': ['SQL Indexing'],
                  'currentTasks': ['Old task'],
                  'mentorNote': 'Initial note',
                },
              ],
            }),
            200,
          );
        }
        ..onPut = (endpoint, body) {
          expect(endpoint, '/experts/learners/101/note');
          final map = body as Map;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'learnerId': 101,
                'mentorNote': map['note'],
                'assignedTasks': map['assignedTasks'],
              },
            }),
            200,
          );
        };

      final provider = ExpertLearnersProvider(
        repository: ExpertLearnersRepository(apiClient: apiClient),
      );
      await provider.fetchLearners();

      final ok = await provider.saveMentorNote(
        learnerId: 101,
        note: 'Updated observation',
        assignedTasks: ['New task A', 'New task B'],
      );

      expect(ok, isTrue);
      expect(provider.learners.first.mentorNote, 'Updated observation');
      expect(provider.learners.first.currentTasks, ['New task A', 'New task B']);
    });
  });

  group('ExpertLearnersScreen Widget Tests', () {
    testWidgets('renders dynamic API stats, cards, search/filter, and empty state', (
      WidgetTester tester,
    ) async {
      final apiClient = _FakeApiClient()
        ..onGet = (endpoint) {
          if (endpoint == '/experts/learners') {
            return http.Response(
              jsonEncode({
                'success': true,
                'stats': {
                  'totalMentees': 7,
                  'activeNow': 4,
                  'totalMilestones': 12,
                  'satisfactionRating': 4.7,
                },
                'data': [
                  {
                    'id': '201',
                    'learnerId': 201,
                    'name': 'Neha Kapoor',
                    'goal': 'Cloud DevOps Roadmap',
                    'completedSessions': 5,
                    'nextSession': '2026-11-28, 14:00',
                    'roadmapProgress': 0.8,
                    'lastActive': '3 hours ago',
                    'status': 'Active',
                    'completedMilestones': ['Docker Basics', 'Kubernetes Intro'],
                    'currentTasks': ['Configure Ingress'],
                    'mentorNote': 'Strong Kubernetes grasp',
                  },
                  {
                    'id': '202',
                    'learnerId': 202,
                    'name': 'Vikram Rao',
                    'goal': 'System Architecture',
                    'completedSessions': 4,
                    'nextSession': 'None scheduled',
                    'roadmapProgress': 1.0,
                    'lastActive': '5 days ago',
                    'status': 'Completed',
                    'completedMilestones': ['Microservices'],
                    'currentTasks': [],
                    'mentorNote': '',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'mentorNote': 'Strong Kubernetes grasp',
                'completedMilestones': ['Docker Basics', 'Kubernetes Intro'],
                'assignedTasks': ['Configure Ingress'],
                'recentSessions': [],
              },
            }),
            200,
          );
        }
        ..onPut = (endpoint, body) {
          final map = body as Map;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'learnerId': 201,
                'mentorNote': map['note'],
                'assignedTasks': map['assignedTasks'],
              },
            }),
            200,
          );
        };

      final provider = ExpertLearnersProvider(
        repository: ExpertLearnersRepository(apiClient: apiClient),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ExpertLearnersProvider>.value(
          value: provider,
          child: const MaterialApp(home: ExpertLearnersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamic stats verified; hardcoded mock names absent
      expect(find.text('7'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('4.7★'), findsOneWidget);
      expect(find.text('Priya Mehta'), findsNothing);
      expect(find.text('42'), findsNothing);

      expect(find.text('Neha Kapoor'), findsOneWidget);
      expect(find.text('Vikram Rao'), findsOneWidget);

      // Filter by Completed
      await tester.tap(find.text('Completed').first);
      await tester.pumpAndSettle();
      expect(find.text('Neha Kapoor'), findsNothing);
      expect(find.text('Vikram Rao'), findsOneWidget);

      // Reset filter to All & open detail sheet for Neha Kapoor
      await tester.tap(find.text('All').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Neha Kapoor'));
      await tester.pumpAndSettle();

      expect(find.text('Private Mentor Notes'), findsOneWidget);
      expect(find.text('Strong Kubernetes grasp'), findsOneWidget);
      expect(find.text('Docker Basics'), findsOneWidget);
      expect(find.text('Configure Ingress'), findsOneWidget);

      // Edit mentor note
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Mentor Note & Tasks'), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ).first,
        'Updated backend note',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Updated backend note'), findsOneWidget);
    });

    testWidgets('renders empty state cleanly when backend returns zero learners', (
      WidgetTester tester,
    ) async {
      final apiClient = _FakeApiClient()
        ..onGet = (_) => http.Response(
          jsonEncode({
            'success': true,
            'stats': {
              'totalMentees': 0,
              'activeNow': 0,
              'totalMilestones': 0,
              'satisfactionRating': 0,
            },
            'data': [],
          }),
          200,
        );

      final provider = ExpertLearnersProvider(
        repository: ExpertLearnersRepository(apiClient: apiClient),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ExpertLearnersProvider>.value(
          value: provider,
          child: const MaterialApp(home: ExpertLearnersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Learners Yet'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Priya Mehta'), findsNothing);
    });
  });
}
