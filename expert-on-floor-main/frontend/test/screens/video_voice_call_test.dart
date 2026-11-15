import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/providers/chat_provider.dart';
import 'package:flutter_application_1/screens/learner/video_call_screen.dart';
import 'package:flutter_application_1/screens/expert/expert_video_session_screen.dart';

void main() {
  group('Real Video & Voice Call Tests', () {
    testWidgets('IncomingCallDialog displays Incoming Voice Call for audio callType',
        (WidgetTester tester) async {
      final chatProvider = ChatProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: chatProvider,
          child: const MaterialApp(
            home: Scaffold(
              body: IncomingCallDialog(
                callData: {
                  'callId': 'call_123',
                  'callerId': '42',
                  'callerName': 'Aarav Patel',
                  'conversationId': '9',
                  'callType': 'audio',
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Incoming Voice Call'), findsOneWidget);
      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.byIcon(Icons.call_rounded), findsOneWidget);
    });

    testWidgets('IncomingCallDialog displays Incoming Video Call for video callType',
        (WidgetTester tester) async {
      final chatProvider = ChatProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: chatProvider,
          child: const MaterialApp(
            home: Scaffold(
              body: IncomingCallDialog(
                callData: {
                  'callId': 'call_456',
                  'callerId': '42',
                  'callerName': 'Priya Mehta',
                  'conversationId': '9',
                  'callType': 'video',
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Incoming Video Call'), findsOneWidget);
      expect(find.text('Priya Mehta'), findsOneWidget);
      expect(find.byIcon(Icons.videocam_rounded), findsNWidgets(2));
    });

    testWidgets('ExpertVideoSessionScreen renders voice call mode without video controls',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ExpertVideoSessionScreen(
            menteeName: 'Rohan Verma',
            sessionTitle: 'System Design Voice Session',
            isVideoCall: false,
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Rohan Verma'), findsAtLeastNWidgets(1));
      expect(find.text('System Design Voice Session'), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      expect(find.byIcon(Icons.cameraswitch_rounded), findsNothing);
    });

    test('ChatProvider clearIncomingCall resets incomingCallData', () {
      final chatProvider = ChatProvider();
      expect(chatProvider.incomingCallData, isNull);
      chatProvider.clearIncomingCall();
      expect(chatProvider.incomingCallData, isNull);
    });
  });
}
