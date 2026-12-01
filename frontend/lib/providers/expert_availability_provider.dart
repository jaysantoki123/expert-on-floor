import 'package:flutter/foundation.dart';

import '../repositories/expert_repository.dart';

class ExpertAvailabilityProvider extends ChangeNotifier {
  static const List<String> weekdayKeys = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  static const Map<String, String> weekdayShortLabels = {
    'monday': 'Mon',
    'tuesday': 'Tue',
    'wednesday': 'Wed',
    'thursday': 'Thu',
    'friday': 'Fri',
    'saturday': 'Sat',
    'sunday': 'Sun',
  };

  static const Map<String, String> weekdayFullLabels = {
    'monday': 'Monday',
    'tuesday': 'Tuesday',
    'wednesday': 'Wednesday',
    'thursday': 'Thursday',
    'friday': 'Friday',
    'saturday': 'Saturday',
    'sunday': 'Sunday',
  };

  final ExpertRepository _repository;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  String? _errorMessage;
  bool _vacationMode = false;
  List<String> _blockedDates = [];
  Map<String, List<String>> _dateOverrides = {};
  Map<String, List<String>> _bookedSlots = {};
  Map<String, List<String>> _weeklySchedule = _emptyWeeklySchedule();

  ExpertAvailabilityProvider({ExpertRepository? repository})
      : _repository = repository ?? ExpertRepository();

  static Map<String, List<String>> _emptyWeeklySchedule() {
    return {for (final day in weekdayKeys) day: <String>[]};
  }

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  String? get errorMessage => _errorMessage;
  bool get vacationMode => _vacationMode;

  List<String> get blockedDateKeys => List.unmodifiable(_blockedDates);
  List<DateTime> get blockedDates => _blockedDates
      .map((s) => DateTime.tryParse(s))
      .whereType<DateTime>()
      .toList();

  Map<String, List<String>> get dateOverrides => Map.unmodifiable(_dateOverrides);
  List<DateTime> get extraAvailableDates => _dateOverrides.keys
      .map((s) => DateTime.tryParse(s))
      .whereType<DateTime>()
      .toList();

