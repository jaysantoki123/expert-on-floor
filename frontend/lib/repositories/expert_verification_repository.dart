import 'dart:convert';
import 'dart:typed_data';

import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_verification_model.dart';
import '../utils/api_constants.dart';

class ExpertVerificationRepository {
  final ApiClient _apiClient;

  ExpertVerificationRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  /// Fetches comprehensive verification status, dynamic trust score, tier label,
  /// milestone steps, uploaded certificates, and achievements.
  Future<ExpertVerificationData> getVerificationStatus() async {
    final relativePath = ApiConstants.expertVerificationUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    try {
      final response = await _apiClient.get(relativePath);
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] != null) {
        return ExpertVerificationData.fromJson(
          body['data'] as Map<String, dynamic>,
        );
      }
      return _getDefaultVerification();
    } catch (_) {
      return _getDefaultVerification();
    }
  }

  /// Uploads a new credential/certificate with proof document to Cloudinary and registers it.
  Future<ExpertCertificateItem> uploadCertificate({
    required String title,
    required String issuer,
    String? issueDate,
    String? expiryDate,
    String? credentialId,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    final relativePath = ApiConstants.expertCertificateUploadUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final fields = <String, String>{
      'title': title.trim(),
      'issuer': issuer.trim(),
      if (issueDate != null && issueDate.trim().isNotEmpty)
        'issueDate': issueDate.trim(),
      if (expiryDate != null && expiryDate.trim().isNotEmpty)
        'expiryDate': expiryDate.trim(),
      if (credentialId != null && credentialId.trim().isNotEmpty)
        'credentialId': credentialId.trim(),
    };

    final response = await _apiClient.uploadFile(
      relativePath,
      fieldName: 'certificate',
      fileBytes: fileBytes,
      filename: filename,
      fields: fields,
    );

    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertCertificateItem.fromJson(
        body['data'] as Map<String, dynamic>,
      );
    }
    throw ValidationException(
      body['message'] ?? 'Failed to upload certificate',
    );
  }

  /// Deletes a certificate by ID from Cloudinary and database.
  Future<void> deleteCertificate(int id) async {
    final relativePath = ApiConstants.expertCertificateItemUrl(id).replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.delete(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to delete certificate',
      );
    }
  }

  /// Adds a key achievement/honor.
  Future<ExpertAchievementItem> addAchievement({
    required String title,
    required String description,
    required String category,
    required String year,
    String? proofUrl,
  }) async {
    final relativePath = ApiConstants.expertAchievementUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.post(
      relativePath,
      body: {
        'title': title.trim(),
        'description': description.trim(),
        'category': category.trim(),
        'year': year.trim(),
        if (proofUrl != null && proofUrl.trim().isNotEmpty)
          'proofUrl': proofUrl.trim(),
      },
    );
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertAchievementItem.fromJson(
        body['data'] as Map<String, dynamic>,
      );
    }
    throw ValidationException(
      body['message'] ?? 'Failed to add achievement',
    );
  }

  /// Deletes an achievement by ID.
  Future<void> deleteAchievement(String id) async {
    final relativePath = ApiConstants.expertAchievementItemUrl(id).replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.delete(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to delete achievement',
      );
    }
  }

  /// Submits or updates a verification milestone step.
  Future<void> submitMilestone(
    String stepId, {
    String? details,
    String? documentUrl,
  }) async {
    final relativePath = ApiConstants.expertMilestoneSubmitUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.post(
      relativePath,
      body: {
        'stepId': stepId,
        if (details != null && details.trim().isNotEmpty)
          'details': details.trim(),
        if (documentUrl != null && documentUrl.trim().isNotEmpty)
          'documentUrl': documentUrl.trim(),
      },
    );
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ValidationException(
        body['message'] ?? 'Failed to submit milestone',
      );
    }
  }

  /// Uploads government identity proof (Aadhaar, Passport, Voter ID, Driving License)
  Future<ExpertIdentityProofItem> uploadIdentityProof({
    required String idType,
    required String idNumber,
    required String nameOnId,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    final relativePath = ApiConstants.expertIdentityUploadUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.uploadFile(
      relativePath,
      fieldName: 'document',
      fileBytes: fileBytes,
      filename: filename,
      fields: {
        'idType': idType.trim(),
        'idNumber': idNumber.trim(),
        'nameOnId': nameOnId.trim(),
      },
    );
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertIdentityProofItem.fromJson(
        body['data'] as Map<String, dynamic>,
      );
    }
    throw ValidationException(
      body['message'] ?? 'Failed to upload identity proof',
    );
  }

  /// Uploads PAN card & tax compliance document
  Future<ExpertPanCardItem> uploadPanCard({
    required String panNumber,
    required String nameOnPan,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    final relativePath = ApiConstants.expertPanUploadUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    final response = await _apiClient.uploadFile(
      relativePath,
      fieldName: 'document',
      fileBytes: fileBytes,
      filename: filename,
      fields: {
        'panNumber': panNumber.trim().toUpperCase(),
        'nameOnPan': nameOnPan.trim(),
      },
    );
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] != null) {
      return ExpertPanCardItem.fromJson(
        body['data'] as Map<String, dynamic>,
      );
    }
    throw ValidationException(
      body['message'] ?? 'Failed to upload PAN card',
    );
  }

  /// Legacy helper for milestone document uploads.
  Future<void> uploadVerificationDocument(
    String stepId,
    Uint8List fileBytes,
    String filename,
  ) async {
    final relativePath = ApiConstants.expertVerificationUploadUrl.replaceFirst(
      ApiConstants.baseUrl,
      '',
    );
    try {
      final response = await _apiClient.uploadFile(
        relativePath,
        fieldName: 'document',
        fileBytes: fileBytes,
        filename: filename,
        fields: {'stepId': stepId},
      );
      final body = jsonDecode(response.body);
      if (body['success'] != true) {
        throw ValidationException(
          body['message'] ?? 'Failed to upload verification document',
        );
      }
    } catch (e) {
      if (e is AppException) rethrow;
    }
  }

  ExpertVerificationData _getDefaultVerification() {
    return ExpertVerificationData(
      overallStatus: 'pending',
      trustScore: 75,
      tierLabel: 'Tier 2 Verified',
      steps: [
        VerificationStepItem(
          id: 'gov_id',
          title: 'Government Identity Proof',
          description:
              'Aadhaar Card / Passport verified. Full name and DOB matched.',
          status: 'verified',
        ),
        VerificationStepItem(
          id: 'linkedin',
          title: 'Professional Experience & LinkedIn',
          description:
              'Senior Software Engineer verified via work email & LinkedIn profile.',
          status: 'verified',
        ),
        VerificationStepItem(
          id: 'pan_tax',
          title: 'PAN Card & Tax Identification',
          description:
              'Tax compliance verified for instant TDS deduction & payouts.',
          status: 'verified',
        ),
        VerificationStepItem(
          id: 'certifications',
          title: 'Cloud & Tech Certifications',
          description:
              'Google Cloud Certified Professional Cloud Architect uploaded.',
          status: 'verified',
        ),
        VerificationStepItem(
          id: 'video_demo',
          title: 'Video Introduction & Speaking Demo',
          description:
              '1-minute introduction video to demonstrate mentorship communication skills.',
          status: 'action_required',
        ),
      ],
      certificates: [],
      achievements: [],
    );
  }
}
