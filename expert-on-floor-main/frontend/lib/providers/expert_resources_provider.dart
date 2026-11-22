import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/exceptions/app_exceptions.dart';
import '../models/learning_resource_model.dart';
import '../repositories/learning_resources_repository.dart';

class ExpertResourcesProvider extends ChangeNotifier {
  final LearningResourcesRepository _repository;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  List<LearningResourceItem> _resources = [];
  LearningResourceStats _stats = const LearningResourceStats.empty();
  String _selectedCategory = 'All';

  ExpertResourcesProvider({LearningResourcesRepository? repository})
      : _repository = repository ?? LearningResourcesRepository();

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  List<LearningResourceItem> get resources => _resources;
  LearningResourceStats get stats => _stats;
  String get selectedCategory => _selectedCategory;

  List<LearningResourceItem> get filteredResources {
    if (_selectedCategory == 'All') return _resources;
    return _resources
        .where((r) => r.category == _selectedCategory)
        .toList();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void _recalculateStats() {
    _stats = LearningResourceStats(
      totalItems: _resources.length,
      totalDownloads: _resources.fold(0, (sum, r) => sum + r.downloads),
      menteeOnlyCount: _resources.where((r) => r.isMenteeOnly).length,
    );
  }

  Future<void> fetchResources() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bundle = await _repository.fetchMyResources();
      _resources = bundle.resources;
      _stats = bundle.stats;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Could not load resources: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> uploadFile(File file) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _repository.uploadResourceFile(file);
    } on AppException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      _errorMessage = 'File upload failed: $e';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> addResource({
    required String title,
    required String description,
    required String category,
    required String fileType,
    required String url,
    String? publicId,
    String? fileSizeLabel,
    bool isMenteeOnly = false,
    int? bookingId,
    String? sessionSummary,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createResource(
        title: title,
        description: description,
        category: category,
        fileType: fileType,
        url: url,
        publicId: publicId,
        fileSizeLabel: fileSizeLabel,
        isMenteeOnly: isMenteeOnly,
        bookingId: bookingId,
        sessionSummary: sessionSummary,
      );
      _resources = [created, ..._resources];
      _recalculateStats();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Could not publish resource: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> toggleVisibility(LearningResourceItem item) async {
    try {
      final updated = await _repository.updateResource(
        id: item.resourceId ?? item.id,
        isMenteeOnly: !item.isMenteeOnly,
      );
      _resources = _resources
          .map((r) => r.id == item.id ? updated : r)
          .toList();
      _recalculateStats();
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to update visibility: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteResource(LearningResourceItem item) async {
    try {
      await _repository.deleteResource(item.resourceId ?? item.id);
      _resources = _resources.where((r) => r.id != item.id).toList();
      _recalculateStats();
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to delete resource: $e';
      notifyListeners();
      return false;
    }
  }
}
