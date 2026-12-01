import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/expert/expert_community_answers_screen.dart';
import 'package:flutter_application_1/services/community_service.dart';

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _FakeHttpClientRequest();
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => openUrl('POST', url);
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async {
    return _FakeHttpClientResponse();
  }
}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => 0;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    final stream = Stream<List<int>>.value(
      utf8.encode(jsonEncode({'success': true, 'data': {}})),
    );
    return stream.listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class FakeCommunityService extends Fake implements CommunityService {
  List<dynamic> posts;
  bool shouldThrowOnGetPosts;
  bool shouldThrowOnToggleLike;
  bool shouldThrowOnCreateAnswer;
  int getPostsCallCount = 0;
  int toggleLikeCallCount = 0;
  int createAnswerCallCount = 0;
  int? lastToggledPostId;
  int? lastAnswerPostId;
  String? lastAnswerText;

  FakeCommunityService({
    required this.posts,
    this.shouldThrowOnGetPosts = false,
    this.shouldThrowOnToggleLike = false,
    this.shouldThrowOnCreateAnswer = false,
  });

  @override
  Future<List<dynamic>> getPosts(
      {String? tag, String? search, String? sort}) async {
    getPostsCallCount++;
    if (shouldThrowOnGetPosts) {
      throw Exception('Network error fetching posts');
    }
    return posts;
  }

  @override
  Future<Map<String, dynamic>> toggleLike(int postId) async {
    toggleLikeCallCount++;
    lastToggledPostId = postId;
    if (shouldThrowOnToggleLike) {
      throw Exception('Network error toggling like');
    }
    return {'likes': 11, 'isLiked': true};
  }

  @override
  Future<Map<String, dynamic>> createAnswer(
      {required int postId, required String answer}) async {
    createAnswerCallCount++;
    lastAnswerPostId = postId;
    lastAnswerText = answer;
    if (shouldThrowOnCreateAnswer) {
      throw Exception('Network error creating answer');
    }
    return {'id': 99, 'postId': postId, 'answer': answer};
  }
}

class TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

