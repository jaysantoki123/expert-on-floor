import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_model.dart';
import 'package:flutter_application_1/providers/expert_availability_provider.dart';
import 'package:flutter_application_1/repositories/expert_repository.dart';

class _FakeExpertRepository extends ExpertRepository {
  Map<String, dynamic> serverData;
  bool shouldFailToggle = false;
  Map<String, dynamic>? lastSavedPayload;

  _FakeExpertRepository(this.serverData);

  @override
  Future<Map<String, dynamic>> getMyAvailability() async {
    return Map<String, dynamic>.from(serverData);
  }

  @override
  Future<Map<String, dynamic>> saveAvailability(
    Map<String, dynamic> availability, {
    String? expertId,
  }) async {
    lastSavedPayload = Map<String, dynamic>.from(availability);
    serverData = Map<String, dynamic>.from(availability);
    return serverData;
  }

  @override
  Future<void> toggleVacationMode(bool vacationMode) async {
    if (shouldFailToggle) {
      throw Exception('Network error');
    }
    serverData['vacationMode'] = vacationMode;
  }

  @override
  Future<Map<String, dynamic>> blockDate(String date) async {
    final blocked = List<String>.from(serverData['blockedDates'] ?? []);
    if (!blocked.contains(date)) blocked.add(date);
    serverData['blockedDates'] = blocked;
    final overrides = Map<String, dynamic>.from(serverData['dateOverrides'] ?? {});
    overrides.remove(date);
    serverData['dateOverrides'] = overrides;
    return Map<String, dynamic>.from(serverData);
  }

  @override
  Future<Map<String, dynamic>> unblockDate(String date) async {
    final blocked = List<String>.from(serverData['blockedDates'] ?? []);
    blocked.remove(date);
    serverData['blockedDates'] = blocked;
    return Map<String, dynamic>.from(serverData);
  }
}

void main() {
  group('ExpertAvailabilityProvider', () {
    test('loads structured availability and formats schedules properly', () async {
      final repo = _FakeExpertRepository({
        'vacationMode': false,
        'weeklySchedule': {
          'monday': ['09:00-17:00'],
          'tuesday': ['10:00-12:00', '14:00-16:00'],
          'wednesday': [],
          'thursday': [],
          'friday': ['11:00-15:00'],
          'saturday': [],
          'sunday': [],
        },
        'blockedDates': ['2026-12-25'],
        'dateOverrides': {
          '2026-12-20': ['10:00-13:00'],
        },
      });

      final provider = ExpertAvailabilityProvider(repository: repo);
      await provider.loadAvailability();

      expect(provider.vacationMode, isFalse);
      expect(provider.formatDayDisplay('monday'), '09:00 AM - 05:00 PM');
      expect(
        provider.formatDayDisplay('tuesday'),
        '10:00 AM - 12:00 PM, 02:00 PM - 04:00 PM',
      );
      expect(provider.formatDayDisplay('wednesday'), 'Off');
      expect(provider.blockedDateKeys, ['2026-12-25']);
      expect(provider.dateOverrides['2026-12-20'], ['10:00-13:00']);
      expect(provider.hasUnsavedChanges, isFalse);
    });

    test('supports legacy flat weekday map normalization', () async {
      final repo = _FakeExpertRepository({
        'monday': ['10:00-12:00'],
        'friday': ['14:00-18:00'],
      });

      final provider = ExpertAvailabilityProvider(repository: repo);
      await provider.loadAvailability();

      expect(provider.weeklySchedule['monday'], ['10:00-12:00']);
      expect(provider.weeklySchedule['friday'], ['14:00-18:00']);
      expect(provider.weeklySchedule['sunday'], isEmpty);
    });

    test('updates single day, bulk edit, date override, and saves', () async {
      final repo = _FakeExpertRepository({});
      final provider = ExpertAvailabilityProvider(repository: repo);
      await provider.loadAvailability();

      provider.updateDaySchedule('monday', ['09:00-12:00']);
      expect(provider.hasUnsavedChanges, isTrue);

      provider.bulkUpdateSchedule(['saturday', 'sunday'], ['10:00-14:00']);
      expect(provider.weeklySchedule['saturday'], ['10:00-14:00']);
      expect(provider.weeklySchedule['sunday'], ['10:00-14:00']);

      final overrideDate = DateTime(2026, 12, 31);
      provider.setDateOverride(overrideDate, ['15:00-18:00']);
      expect(provider.hasDateOverride(overrideDate), isTrue);

      final saved = await provider.saveAvailability();
      expect(saved, isTrue);
      expect(provider.hasUnsavedChanges, isFalse);
      expect(repo.lastSavedPayload?['weeklySchedule']['monday'], ['09:00-12:00']);
      expect(
        repo.lastSavedPayload?['dateOverrides']['2026-12-31'],
        ['15:00-18:00'],
      );
    });

    test('reverts vacation mode if API call fails', () async {
      final repo = _FakeExpertRepository({'vacationMode': false})
        ..shouldFailToggle = true;
      final provider = ExpertAvailabilityProvider(repository: repo);
      await provider.loadAvailability();

      final ok = await provider.setVacationMode(true);
      expect(ok, isFalse);
      expect(provider.vacationMode, isFalse);
      expect(provider.errorMessage, isNotNull);
    });

    test('blockDate & unblockDate clear overrides and sync with repository', () async {
      final repo = _FakeExpertRepository({
        'dateOverrides': {
          '2026-12-25': ['10:00-12:00'],
        },
      });
      final provider = ExpertAvailabilityProvider(repository: repo);
      await provider.loadAvailability();

      final target = DateTime(2026, 12, 25);
      final blocked = await provider.blockDate(target);
      expect(blocked, isTrue);
      expect(provider.isDateBlocked(target), isTrue);
      expect(provider.hasDateOverride(target), isFalse);

      final unblocked = await provider.unblockDate(target);
      expect(unblocked, isTrue);
      expect(provider.isDateBlocked(target), isFalse);
    });
  });

  group('ExpertModel availability parsing', () {
    test('parses structured and legacy availability formats', () {
      final structured = ExpertModel.fromJson({
        'id': 1,
        'title': 'Architect',
        'experienceYears': 5,
        'pricePerHour': 1000,
        'isAvailable': false,
        'availability': {
          'vacationMode': true,
          'weeklySchedule': {
            'monday': ['09:00-12:00'],
          },
          'blockedDates': ['2026-12-25'],
          'dateOverrides': {
            '2026-12-26': ['14:00-16:00'],
          },
        },
      });

      expect(structured.vacationMode, isTrue);
      expect(structured.availability['monday'], ['09:00-12:00']);
      expect(structured.blockedDates, ['2026-12-25']);
      expect(structured.dateOverrides['2026-12-26'], ['14:00-16:00']);

      final legacy = ExpertModel.fromJson({
        'id': 2,
        'title': 'Mobile Lead',
        'experienceYears': 8,
        'pricePerHour': 1200,
        'availability': {
          'tuesday': ['11:00-14:00'],
        },
      });

      expect(legacy.vacationMode, isFalse);
      expect(legacy.availability['tuesday'], ['11:00-14:00']);
      expect(legacy.blockedDates, isEmpty);
    });
  });
}
