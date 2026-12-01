import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/models/expert_service_model.dart';
import 'package:flutter_application_1/repositories/expert_services_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ExpertServicesRepository Tests', () {
    test('getServices returns list of ExpertServicePackage', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/experts/services'));
        final responseBody = {
          'success': true,
          'data': [
            {
              'id': 'srv_1',
              'title': '1-on-1 Mentorship',
              'description': 'Career roadmap review',
              'durationMinutes': 45,
              'price': 999.0,
              'category': 'Mentorship',
              'isActive': true,
              'deliverables': ['Roadmap review'],
            }
          ]
        };
        return http.Response(jsonEncode(responseBody), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final list = await repo.getServices();

      expect(list, hasLength(1));
      expect(list.first.title, '1-on-1 Mentorship');
      expect(list.first.price, 999.0);
    });

    test('getServices returns empty list when backend returns empty data', () async {
      final mockClient = MockClient((request) async {
        final responseBody = {
          'success': true,
          'data': [],
        };
        return http.Response(jsonEncode(responseBody), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final list = await repo.getServices();

      expect(list, isEmpty);
    });

    test('getServices throws exception on failure without fallback to mock data', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Internal Server Error'}),
            500,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getServices(), throwsA(isA<Exception>()));
    });

    test('createService posts new offering and returns created package', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, contains('/experts/services'));
        final responseBody = {
          'success': true,
          'data': {
            'id': 'srv_new_99',
            'title': 'Code Review',
            'description': 'Deep audit',
            'durationMinutes': 60,
            'price': 1499.0,
            'category': 'Technical',
            'isActive': true,
            'deliverables': ['Report'],
          }
        };
        return http.Response(jsonEncode(responseBody), 201,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final newPkg = ExpertServicePackage(
        id: '',
        title: 'Code Review',
        description: 'Deep audit',
        durationMinutes: 60,
        price: 1499.0,
        category: 'Technical',
        isActive: true,
        deliverables: ['Report'],
      );

      final created = await repo.createService(newPkg);

      expect(created.id, 'srv_new_99');
      expect(created.title, 'Code Review');
    });

    test('createService throws exception when backend returns error', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Title is required'}),
            400,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final pkg = ExpertServicePackage(
        id: '',
        title: '',
        description: 'Audit',
        durationMinutes: 45,
        price: 500.0,
        category: 'Technical',
        isActive: true,
        deliverables: [],
      );

      expect(() => repo.createService(pkg), throwsA(isA<Exception>()));
    });

    test('updateService sends PUT request and returns updated package', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, contains('/experts/services/srv_1'));
        final responseBody = {
          'success': true,
          'data': {
            'id': 'srv_1',
            'title': 'Updated 1-on-1 Mentorship',
            'description': 'Updated description',
            'durationMinutes': 60,
            'price': 1299.0,
            'category': 'Mentorship',
            'isActive': true,
            'deliverables': ['Updated roadmap'],
          }
        };
        return http.Response(jsonEncode(responseBody), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final pkg = ExpertServicePackage(
        id: 'srv_1',
        title: 'Updated 1-on-1 Mentorship',
        description: 'Updated description',
        durationMinutes: 60,
        price: 1299.0,
        category: 'Mentorship',
        isActive: true,
        deliverables: ['Updated roadmap'],
      );

      final updated = await repo.updateService(pkg);

      expect(updated.id, 'srv_1');
      expect(updated.title, 'Updated 1-on-1 Mentorship');
      expect(updated.price, 1299.0);
    });

    test('updateService throws exception when backend returns error', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Forbidden'}),
            403,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final pkg = ExpertServicePackage(
        id: 'srv_1',
        title: 'Forbidden update',
        description: '',
        durationMinutes: 45,
        price: 999.0,
        category: 'Mentorship',
        isActive: true,
        deliverables: [],
      );

      expect(() => repo.updateService(pkg), throwsA(isA<Exception>()));
    });

    test('toggleService calls toggle endpoint successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, contains('/experts/services/srv_1/toggle'));
        return http.Response(
            jsonEncode({'success': true, 'message': 'Status toggled'}), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      await expectLater(repo.toggleService('srv_1'), completes);
    });

    test('toggleService throws exception on failure', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Service not found'}),
            404,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.toggleService('srv_999'), throwsA(isA<Exception>()));
    });

    test('deleteService deletes package on 200 OK', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, contains('/experts/services/srv_1'));
        return http.Response(jsonEncode({'success': true}), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      await expectLater(repo.deleteService('srv_1'), completes);
    });

    test('deleteService throws exception on failure', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Failed to delete'}),
            500,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.deleteService('srv_1'), throwsA(isA<Exception>()));
    });

    test('getExpertServices publicly fetches active services for an expert', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, contains('/experts/42/services'));
        final responseBody = {
          'success': true,
          'data': [
            {
              'id': '10',
              'title': 'Public Mentorship Session',
              'description': 'Public session description',
              'durationMinutes': 30,
              'price': 499.0,
              'category': 'Mentorship',
              'isActive': true,
              'deliverables': ['1:1 Q&A'],
            }
          ]
        };
        return http.Response(jsonEncode(responseBody), 200,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));
      final services = await repo.getExpertServices(42);

      expect(services, hasLength(1));
      expect(services.first.id, '10');
      expect(services.first.title, 'Public Mentorship Session');
      expect(services.first.price, 499.0);
    });

    test('getExpertServices throws exception on failure', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
            jsonEncode({'success': false, 'message': 'Expert not found'}),
            404,
            headers: {'content-type': 'application/json'});
      });

      final repo =
          ExpertServicesRepository(apiClient: ApiClient.withClient(mockClient));

      expect(() => repo.getExpertServices(999), throwsA(isA<Exception>()));
    });
  });
}
