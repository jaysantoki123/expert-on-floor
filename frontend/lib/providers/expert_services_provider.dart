import 'package:flutter/foundation.dart';
import '../models/expert_service_model.dart';
import '../repositories/expert_services_repository.dart';

class ExpertServicesProvider extends ChangeNotifier {
  final ExpertServicesRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  List<ExpertServicePackage> _services = [];

  ExpertServicesProvider({ExpertServicesRepository? repository})
      : _repository = repository ?? ExpertServicesRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ExpertServicePackage> get services => _services;

  Future<void> fetchServices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _services = await _repository.getServices();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addService(ExpertServicePackage service) async {
    try {
      final created = await _repository.createService(service);
      _services.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateService(ExpertServicePackage service) async {
    try {
      final res = await _repository.updateService(service);
      final index = _services.indexWhere((s) => s.id == service.id);
      if (index != -1) {
        _services[index] = res;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleActive(String id) async {
    final index = _services.indexWhere((s) => s.id == id);
    if (index == -1) return;

    final original = _services[index];
    _services[index] = original.copyWith(isActive: !original.isActive);
    notifyListeners();

    try {
      await _repository.toggleService(id);
    } catch (e) {
      final revertIndex = _services.indexWhere((s) => s.id == id);
      if (revertIndex != -1) {
        _services[revertIndex] = original;
      }
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> deleteService(String id) async {
    final index = _services.indexWhere((s) => s.id == id);
    if (index == -1) return false;

    final removed = _services[index];
    _services.removeAt(index);
    notifyListeners();

    try {
      await _repository.deleteService(id);
      return true;
    } catch (e) {
      if (index <= _services.length) {
        _services.insert(index, removed);
      } else {
        _services.add(removed);
      }
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Fetches public active services for a given expert by ID (used by learner profile).
  Future<List<ExpertServicePackage>> getServicesForExpert(dynamic expertId) async {
    return await _repository.getExpertServices(expertId);
  }
}
