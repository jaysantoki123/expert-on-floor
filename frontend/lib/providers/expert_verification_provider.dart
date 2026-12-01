import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/expert_verification_model.dart';
import '../repositories/expert_verification_repository.dart';

class ExpertVerificationProvider extends ChangeNotifier {
  final ExpertVerificationRepository _repository;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  ExpertVerificationData? _verificationData;

  ExpertVerificationProvider({ExpertVerificationRepository? repository})
      : _repository = repository ?? ExpertVerificationRepository();

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  ExpertVerificationData? get verificationData => _verificationData;

  int get trustScore => _verificationData?.trustScore ?? 75;
  String get tierLabel => _verificationData?.tierLabel ?? 'Tier 2 Verified';
  String get overallStatus => _verificationData?.overallStatus ?? 'pending';
  List<VerificationStepItem> get steps => _verificationData?.steps ?? [];
  List<ExpertCertificateItem> get certificates =>
      _verificationData?.certificates ?? [];
  List<ExpertAchievementItem> get achievements =>
      _verificationData?.achievements ?? [];
  ExpertIdentityProofItem? get identityProof =>
      _verificationData?.identityProof;
  ExpertPanCardItem? get panCard =>
      _verificationData?.panCard;

  /// Fetches the live verification overview including score, steps, certificates, achievements.
  Future<void> fetchVerificationStatus() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _verificationData = await _repository.getVerificationStatus();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Uploads a new certificate with credential details and proof file.
  Future<bool> uploadCertificate({
    required String title,
    required String issuer,
    String? issueDate,
    String? expiryDate,
    String? credentialId,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.uploadCertificate(
        title: title,
        issuer: issuer,
        issueDate: issueDate,
        expiryDate: expiryDate,
        credentialId: credentialId,
        fileBytes: fileBytes,
        filename: filename,
      );

      // Re-fetch complete state to recalculate trust score & list
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Deletes a certificate by ID.
  Future<bool> deleteCertificate(int id) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteCertificate(id);
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Adds a new achievement or honor.
  Future<bool> addAchievement({
    required String title,
    required String description,
    required String category,
    required String year,
    String? proofUrl,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.addAchievement(
        title: title,
        description: description,
        category: category,
        year: year,
        proofUrl: proofUrl,
      );
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Deletes an achievement by ID.
  Future<bool> deleteAchievement(String id) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteAchievement(id);
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Submits or updates a milestone step.
  Future<bool> submitMilestone(
    String stepId, {
    String? details,
    String? documentUrl,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.submitMilestone(
        stepId,
        details: details,
        documentUrl: documentUrl,
      );
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Uploads government identity proof (Aadhaar, Passport, Voter ID, Driving License).
  Future<bool> uploadIdentityProof({
    required String idType,
    required String idNumber,
    required String nameOnId,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.uploadIdentityProof(
        idType: idType,
        idNumber: idNumber,
        nameOnId: nameOnId,
        fileBytes: fileBytes,
        filename: filename,
      );
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Uploads PAN card & tax compliance document.
  Future<bool> uploadPanCard({
    required String panNumber,
    required String nameOnPan,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.uploadPanCard(
        panNumber: panNumber,
        nameOnPan: nameOnPan,
        fileBytes: fileBytes,
        filename: filename,
      );
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Uploads a verification milestone document.
  Future<bool> uploadDocument(
    String stepId,
    Uint8List fileBytes,
    String filename,
  ) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.uploadVerificationDocument(
        stepId,
        fileBytes,
        filename,
      );
      await fetchVerificationStatus();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
