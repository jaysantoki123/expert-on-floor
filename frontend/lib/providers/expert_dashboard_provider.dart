import 'package:flutter/foundation.dart';

import '../models/expert_dashboard_model.dart';
import '../models/expert_booking_model.dart';
import '../repositories/expert_repository.dart';

class ExpertDashboardProvider extends ChangeNotifier {
  final ExpertRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  ExpertDashboardData? _dashboardData;
  List<ExpertBookingItem> _todaySessions = [];

  ExpertDashboardProvider({ExpertRepository? repository})
    : _repository = repository ?? ExpertRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ExpertDashboardData? get dashboardData => _dashboardData;
  List<ExpertBookingItem> get todaySessions => _todaySessions;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getDashboard(),
        _repository.getTodaySessions().catchError((_) => <ExpertBookingItem>[]),
      ]);

      _dashboardData = results[0] as ExpertDashboardData;
      final sessions = results[1] as List<ExpertBookingItem>;
      if (sessions.isEmpty && _dashboardData?.nextSession != null) {
        _todaySessions = [_dashboardData!.nextSession!];
      } else {
        _todaySessions = sessions;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await loadDashboard();
  }
}
