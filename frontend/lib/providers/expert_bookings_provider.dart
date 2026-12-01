import 'package:flutter/foundation.dart';

import '../models/expert_booking_model.dart';
import '../repositories/expert_booking_repository.dart';

class ExpertBookingsProvider extends ChangeNotifier {
  final ExpertBookingRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  List<ExpertBookingItem> _allBookings = [];
  String _selectedTab = 'ALL'; // ALL, PENDING, CONFIRMED, COMPLETED, CANCELLED

  ExpertBookingsProvider({ExpertBookingRepository? repository})
    : _repository = repository ?? ExpertBookingRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedTab => _selectedTab;

  List<ExpertBookingItem> get filteredBookings {
    if (_selectedTab == 'ALL') return _allBookings;
    return _allBookings
        .where((b) => b.bookingStatus.toUpperCase() == _selectedTab)
        .toList();
  }

  List<ExpertBookingItem> get pendingBookings =>
      _allBookings.where((b) => b.isPending || b.isPaymentPending).toList();

  List<ExpertBookingItem> get confirmedBookings =>
      _allBookings.where((b) => b.isConfirmed).toList();

  List<ExpertBookingItem> get completedBookings =>
      _allBookings.where((b) => b.isCompleted).toList();

  List<ExpertBookingItem> get cancelledBookings =>
      _allBookings.where((b) => b.isCancelled).toList();

  void selectTab(String tab) {
    _selectedTab = tab.toUpperCase();
    notifyListeners();
  }

  Future<void> fetchBookings() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allBookings = await _repository.getBookings();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> acceptBooking(int id) async {
    try {
      final updated = await _repository.acceptBooking(id);
      final index = _allBookings.indexWhere((b) => b.id == id);
      if (index != -1) {
        _allBookings[index] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectBooking(int id) async {
    try {
      final updated = await _repository.rejectBooking(id);
      final index = _allBookings.indexWhere((b) => b.id == id);
      if (index != -1) {
        _allBookings[index] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelBooking(int id, {String? reason}) async {
    try {
      await _repository.cancelBooking(id, reason: reason);
      final index = _allBookings.indexWhere((b) => b.id == id);
      if (index != -1) {
        final current = _allBookings[index];
        _allBookings[index] = ExpertBookingItem(
          id: current.id,
          learnerId: current.learnerId,
          expertId: current.expertId,
          sessionType: current.sessionType,
          date: current.date,
          timeSlot: current.timeSlot,
          durationMinutes: current.durationMinutes,
          topic: current.topic,
          bookingStatus: 'CANCELLED',
          paymentStatus: current.paymentStatus,
          amount: current.amount,
          meetingLink: current.meetingLink,
          createdAt: current.createdAt,
          learner: current.learner,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeBooking(int id) async {
    try {
      await _repository.completeBooking(id);
      final index = _allBookings.indexWhere((b) => b.id == id);
      if (index != -1) {
        final current = _allBookings[index];
        _allBookings[index] = ExpertBookingItem(
          id: current.id,
          learnerId: current.learnerId,
          expertId: current.expertId,
          sessionType: current.sessionType,
          date: current.date,
          timeSlot: current.timeSlot,
          durationMinutes: current.durationMinutes,
          topic: current.topic,
          bookingStatus: 'COMPLETED',
          paymentStatus: current.paymentStatus,
          amount: current.amount,
          meetingLink: current.meetingLink,
          createdAt: current.createdAt,
          learner: current.learner,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
