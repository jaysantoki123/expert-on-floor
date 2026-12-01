import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/providers/expert_resources_provider.dart';
import 'package:flutter_application_1/repositories/learning_resources_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_resources_screen.dart';
import 'package:flutter_application_1/screens/learner/session_detail_screen.dart';
import 'package:flutter_application_1/screens/learner/session_history_screen.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super.withClient(http.Client());

  http.Response Function(String path)? onGet;
  http.Response Function(String path, Object? body)? onPost;
  http.Response Function(String path, Object? body)? onPut;
  http.Response Function(String path)? onDelete;

  @override
  Future<http.Response> get(String path, {Map<String, String>? headers}) async {
    if (onGet != null) return onGet!(path);
    return http.Response('{"success":true,"data":[]}', 200);
  }

  @override
  Future<http.Response> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    if (onPost != null) return onPost!(path, body);
    return http.Response('{"success":true,"data":{}}', 200);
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

  @override
  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
  }) async {
    if (onDelete != null) return onDelete!(path);
    return http.Response('{"success":true}', 200);
  }
}

void main() {
  group('LearningResourcesRepository & Provider tests', () {
    test('fetchResources parses list & stats without mock fallbacks', () async {
      final client = _FakeApiClient()
        ..onGet = (path) {
          expect(path, '/experts/resources');
          return http.Response(
            jsonEncode({
              'success': true,
              'stats': {
                'totalItems': 2,
                'totalDownloads': 47,
                'menteeOnlyCount': 1,
              },
              'data': [
                {
                  'id': 11,
                  'expertId': 5,
                  'title': 'System Design Notes PDF',
                  'description': 'Distributed cache patterns',
                  'category': 'Architecture',
                  'fileType': 'pdf',
                  'url': 'https://res.cloudinary.com/demo/raw/upload/v1/notes.pdf',
                  'fileSizeLabel': '1.8 MB',
                  'isMenteeOnly': true,
                  'downloads': 30,
                },
                {
                  'id': 12,
                  'expertId': 5,
                  'title': 'Flutter CI Template',
                  'description': 'GitHub Actions setup',
                  'category': 'Code Templates',
                  'fileType': 'code',
                  'url': 'https://github.com/example/ci',
                  'isMenteeOnly': false,
                  'downloads': 17,
                },
              ],
            }),
            200,
          );
        };

      final provider = ExpertResourcesProvider(
        repository: LearningResourcesRepository(apiClient: client),
      );
      await provider.fetchResources();

      expect(provider.stats.totalItems, 2);
      expect(provider.stats.totalDownloads, 47);
      expect(provider.stats.menteeOnlyCount, 1);
      expect(provider.resources.length, 2);

      provider.setCategory('Architecture');
      expect(provider.filteredResources.length, 1);
      expect(provider.filteredResources.first.title, 'System Design Notes PDF');
    });

    test('addResource & deleteResource sync provider list and stats', () async {
      final client = _FakeApiClient()
        ..onGet = (_) {
          return http.Response(
            jsonEncode({
              'success': true,
              'stats': {'totalItems': 0, 'totalDownloads': 0, 'menteeOnlyCount': 0},
              'data': [],
            }),
            200,
          );
        }
        ..onPost = (path, body) {
          expect(path, '/experts/resources');
          final map = body as Map;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 99,
                'expertId': 5,
                'title': map['title'],
                'description': map['description'],
                'category': map['category'],
                'fileType': map['fileType'],
                'url': map['url'],
                'isMenteeOnly': map['isMenteeOnly'],
                'downloads': 0,
              },
            }),
            201,
          );
        }
        ..onDelete = (path) {
          expect(path, '/experts/resources/99');
          return http.Response(jsonEncode({'success': true}), 200);
        };

      final provider = ExpertResourcesProvider(
        repository: LearningResourcesRepository(apiClient: client),
      );
      await provider.fetchResources();

      final added = await provider.addResource(
        title: 'Clean Arch Kit',
        description: 'Boilerplate repo',
        category: 'Code Templates',
        fileType: 'code',
        url: 'https://github.com/example/kit',
        isMenteeOnly: true,
      );

      expect(added, isTrue);
      expect(provider.stats.totalItems, 1);
      expect(provider.stats.menteeOnlyCount, 1);

      final deleted = await provider.deleteResource(provider.resources.first);
      expect(deleted, isTrue);
      expect(provider.resources, isEmpty);
      expect(provider.stats.totalItems, 0);
    });
  });

  group('ExpertResourcesScreen & SessionDetailScreen Widget Tests', () {
    testWidgets('ExpertResourcesScreen displays dynamic stats, cards, and publishes resource', (
      WidgetTester tester,
    ) async {
      final client = _FakeApiClient()
        ..onGet = (_) {
          return http.Response(
            jsonEncode({
              'success': true,
              'stats': {'totalItems': 1, 'totalDownloads': 12, 'menteeOnlyCount': 1},
              'data': [
                {
                  'id': 10,
                  'expertId': 5,
                  'title': 'Dynamic Architecture Guide',
                  'description': 'Layer rules',
                  'category': 'Architecture',
                  'fileType': 'pdf',
                  'url': 'https://example.com/guide.pdf',
                  'isMenteeOnly': true,
                  'downloads': 12,
                },
              ],
            }),
            200,
          );
        }
        ..onPost = (path, body) {
          final map = body as Map;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 11,
                'expertId': 5,
                'title': map['title'],
                'description': map['description'],
                'category': map['category'],
                'fileType': map['fileType'],
                'url': map['url'],
                'isMenteeOnly': map['isMenteeOnly'],
                'downloads': 0,
              },
            }),
            201,
          );
        };

      final provider = ExpertResourcesProvider(
        repository: LearningResourcesRepository(apiClient: client),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ExpertResourcesProvider>.value(
          value: provider,
          child: const MaterialApp(home: ExpertResourcesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamic stats present; old mock values absent
      expect(find.text('1'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('1 Exclusive'), findsOneWidget);
      expect(find.text('984'), findsNothing);
      expect(find.text('Dynamic Architecture Guide'), findsOneWidget);

      // Open Share Resource modal & publish a new link resource
      await tester.tap(find.text('Share Resource'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Provider Testing Handbook');
      await tester.enterText(fields.at(1), 'https://example.com/provider.pdf');
      await tester.enterText(fields.at(2), 'Complete widget testing checklist');
      await tester.tap(find.text('Publish Resource'));
      await tester.pumpAndSettle();

      expect(find.text('Provider Testing Handbook'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('SessionDetailScreen loads real sessionSummary & resources from booking API', (
      WidgetTester tester,
    ) async {
      bool downloadRecorded = false;
      final client = _FakeApiClient()
        ..onGet = (path) {
          expect(path, '/bookings/77/resources');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'bookingId': 77,
                'expertId': 5,
                'topic': 'Flutter Clean Architecture',
                'sessionSummary':
                    'Reviewed dependency injection and unit-testing repositories cleanly.',
                'resources': [
                  {
                    'id': 33,
                    'expertId': 5,
                    'bookingId': 77,
                    'title': 'Clean Arch Diagram PDF',
                    'description': 'High-res diagram',
                    'category': 'Architecture',
                    'fileType': 'pdf',
                    'url': 'https://res.cloudinary.com/demo/raw/upload/v1/arch.pdf',
                    'fileSizeLabel': '1.2 MB',
                    'isMenteeOnly': true,
                    'downloads': 4,
                  },
                ],
              },
            }),
            200,
          );
        }
        ..onPost = (path, _) {
          if (path == '/experts/resources/33/download') {
            downloadRecorded = true;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 33,
                  'expertId': 5,
                  'bookingId': 77,
                  'title': 'Clean Arch Diagram PDF',
                  'description': 'High-res diagram',
                  'category': 'Architecture',
                  'fileType': 'pdf',
                  'url': 'https://res.cloudinary.com/demo/raw/upload/v1/arch.pdf',
                  'fileSizeLabel': '1.2 MB',
                  'isMenteeOnly': true,
                  'downloads': 5,
                },
              }),
              200,
            );
          }
          return http.Response('{"success":true}', 200);
        };

      const session = SessionModel(
        id: 's_77',
        bookingId: 77,
        expertId: 5,
        expertName: 'Dr. Mentor',
        expertRole: 'Principal Architect',
        topic: 'Flutter Clean Architecture',
        date: '25 Nov, 2026',
        time: '4:00 PM',
        duration: '60 min',
        type: 'Video Call',
        status: 'completed',
        price: 1500,
        avatarColor: Colors.green,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SessionDetailScreen(
            session: session,
            resourcesRepository: LearningResourcesRepository(apiClient: client),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamic summary & resource rendered; hardcoded mock items gone
      expect(
        find.text('Reviewed dependency injection and unit-testing repositories cleanly.'),
        findsOneWidget,
      );
      expect(find.text('Clean Arch Diagram PDF'), findsOneWidget);
      expect(find.text('Architecture • 1.2 MB'), findsOneWidget);
      expect(find.text('Session Notes'), findsNothing);
      expect(find.text('Useful Links'), findsNothing);

      // Tap shared resource to record download
      await tester.ensureVisible(find.text('Clean Arch Diagram PDF'));
      await tester.tap(find.text('Clean Arch Diagram PDF'));
      await tester.pumpAndSettle();
      expect(downloadRecorded, isTrue);
    });
  });
}