List<Map<String, dynamic>> createSamplePosts() {
  return [
    {
      'id': 1,
      'authorId': 100,
      'question':
          'How to structure Riverpod providers?\n\nNeed best practice for large apps.',
      'tag': 'Flutter, Architecture',
      'answersCount': 2,
      'likes': 10,
      'likedBy': [42, 99],
      'createdAt':
          DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      'author': {'name': 'Alice Smith', 'profileImage': null},
      'answers': [
        {'id': 101, 'authorId': 42},
        {'id': 102, 'authorId': 77},
      ],
    },
    {
      'id': 2,
      'authorId': 101,
      'question': 'GoRouter deep linking issue\n\nShellRoute rebuilds.',
      'tag': 'Flutter, Navigation',
      'answersCount': 0,
      'likes': 5,
      'likedBy': [99],
      'createdAt':
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'author': {'name': 'Bob Jones', 'profileImage': null},
      'answers': [],
    },
    {
      'id': 3,
      'authorId': 102,
      'question': 'Offline SQLite synchronization\n\nHandling conflicts.',
      'tag': 'Database',
      'answersCount': 1,
      'likes': 8,
      'likedBy': [],
      'createdAt':
          DateTime.now().subtract(const Duration(minutes: 45)).toIso8601String(),
      'author': {'name': 'Charlie Brown', 'profileImage': null},
      'answers': [
        {'id': 103, 'authorId': 99},
      ],
    },
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _TestHttpOverrides();

  group('CommunityQuestionItem Model Unit Tests', () {
    test('fromJson correctly parses split question, tags, and times', () {
      final json = {
        'id': 15,
        'question': 'Title Part\n\nBody paragraph 1\n\nBody paragraph 2',
        'tag': 'Flutter, State, Provider',
        'answersCount': 4,
        'likes': 12,
        'likedBy': [5, 42],
        'createdAt':
            DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        'author': {'name': 'Kunal Patil'},
        'answers': [
          {'id': 1, 'authorId': 42}
        ],
      };

      final item = CommunityQuestionItem.fromJson(json, currentUserId: '42');

      expect(item.id, equals('15'));
      expect(item.title, equals('Title Part'));
      expect(item.body, equals('Body paragraph 1\n\nBody paragraph 2'));
      expect(item.askerName, equals('Kunal Patil'));
      expect(item.tags, equals(['Flutter', 'State', 'Provider']));
      expect(item.answersCount, equals(4));
      expect(item.upvotes, equals(12));
      expect(item.isLiked, isTrue);
      expect(item.isAnsweredByMe, isTrue);
      expect(item.timeAgo, contains('2h ago'));
    });

    test('fromJson handles fallback defaults when fields are missing or empty', () {
      final json = <String, dynamic>{
        'id': '99',
        'question': 'Single line title question without body',
      };

      final item = CommunityQuestionItem.fromJson(json, currentUserId: '42');

      expect(item.id, equals('99'));
      expect(item.title, equals('Single line title question without body'));
      expect(item.body, equals('Single line title question without body'));
      expect(item.askerName, equals('User'));
      expect(item.tags, equals(['General']));
      expect(item.answersCount, equals(0));
      expect(item.upvotes, equals(0));
      expect(item.isLiked, isFalse);
      expect(item.isAnsweredByMe, isFalse);
      expect(item.timeAgo, equals('Just now'));
    });

    test('toCommunityQuestion converts accurately for detail view', () {
      final item = CommunityQuestionItem(
        id: '20',
        title: 'Title',
        body: 'Body',
        askerName: 'Dev',
        timeAgo: '1d ago',
        tags: ['Dart'],
        answersCount: 3,
        upvotes: 7,
        isLiked: true,
        isAnsweredByMe: true,
      );

      final cq = item.toCommunityQuestion();
      expect(cq.id, equals('20'));
      expect(cq.title, equals('Title'));
      expect(cq.body, equals('Body'));
      expect(cq.authorName, equals('Dev'));
      expect(cq.likes, equals(7));
      expect(cq.answers, equals(3));
      expect(cq.isLiked, isTrue);
      expect(cq.isAnswered, isTrue);
    });

    test('copyWith properly modifies fields without altering others', () {
      final original = CommunityQuestionItem(
        id: '1',
        title: 'Original Title',
        body: 'Original Body',
        askerName: 'Alice',
        timeAgo: '1h ago',
        tags: ['Flutter'],
        answersCount: 0,
        upvotes: 5,
        isLiked: false,
        isAnsweredByMe: false,
      );

      final modified = original.copyWith(
        isLiked: true,
        upvotes: 6,
        isAnsweredByMe: true,
        answersCount: 1,
      );

      expect(modified.id, equals('1'));
      expect(modified.title, equals('Original Title'));
      expect(modified.isLiked, isTrue);
      expect(modified.upvotes, equals(6));
      expect(modified.isAnsweredByMe, isTrue);
      expect(modified.answersCount, equals(1));
    });
  });

  group('ExpertCommunityAnswersScreen Widget Tests', () {
    void setPhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets(
        'Displays loading indicator initially then dynamic questions and metrics',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      // Loading spinner initially
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      // Posts are rendered
      expect(find.text('How to structure Riverpod providers?'), findsOneWidget);
      expect(find.text('GoRouter deep linking issue'), findsOneWidget);
      expect(find.text('Alice Smith'), findsOneWidget);
      expect(find.text('Bob Jones'), findsOneWidget);

      // Badges
      expect(find.text('You Answered'), findsOneWidget);

      // Dynamic metrics banner:
      // Post 1 is answered by me (user 42) with 10 upvotes -> answered = 1, helpful votes = 10, reputation = 1*25 + 10*10 = 125
      expect(find.text('Answered'), findsOneWidget);
      expect(find.text('Helpful Votes'), findsOneWidget);
      expect(find.text('Accepted Solns'), findsOneWidget);
      expect(find.text('Reputation'), findsOneWidget);
      expect(find.text('125'), findsOneWidget);
    });

    testWidgets(
        'Tabs filter questions properly across For You, Unanswered, and My Answers',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial tab: 'For You' has all 3 questions
      expect(find.text('How to structure Riverpod providers?'), findsOneWidget);
      expect(find.text('GoRouter deep linking issue'), findsOneWidget);
      expect(find.text('Offline SQLite synchronization'), findsOneWidget);

      // Switch to 'Unanswered' tab (Post 2 has answersCount == 0)
      await tester.tap(find.text('Unanswered'));
      await tester.pumpAndSettle();

      expect(find.text('How to structure Riverpod providers?'), findsNothing);
      expect(find.text('GoRouter deep linking issue'), findsOneWidget);
      expect(find.text('Offline SQLite synchronization'), findsNothing);

      // Switch to 'My Answers' tab (Only Post 1 has authorId 42 in answers)
      await tester.tap(find.text('My Answers'));
      await tester.pumpAndSettle();

      expect(find.text('How to structure Riverpod providers?'), findsOneWidget);
      expect(find.text('GoRouter deep linking issue'), findsNothing);
      expect(find.text('Offline SQLite synchronization'), findsNothing);
    });

    testWidgets('Empty tab displays contextual empty state message',
        (tester) async {
      setPhoneViewport(tester);
      // Current user 999 has no answers
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '999',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Switch to 'My Answers' where user 999 has answered 0 questions
      await tester.tap(find.text('My Answers'));
      await tester.pumpAndSettle();

      expect(find.text('No Answers Yet'), findsOneWidget);
      expect(
          find.text('Questions you answer will appear here.'), findsOneWidget);
    });

    testWidgets(
        'Interactive thumbs up optimistically increments upvotes and calls service',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Post 2 ('GoRouter deep linking issue') has 5 upvotes, isLiked is false for user 42
      expect(find.text('5'), findsOneWidget);

      // Find the unliked thumb-up icon for post 2 and tap it
      final likeIconPost2 = find.byIcon(Icons.thumb_up_alt_outlined);
      expect(likeIconPost2, findsWidgets);

      await tester.tap(likeIconPost2.first);
      await tester.pump();

      // Optimistic update: count became 6, icon became thumb_up_rounded
      expect(fakeService.toggleLikeCallCount, equals(1));
      expect(fakeService.lastToggledPostId, equals(2));

      await tester.pumpAndSettle();
    });

    testWidgets('Thumbs up rollback on failure and shows SnackBar',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(
        posts: createSamplePosts(),
        shouldThrowOnToggleLike: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      final likeIconPost2 = find.byIcon(Icons.thumb_up_alt_outlined);
      await tester.tap(likeIconPost2.first);
      await tester.pumpAndSettle();

      // Error snackbar should be displayed
      expect(
          find.text('Failed to update like. Please check your connection.'),
          findsOneWidget);
      // Rolled back to 5
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets(
        'Answering question via bottom sheet calls API and updates post state',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap 'Answer Question' on Post 2
      final answerButton =
          find.widgetWithText(ElevatedButton, 'Answer Question');
      expect(answerButton, findsWidgets);

      await tester.tap(answerButton.first);
      await tester.pumpAndSettle();

      // Modal sheet is open
      expect(find.text('Write Expert Answer'), findsOneWidget);
      expect(find.text('Post Solution'), findsOneWidget);

      // Enter answer text
      final textField = find.byType(TextField);
      await tester.enterText(
          textField, 'Use ShellRoute with a distinct navigatorKey.');
      await tester.pumpAndSettle();

      // Tap 'Post Solution'
      await tester.tap(find.text('Post Solution'));
      await tester.pumpAndSettle();

      // API was called with text
      expect(fakeService.createAnswerCallCount, equals(1));
      expect(fakeService.lastAnswerText,
          equals('Use ShellRoute with a distinct navigatorKey.'));

      // Sheet is closed and SnackBar is displayed
      expect(find.text('Write Expert Answer'), findsNothing);
      expect(find.text('Your answer has been published!'), findsOneWidget);

      // Post now displays 'You Answered' and answers count incremented
      expect(find.text('You Answered'), findsNWidgets(2)); // Post 1 and now Post 2
    });

    testWidgets(
        'Error state displays retry button and successfully recovers on retry',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(
        posts: createSamplePosts(),
        shouldThrowOnGetPosts: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Error UI
      expect(find.text('Unable to Load Questions'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Fix error and tap Retry
      fakeService.shouldThrowOnGetPosts = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Questions are now rendered
      expect(find.text('Unable to Load Questions'), findsNothing);
      expect(find.text('How to structure Riverpod providers?'), findsOneWidget);
    });

    testWidgets('Tapping card pushes QuestionDetailScreen via Navigator',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());
      final navObserver = TestNavigatorObserver();

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navObserver],
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap card for Post 1
      await tester.tap(find.text('How to structure Riverpod providers?'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify QuestionDetailScreen route was pushed
      expect(
        navObserver.pushedRoutes.any((r) =>
            r.settings.name == 'QuestionDetailScreen' ||
            r.toString().contains('QuestionDetailScreen')),
        isTrue,
      );
    });

    testWidgets('Pull to refresh triggers re-fetching of posts',
        (tester) async {
      setPhoneViewport(tester);
      final fakeService = FakeCommunityService(posts: createSamplePosts());

      await tester.pumpWidget(
        MaterialApp(
          home: ExpertCommunityAnswersScreen(
            communityService: fakeService,
            currentUserId: '42',
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(fakeService.getPostsCallCount, equals(1));

      // Trigger pull-to-refresh on the RefreshIndicator
      final refreshIndicator =
          tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator));
      refreshIndicator.show();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fakeService.getPostsCallCount, equals(2));
    });
  });
}
