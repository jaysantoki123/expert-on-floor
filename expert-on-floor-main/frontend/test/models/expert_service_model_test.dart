import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_service_model.dart';

void main() {
  group('ExpertServicePackage Model Tests', () {
    test('fromJson and toJson round-trip preserves all fields', () {
      final json = {
        'id': 'srv_123',
        'title': 'Architecture Review',
        'description': 'Clean architecture inspection',
        'durationMinutes': 60,
        'price': 1499.0,
        'category': 'Technical',
        'isActive': true,
        'deliverables': ['Audit report', 'Refactoring guide'],
      };

      final package = ExpertServicePackage.fromJson(json);

      expect(package.id, 'srv_123');
      expect(package.title, 'Architecture Review');
      expect(package.description, 'Clean architecture inspection');
      expect(package.durationMinutes, 60);
      expect(package.price, 1499.0);
      expect(package.category, 'Technical');
      expect(package.isActive, isTrue);
      expect(package.deliverables, ['Audit report', 'Refactoring guide']);

      final serialized = package.toJson();
      expect(serialized['id'], 'srv_123');
      expect(serialized['price'], 1499.0);
      expect(serialized['deliverables'], hasLength(2));
    });

    test('copyWith updates specified fields correctly', () {
      final original = ExpertServicePackage(
        id: 'srv_1',
        title: 'Original Title',
        description: 'Original Desc',
        durationMinutes: 30,
        price: 500.0,
        category: 'Mentorship',
        isActive: true,
        deliverables: ['Point 1'],
      );

      final updated = original.copyWith(
        title: 'Updated Title',
        isActive: false,
        price: 750.0,
      );

      expect(updated.id, 'srv_1');
      expect(updated.title, 'Updated Title');
      expect(updated.isActive, isFalse);
      expect(updated.price, 750.0);
      expect(updated.description, 'Original Desc');
      expect(updated.durationMinutes, 30);
    });
  });
}
