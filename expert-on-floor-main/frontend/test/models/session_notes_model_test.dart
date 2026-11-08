import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/session_notes_model.dart';

void main() {
  group('SessionNotesModel Tests', () {
    test(
      'fromJson and toJson handle action items and feedback tags correctly',
      () {
        final json = {
          'summary': 'Reviewed Riverpod state management and caching.',
          'privateNote': 'Needs more practice with error handling.',
          'actionItems': ['Build demo app', 'Implement Hive'],
          'resources': ['https://docs.flutter.dev'],
          'menteeRating': 5,
          'feedbackTags': ['Quick Learner', 'Well Prepared'],
        };

        final model = SessionNotesModel.fromJson(json);

        expect(
          model.summary,
          'Reviewed Riverpod state management and caching.',
        );
        expect(model.privateNote, 'Needs more practice with error handling.');
        expect(model.actionItems, hasLength(2));
        expect(model.resources, hasLength(1));
        expect(model.menteeRating, 5);
        expect(model.feedbackTags, ['Quick Learner', 'Well Prepared']);

        final serialized = model.toJson();
        expect(serialized['summary'], model.summary);
        expect(serialized['menteeRating'], 5);
        expect(serialized['feedbackTags'], hasLength(2));
      },
    );

    test('fromJson handles null lists gracefully', () {
      final json = <String, dynamic>{};
      final model = SessionNotesModel.fromJson(json);

      expect(model.summary, isEmpty);
      expect(model.privateNote, isEmpty);
      expect(model.actionItems, isEmpty);
      expect(model.resources, isEmpty);
      expect(model.menteeRating, 5);
      expect(model.feedbackTags, isEmpty);
    });
  });
}