  Map<String, List<String>> get bookedSlots => Map.unmodifiable(_bookedSlots);
  Map<String, List<String>> get weeklySchedule =>
      Map.unmodifiable(_weeklySchedule);

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatTimeOfDay24(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static String formatTime24To12(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return hhmm;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${displayH.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  static String formatRangeForDisplay(String range) {
    final parts = range.split('-');
    if (parts.length == 2) {
      return '${formatTime24To12(parts[0])} - ${formatTime24To12(parts[1])}';
    }
    return formatTime24To12(range);
  }

  String formatDayDisplay(String dayKey) {
    final ranges = _weeklySchedule[dayKey] ?? const [];
    if (ranges.isEmpty) return 'Off';
    return ranges.map(formatRangeForDisplay).join(', ');
  }

  bool isDateBlocked(DateTime date) {
    return _blockedDates.contains(formatDateKey(date));
  }

  bool hasDateOverride(DateTime date) {
    return _dateOverrides.containsKey(formatDateKey(date));
  }

  bool hasBookedSlots(DateTime date) {
    final slots = _bookedSlots[formatDateKey(date)];
    return slots != null && slots.isNotEmpty;
  }

  List<String> getBookedSlotsForDate(DateTime date) {
    return _bookedSlots[formatDateKey(date)] ?? const [];
  }

  List<String> getEffectiveRangesForDate(DateTime date) {
    final key = formatDateKey(date);
    if (_blockedDates.contains(key)) return const [];
    if (_dateOverrides.containsKey(key)) return _dateOverrides[key] ?? const [];
    final weekdayKey = weekdayKeys[date.weekday - 1];
    return _weeklySchedule[weekdayKey] ?? const [];
  }

  bool isRecurringAvailableDate(DateTime date) {
    final key = formatDateKey(date);
    if (_blockedDates.contains(key) || _dateOverrides.containsKey(key)) {
      return false;
    }
    final weekdayKey = weekdayKeys[date.weekday - 1];
    return (_weeklySchedule[weekdayKey]?.isNotEmpty ?? false);
  }

  void _applyServerData(Map<String, dynamic> data) {
    if (data.containsKey('vacationMode')) {
      _vacationMode = data['vacationMode'] == true;
    } else if (data.containsKey('isAvailable')) {
      _vacationMode = data['isAvailable'] == false;
    }

    final parsedWeekly = _emptyWeeklySchedule();
    final rawWeekly = data['weeklySchedule'];
    if (rawWeekly is Map) {
      rawWeekly.forEach((k, v) {
        final lower = k.toString().toLowerCase();
        if (parsedWeekly.containsKey(lower) && v is List) {
          parsedWeekly[lower] = v.map((e) => e.toString()).toList();
        }
      });
    } else {
      // Support flat weekday keys if returned directly
      for (final day in weekdayKeys) {
        if (data[day] is List) {
          parsedWeekly[day] =
              (data[day] as List).map((e) => e.toString()).toList();
        }
      }
    }
    _weeklySchedule = parsedWeekly;

    if (data['blockedDates'] is List) {
      _blockedDates = (data['blockedDates'] as List)
          .map((e) => e.toString().split('T').first)
          .where((s) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s))
          .toSet()
          .toList()
        ..sort();
    } else {
      _blockedDates = [];
    }

    final Map<String, List<String>> parsedOverrides = {};
    if (data['dateOverrides'] is Map) {
      (data['dateOverrides'] as Map).forEach((k, v) {
        final dateKey = k.toString().split('T').first;
        if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateKey) && v is List) {
          parsedOverrides[dateKey] = v.map((e) => e.toString()).toList();
        }
      });
    } else {
      // Support top-level YYYY-MM-DD keys from legacy format
      data.forEach((k, v) {
        final dateKey = k.toString().split('T').first;
        if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateKey) && v is List) {
          parsedOverrides[dateKey] = v.map((e) => e.toString()).toList();
        }
      });
    }
    _dateOverrides = parsedOverrides;

    final Map<String, List<String>> parsedBooked = {};
    if (data['bookedSlots'] is Map) {
      (data['bookedSlots'] as Map).forEach((k, v) {
        if (v is List) {
          parsedBooked[k.toString()] = v.map((e) => e.toString()).toList();
        }
      });
    }
    _bookedSlots = parsedBooked;
    _hasUnsavedChanges = false;
  }

  Future<void> loadAvailability([String? expertId]) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = (expertId != null && expertId.isNotEmpty)
          ? await _repository.getAvailability(expertId)
          : await _repository.getMyAvailability();
      _applyServerData(data);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateDaySchedule(String dayKey, List<String> ranges) {
    final lower = dayKey.toLowerCase();
    if (!weekdayKeys.contains(lower)) return;
    _weeklySchedule[lower] = List<String>.from(ranges);
    _hasUnsavedChanges = true;
    notifyListeners();
  }

  void bulkUpdateSchedule(List<String> dayKeys, List<String> ranges) {
    for (final day in dayKeys) {
      final lower = day.toLowerCase();
      if (weekdayKeys.contains(lower)) {
        _weeklySchedule[lower] = List<String>.from(ranges);
      }
    }
    _hasUnsavedChanges = true;
    notifyListeners();
  }

  void setDateOverride(DateTime date, List<String> ranges) {
    final key = formatDateKey(date);
    _blockedDates.remove(key);
    if (ranges.isEmpty) {
      _dateOverrides.remove(key);
    } else {
      _dateOverrides[key] = List<String>.from(ranges);
    }
    _hasUnsavedChanges = true;
    notifyListeners();
  }

  void clearDateOverride(DateTime date) {
    final key = formatDateKey(date);
    _dateOverrides.remove(key);
    _hasUnsavedChanges = true;
    notifyListeners();
  }

  Future<bool> blockDate(DateTime date) async {
    final key = formatDateKey(date);
    final prevBlocked = List<String>.from(_blockedDates);
    final prevOverrides = Map<String, List<String>>.from(_dateOverrides);

    if (!_blockedDates.contains(key)) {
      _blockedDates.add(key);
      _blockedDates.sort();
    }
    _dateOverrides.remove(key);
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.blockDate(key);
      if (updated.isNotEmpty) {
        final existingBooked = Map<String, List<String>>.from(_bookedSlots);
        _applyServerData(updated);
        _bookedSlots = existingBooked;
        _dateOverrides.remove(key);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _blockedDates = prevBlocked;
      _dateOverrides = prevOverrides;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> unblockDate(DateTime date) async {
    final key = formatDateKey(date);
    final prevBlocked = List<String>.from(_blockedDates);

    _blockedDates.remove(key);
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.unblockDate(key);
      if (updated.isNotEmpty) {
        final existingBooked = Map<String, List<String>>.from(_bookedSlots);
        _applyServerData(updated);
        _bookedSlots = existingBooked;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _blockedDates = prevBlocked;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> setVacationMode(bool mode) async {
    final previous = _vacationMode;
    _vacationMode = mode;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.toggleVacationMode(mode);
      return true;
    } catch (e) {
      _vacationMode = previous;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveAvailability([String? expertId]) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final payload = {
        'vacationMode': _vacationMode,
        'blockedDates': _blockedDates,
        'dateOverrides': _dateOverrides,
        'weeklySchedule': _weeklySchedule,
      };
      final saved = await _repository.saveAvailability(
        payload,
        expertId: expertId,
      );
      final existingBooked = Map<String, List<String>>.from(_bookedSlots);
      _applyServerData(saved);
      _bookedSlots = existingBooked;
      _hasUnsavedChanges = false;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
