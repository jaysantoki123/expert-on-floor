import 'package:flutter/foundation.dart';
import '../core/exceptions/app_exceptions.dart';
import '../models/expert_learner_model.dart';
import '../repositories/expert_learners_repository.dart';

class ExpertLearnersProvider extends ChangeNotifier {
  final ExpertLearnersRepository _repository;

  bool _isLoading = false;
  bool _isSavingNote = false;
  String? _errorMessage;
  List<ExpertLearnerItem> _learners = [];
  ExpertLearnerStats _stats = const ExpertLearnerStats.empty();
  String _selectedFilter = 'All';

  ExpertLearnersProvider({ExpertLearnersRepository? repository})
      : _repository = repository ?? ExpertLearnersRepository();

  bool get isLoading => _isLoading;
  bool get isSavingNote => _isSavingNote;
  String? get errorMessage => _errorMessage;
  String get selectedFilter => _selectedFilter;
  List<ExpertLearnerItem> get learners => _learners;
  ExpertLearnerStats get stats => _stats;

  List<ExpertLearnerItem> get filteredLearners {
    if (_selectedFilter == 'All') return _learners;
    if (_selectedFilter == 'Roadmap In-Progress') {
      return _learners
          .where((l) => l.roadmapProgress > 0 && l.roadmapProgress < 1.0)
          .toList();
    }
    return _learners
        .where((l) => l.status.toLowerCase() == _selectedFilter.toLowerCase())
        .toList();
  }

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  Future<void> fetchLearners() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchLearnersWithStats();
      _learners = result.learners;
      _stats = result.stats;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Could not load learners: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> fetchLearnerProgress(int learnerId) async {
    try {
      return await _repository.getLearnerProgress(learnerId);
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveMentorNote({
    required int learnerId,
    required String note,
    List<String>? assignedTasks,
  }) async {
    _isSavingNote = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _repository.saveMentorNote(
        learnerId: learnerId,
        note: note,
        assignedTasks: assignedTasks,
      );

      final updatedNote = data['mentorNote']?.toString() ?? note;
      final rawTasks = data['assignedTasks'];
      final updatedTasks = rawTasks is List
          ? rawTasks.map((e) => e.toString()).toList()
          : assignedTasks;

      _learners = _learners.map((item) {
        if (item.learnerId == learnerId || int.tryParse(item.id) == learnerId) {
          return item.copyWith(
            mentorNote: updatedNote,
            currentTasks: updatedTasks ?? item.currentTasks,
          );
        }
        return item;
      }).toList();

      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Failed to save mentor note: $e';
      return false;
    } finally {
      _isSavingNote = false;
      notifyListeners();
    }
  }
}
