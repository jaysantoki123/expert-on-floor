import 'package:flutter/material.dart';

import '../models/expert_analytics_model.dart';
import '../repositories/expert_repository.dart';

class ExpertAnalyticsProvider extends ChangeNotifier {
  final ExpertRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  String _selectedRange = '30d'; // '30d', '90d', 'custom'
  DateTimeRange? _customDateRange;
  ExpertBookingAnalyticsData? _analyticsData;

  ExpertAnalyticsProvider({ExpertRepository? repository})
      : _repository = repository ?? ExpertRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedRange => _selectedRange;
  DateTimeRange? get customDateRange => _customDateRange;
  ExpertBookingAnalyticsData? get analyticsData => _analyticsData;

  static String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> fetchAnalytics({
    String? range,
    DateTimeRange? customRange,
  }) async {
    if (range != null) {
      _selectedRange = range;
    }
    if (customRange != null) {
      _customDateRange = customRange;
      _selectedRange = 'custom';
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? startDate;
      String? endDate;
      if (_selectedRange == 'custom' && _customDateRange != null) {
        startDate = _formatDate(_customDateRange!.start);
        endDate = _formatDate(_customDateRange!.end);
      }

      _analyticsData = await _repository.getBookingAnalytics(
        range: _selectedRange,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setRange(String range) async {
    if (_selectedRange == range && _analyticsData != null) return;
    _selectedRange = range;
    if (range != 'custom') {
      _customDateRange = null;
    }
    await fetchAnalytics(range: range);
  }

  Future<void> setCustomDateRange(DateTimeRange range) async {
    await fetchAnalytics(range: 'custom', customRange: range);
  }
}
