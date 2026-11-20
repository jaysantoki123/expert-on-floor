import 'package:flutter/foundation.dart';

import '../models/expert_earnings_model.dart';
import '../repositories/expert_earnings_repository.dart';

class ExpertEarningsProvider extends ChangeNotifier {
  final ExpertEarningsRepository _repository;

  bool _isLoading = false;
  bool _isSubmittingWithdrawal = false;
  String? _errorMessage;
  ExpertEarningsData? _earningsData;
  List<PayoutMethodItem> _payoutMethods = [];
  List<WithdrawalResult> _withdrawalsHistory = [];

  ExpertEarningsProvider({ExpertEarningsRepository? repository})
      : _repository = repository ?? ExpertEarningsRepository();

  bool get isLoading => _isLoading;
  bool get isSubmittingWithdrawal => _isSubmittingWithdrawal;
  String? get errorMessage => _errorMessage;
  ExpertEarningsData? get earningsData => _earningsData;
  List<PayoutMethodItem> get payoutMethods => _payoutMethods;
  List<WithdrawalResult> get withdrawalsHistory => _withdrawalsHistory;

  Future<void> fetchEarnings() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getEarnings(),
        _repository.getPayoutMethods(),
        _repository.getWithdrawalsHistory().catchError((_) => <WithdrawalResult>[]),
      ]);
      _earningsData = results[0] as ExpertEarningsData;
      _payoutMethods = results[1] as List<PayoutMethodItem>;
      _withdrawalsHistory = results[2] as List<WithdrawalResult>;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addPayoutMethod(Map<String, dynamic> methodData) async {
    _errorMessage = null;
    try {
      final created = await _repository.addPayoutMethod(methodData);
      _payoutMethods.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePayoutMethod(String id) async {
    final prev = List<PayoutMethodItem>.from(_payoutMethods);
    _payoutMethods.removeWhere((p) => p.id == id);
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.deletePayoutMethod(id);
      final refreshed = await _repository.getPayoutMethods();
      _payoutMethods = refreshed;
      notifyListeners();
      return true;
    } catch (e) {
      _payoutMethods = prev;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> setDefaultPayoutMethod(String id) async {
    final prev = List<PayoutMethodItem>.from(_payoutMethods);
    _payoutMethods = _payoutMethods.map((p) {
      return PayoutMethodItem(
        id: p.id,
        type: p.type,
        accountHolder: p.accountHolder,
        bankName: p.bankName,
        accountNumberMasked: p.accountNumberMasked,
        ifscCode: p.ifscCode,
        upiId: p.upiId,
        isPrimary: p.id == id,
        isVerified: p.isVerified,
      );
    }).toList();
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.setDefaultPayoutMethod(id);
      return true;
    } catch (e) {
      _payoutMethods = prev;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchWithdrawalsHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _withdrawalsHistory = await _repository.getWithdrawalsHistory();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PayoutReceiptData?> fetchWithdrawalReceipt(String withdrawalId) async {
    _errorMessage = null;
    try {
      return await _repository.getWithdrawalReceipt(withdrawalId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<WithdrawalResult?> requestWithdrawal(
    double amount,
    String payoutMethodId,
  ) async {
    _isSubmittingWithdrawal = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.requestWithdrawal(
        amount,
        payoutMethodId,
      );
      await fetchEarnings();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSubmittingWithdrawal = false;
      notifyListeners();
    }
  }
}
