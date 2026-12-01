import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/expert_verification_model.dart';
import '../../providers/expert_verification_provider.dart';

class ExpertVerificationScreen extends StatefulWidget {
  const ExpertVerificationScreen({super.key});

  @override
  State<ExpertVerificationScreen> createState() =>
      _ExpertVerificationScreenState();
}

class _ExpertVerificationScreenState extends State<ExpertVerificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpertVerificationProvider>().fetchVerificationStatus();
    });
  }

  IconData _iconForStep(String stepId) {
    switch (stepId) {
      case 'gov_id':
        return Icons.badge_rounded;
      case 'linkedin':
        return Icons.work_outline_rounded;
      case 'pan_tax':
        return Icons.receipt_long_rounded;
      case 'certifications':
        return Icons.workspace_premium_rounded;
      case 'video_demo':
        return Icons.video_camera_front_rounded;
      default:
        return Icons.verified_user_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.ink,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Verification & Trust Badges',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(49),
            child: Column(
              children: [
                TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.badge_outlined, size: 18),
                      text: 'Identity & KYC',
                    ),
                    Tab(
                      icon: Icon(Icons.workspace_premium_outlined, size: 18),
                      text: 'Certificates',
                    ),
                    Tab(
                      icon: Icon(Icons.emoji_events_outlined, size: 18),
                      text: 'Honors & Video',
                    ),
                  ],
                ),
                Container(color: AppColors.line, height: 1),
              ],
            ),
          ),
        ),
        body: Consumer<ExpertVerificationProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && provider.verificationData == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => provider.fetchVerificationStatus(),
              child: TabBarView(
                children: [
                  // Tab 1: Identity & KYC
                  _buildIdentityKycTab(provider),

                  // Tab 2: Certifications & Licenses
                  _buildCertificatesTab(provider),

                  // Tab 3: Honors, Video & Milestones
                  _buildHonorsMilestonesTab(provider),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: IDENTITY & KYC (Aadhaar & PAN)
  // -------------------------------------------------------------
  Widget _buildIdentityKycTab(ExpertVerificationProvider provider) {
    final idProof = provider.identityProof;
    final pan = provider.panCard;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trust Status Card
          _buildTrustStatusCard(provider),
          const SizedBox(height: 20),

          const Text(
            'Government & Tax Identification',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Verify your government identity and PAN card to enable instant payouts and earn the Top Verified Mentor badge.',
            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 16),

          // Government ID (Aadhaar / Passport) Card
          _buildGovernmentIdCard(idProof, provider),
          const SizedBox(height: 16),

          // PAN Card Card
          _buildPanCard(pan, provider),
          const SizedBox(height: 20),

          // Security & Privacy Disclaimer Card
          _buildPrivacyDisclaimerCard(),
        ],
      ),
    );
  }

  Widget _buildGovernmentIdCard(
    ExpertIdentityProofItem? idProof,
    ExpertVerificationProvider provider,
  ) {
    final hasProof = idProof != null && idProof.idNumberMasked != null;
    final status = idProof?.status.toLowerCase() ?? 'not_submitted';
    final isVerified = status == 'verified';
    final isPending = status == 'pending';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isVerified
              ? const Color(0xFF86EFAC)
              : (isPending ? const Color(0xFFFDE68A) : AppColors.line),
          width: isVerified || isPending ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFEAF7EF)
                      : (isPending
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFF3F4F6)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.badge_rounded,
                  color: isVerified
                      ? const Color(0xFF16A34A)
                      : (isPending
                          ? const Color(0xFFD97706)
                          : AppColors.muted),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      idProof?.idType ?? 'Government Identity Proof',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Aadhaar Card, Passport, or Voter ID',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 14),

          if (hasProof) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.fingerprint_rounded,
                      size: 20, color: AppColors.ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          idProof.idNumberMasked ?? '•••• •••• 4821',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.ink,
                            fontFamily: 'monospace',
                          ),
                        ),
                        if (idProof.nameOnId != null &&
                            idProof.nameOnId!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Name: ${idProof.nameOnId}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (idProof.documentUrl != null &&
                      idProof.documentUrl!.isNotEmpty)
                    const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 14, color: Color(0xFF16A34A)),
                        SizedBox(width: 4),
                        Text(
                          'Proof Attached',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: _showUploadIdentitySheet,
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: const Text('Update Identity Document'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ] else ...[
            const Text(
              'No identity document uploaded yet. Upload a clear photo or PDF of your Aadhaar card or passport.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _showUploadIdentitySheet,
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload Government ID'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPanCard(
    ExpertPanCardItem? pan,
    ExpertVerificationProvider provider,
  ) {
    final hasPan = pan != null && pan.panNumberMasked != null;
    final status = pan?.status.toLowerCase() ?? 'not_submitted';
    final isVerified = status == 'verified';
    final isPending = status == 'pending';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isVerified
              ? const Color(0xFF86EFAC)
              : (isPending ? const Color(0xFFFDE68A) : AppColors.line),
          width: isVerified || isPending ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFEAF7EF)
                      : (isPending
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFF3F4F6)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: isVerified
                      ? const Color(0xFF16A34A)
                      : (isPending
                          ? const Color(0xFFD97706)
                          : AppColors.muted),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Permanent Account Number (PAN)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Required for Indian Tax & TDS deduction',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 14),

          if (hasPan) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.credit_card_rounded,
                      size: 20, color: AppColors.ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pan.panNumberMasked ?? 'ABCDE••••F',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: AppColors.ink,
                            fontFamily: 'monospace',
                          ),
                        ),
                        if (pan.nameOnPan != null &&
                            pan.nameOnPan!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Name: ${pan.nameOnPan}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (pan.documentUrl != null &&
                      pan.documentUrl!.isNotEmpty)
                    const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 14, color: Color(0xFF16A34A)),
                        SizedBox(width: 4),
                        Text(
                          'PAN Attached',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: _showUploadPanSheet,
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: const Text('Update PAN Card'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ] else ...[
            const Text(
              'No PAN card on file. Upload your PAN card to qualify for instant withdrawals and tax compliance.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _showUploadPanSheet,
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload PAN Card'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final isVerified = status == 'verified';
    final isPending = status == 'pending';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isVerified
            ? const Color(0xFFEAF7EF)
            : (isPending ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified
                ? Icons.check_circle_rounded
                : (isPending
                    ? Icons.pending_rounded
                    : Icons.help_outline_rounded),
            size: 11,
            color: isVerified
                ? const Color(0xFF16A34A)
                : (isPending ? const Color(0xFFB45309) : AppColors.muted),
          ),
          const SizedBox(width: 4),
          Text(
            isVerified
                ? 'Verified'
                : (isPending ? 'Under Review' : 'Not Submitted'),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isVerified
                  ? const Color(0xFF16A34A)
                  : (isPending ? const Color(0xFFB45309) : AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyDisclaimerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 20, color: Color(0xFF475569)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy & Security First',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your government ID and PAN details are encrypted and stored in secure cloud storage. ID numbers are masked to prevent identity leaks and are solely used for KYC and mandatory TDS filings.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 2: CERTIFICATES & LICENSES
  // -------------------------------------------------------------
  Widget _buildCertificatesTab(ExpertVerificationProvider provider) {
    final certs = provider.certificates;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTrustStatusCard(provider),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Professional Certificates (${certs.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showUploadCertificateSheet,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Certificate'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Upload technical certifications (AWS, GCP, Scrum, Microsoft) and university degrees to demonstrate domain expertise.',
            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 16),

          if (certs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.workspace_premium_outlined,
                      size: 32,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No Certificates Uploaded',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Add your verified credentials to increase your trust score up to +20 points.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _showUploadCertificateSheet,
                    icon: const Icon(Icons.upload_file_rounded, size: 16),
                    label: const Text('Upload Certificate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
          else
            ...certs.map((c) => _buildCertificateCard(c, provider)),
        ],
      ),
    );
  }

  Widget _buildCertificateCard(
    ExpertCertificateItem cert,
    ExpertVerificationProvider provider,
  ) {
    final status = cert.status.toLowerCase();
    final isVerified = status == 'verified';
    final isRejected = status == 'rejected';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFEAF7EF)
                      : (isRejected
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFFFFBEB)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.verified_outlined,
                  color: isVerified
                      ? const Color(0xFF22C55E)
                      : (isRejected
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFD97706)),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cert.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${cert.issuer}${cert.issueDate != null && cert.issueDate!.isNotEmpty ? ' • ${cert.issueDate}' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    if (cert.credentialId != null &&
                        cert.credentialId!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${cert.credentialId}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                tooltip: 'Delete Certificate',
                onPressed: () => _confirmDeleteCertificate(cert, provider),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFEAF7EF)
                      : (isRejected
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFFEF3C7)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVerified
                          ? Icons.check_circle_rounded
                          : (isRejected
                              ? Icons.cancel_rounded
                              : Icons.access_time_rounded),
                      size: 11,
                      color: isVerified
                          ? const Color(0xFF22C55E)
                          : (isRejected
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFB45309)),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isVerified
                          ? 'Verified'
                          : (isRejected ? 'Rejected' : 'Under Review'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isVerified
                            ? const Color(0xFF22C55E)
                            : (isRejected
                                ? const Color(0xFFDC2626)
                                : const Color(0xFFB45309)),
                      ),
                    ),
                  ],
                ),
              ),
              if (cert.fileUrl.isNotEmpty)
                const Row(
                  children: [
                    Icon(Icons.cloud_done_rounded,
                        size: 13, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'Proof Attached',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 3: HONORS & VIDEO DEMO
  // -------------------------------------------------------------
  Widget _buildHonorsMilestonesTab(ExpertVerificationProvider provider) {
    final achs = provider.achievements;
    final steps = provider.steps;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTrustStatusCard(provider),
          const SizedBox(height: 20),

          // Verification Milestones Checklist
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Verification Milestones',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${steps.where((s) => s.status.toLowerCase() == 'verified').length}/${steps.length} Complete',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...steps.map((step) => _buildStepCard(step)),

          const SizedBox(height: 24),

          // Achievements & Honors
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Key Honors & Talks (${achs.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showAddAchievementSheet,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Honor'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Highlight speaking keynotes, hackathon wins, research papers, and technical patents.',
            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 12),

          if (achs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: const Column(
                children: [
                  Icon(Icons.emoji_events_outlined,
                      size: 28, color: AppColors.muted),
                  SizedBox(height: 8),
                  Text(
                    'No Honors Added Yet',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Add speaking engagements, community awards, or patents.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ],
              ),
            )
          else
            ...achs.map((a) => _buildAchievementCard(a, provider)),

          const SizedBox(height: 24),
          _buildBenefitsCard(),
        ],
      ),
    );
  }

  Widget _buildStepCard(VerificationStepItem step) {
    final status = step.status.toLowerCase();
    final isVerified = status == 'verified';
    final isActionRequired = status == 'action_required';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActionRequired
              ? const Color(0xFFFDE68A)
              : AppColors.line,
          width: isActionRequired ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isVerified
                  ? const Color(0xFFEAF7EF)
                  : (isActionRequired
                      ? const Color(0xFFFFFBEB)
                      : const Color(0xFFF3F4F6)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _iconForStep(step.id),
              color: isVerified
                  ? const Color(0xFF22C55E)
                  : (isActionRequired
                      ? const Color(0xFFD97706)
                      : AppColors.muted),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        step.title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    _buildStatusBadge(step.status),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  step.description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(
    ExpertAchievementItem item,
    ExpertVerificationProvider provider,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFD97706),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.year,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.category,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
            tooltip: 'Delete Achievement',
            onPressed: () => _confirmDeleteAchievement(item, provider),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustStatusCard(ExpertVerificationProvider provider) {
    final score = provider.trustScore;
    final tier = provider.tierLabel;
    final isHighTrust = score >= 80;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isHighTrust
              ? const [Color(0xFF009D45), Color(0xFF007A35)]
              : const [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isHighTrust ? AppColors.primary : const Color(0xFF2563EB))
                .withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verified Mentor Badge',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Trust Score: $score/100 ($tier)',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (score / 100.0).clamp(0.0, 1.0),
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Why Complete Verification?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          _buildBenefitRow(
            Icons.trending_up_rounded,
            '3.5x higher student booking rate',
            'Learners overwhelmingly trust verified experts with verified credentials.',
          ),
          const SizedBox(height: 10),
          _buildBenefitRow(
            Icons.bolt_rounded,
            'Instant 24-Hour Payouts',
            'Full KYC unlocks instant UPI & bank transfers with zero escrow hold.',
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // BOTTOM SHEETS
  // -------------------------------------------------------------
  void _showUploadIdentitySheet() {
    final nameCtrl = TextEditingController();
    final numberCtrl = TextEditingController();
    String selectedIdType = 'Aadhaar Card';
    final idTypes = ['Aadhaar Card', 'Passport', 'Driving License', 'Voter ID'];

    Uint8List? pickedFileBytes;
    String? pickedFileName;
    int? pickedFileSize;
    bool isPickingFile = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isSubmitting =
                context.watch<ExpertVerificationProvider>().isSubmitting;

            Future<void> pickFile() async {
              setSheetState(() => isPickingFile = true);
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
                  withData: true,
                );

                if (result != null && result.files.isNotEmpty) {
                  final file = result.files.single;
                  Uint8List? bytes = file.bytes;
                  if (bytes == null && file.path != null) {
                    bytes = await File(file.path!).readAsBytes();
                  }

                  if (bytes != null) {
                    setSheetState(() {
                      pickedFileBytes = bytes;
                      pickedFileName = file.name;
                      pickedFileSize = file.size;
                    });
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('File picker error: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              } finally {
                setSheetState(() => isPickingFile = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Upload Government Identity Proof',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Document Type *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: selectedIdType,
                        items: idTypes
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedIdType = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Full Name on Document *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Rahul Sharma',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$selectedIdType Number *',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: numberCtrl,
                        decoration: InputDecoration(
                          hintText: selectedIdType == 'Aadhaar Card'
                              ? 'e.g. 9876 5432 1098'
                              : 'e.g. A1234567',
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Document Photo or PDF *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: isPickingFile ? null : pickFile,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: pickedFileName != null
                                ? const Color(0xFFEAF7EF)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: pickedFileName != null
                                  ? const Color(0xFF22C55E)
                                  : AppColors.line,
                              width: pickedFileName != null ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                pickedFileName != null
                                    ? Icons.check_circle_rounded
                                    : Icons.cloud_upload_outlined,
                                size: 30,
                                color: pickedFileName != null
                                    ? const Color(0xFF22C55E)
                                    : AppColors.primary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                pickedFileName ??
                                    'Select Aadhaar/Passport Photo or PDF',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pickedFileName != null
                                      ? const Color(0xFF15803D)
                                      : AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pickedFileSize != null
                                    ? '${(pickedFileSize! / 1024).toStringAsFixed(1)} KB • Tap to replace'
                                    : 'Supported: PDF, JPG, PNG (Max 10MB)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final name = nameCtrl.text.trim();
                                  final num = numberCtrl.text.trim();

                                  if (name.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter full name on document',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (num.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter ID number',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (pickedFileBytes == null) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please select a document file (PDF or Image)',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final provider = context
                                      .read<ExpertVerificationProvider>();
                                  final success =
                                      await provider.uploadIdentityProof(
                                    idType: selectedIdType,
                                    idNumber: num,
                                    nameOnId: name,
                                    fileBytes: pickedFileBytes!,
                                    filename: pickedFileName ?? 'id_proof.pdf',
                                  );

                                  if (ctx.mounted) Navigator.pop(ctx);

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'Identity document submitted for verification!'
                                              : 'Upload failed: ${provider.errorMessage ?? ""}',
                                        ),
                                        backgroundColor: success
                                            ? AppColors.primary
                                            : Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Submit Identity Proof',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showUploadPanSheet() {
    final nameCtrl = TextEditingController();
    final panCtrl = TextEditingController();

    Uint8List? pickedFileBytes;
    String? pickedFileName;
    int? pickedFileSize;
    bool isPickingFile = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isSubmitting =
                context.watch<ExpertVerificationProvider>().isSubmitting;

            Future<void> pickFile() async {
              setSheetState(() => isPickingFile = true);
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
                  withData: true,
                );

                if (result != null && result.files.isNotEmpty) {
                  final file = result.files.single;
                  Uint8List? bytes = file.bytes;
                  if (bytes == null && file.path != null) {
                    bytes = await File(file.path!).readAsBytes();
                  }

                  if (bytes != null) {
                    setSheetState(() {
                      pickedFileBytes = bytes;
                      pickedFileName = file.name;
                      pickedFileSize = file.size;
                    });
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('File picker error: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              } finally {
                setSheetState(() => isPickingFile = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Upload PAN Card (Tax Compliance)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Name as printed on PAN *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Rahul Sharma',
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '10-Digit PAN Number *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: panCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'e.g. ABCDE1234F',
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'PAN Card Photo or PDF *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: isPickingFile ? null : pickFile,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: pickedFileName != null
                                ? const Color(0xFFEAF7EF)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: pickedFileName != null
                                  ? const Color(0xFF22C55E)
                                  : AppColors.line,
                              width: pickedFileName != null ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                pickedFileName != null
                                    ? Icons.check_circle_rounded
                                    : Icons.cloud_upload_outlined,
                                size: 30,
                                color: pickedFileName != null
                                    ? const Color(0xFF22C55E)
                                    : AppColors.primary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                pickedFileName ?? 'Select PAN Card Photo or PDF',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pickedFileName != null
                                      ? const Color(0xFF15803D)
                                      : AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pickedFileSize != null
                                    ? '${(pickedFileSize! / 1024).toStringAsFixed(1)} KB • Tap to replace'
                                    : 'Supported: PDF, JPG, PNG (Max 10MB)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final name = nameCtrl.text.trim();
                                  final pan =
                                      panCtrl.text.trim().toUpperCase();

                                  if (name.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter name as on PAN card',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (pan.isEmpty || pan.length != 10) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter valid 10-character PAN',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (pickedFileBytes == null) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please select PAN document photo or PDF',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final provider = context
                                      .read<ExpertVerificationProvider>();
                                  final success =
                                      await provider.uploadPanCard(
                                    panNumber: pan,
                                    nameOnPan: name,
                                    fileBytes: pickedFileBytes!,
                                    filename: pickedFileName ?? 'pan_card.pdf',
                                  );

                                  if (ctx.mounted) Navigator.pop(ctx);

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'PAN card submitted for tax verification!'
                                              : 'Upload failed: ${provider.errorMessage ?? ""}',
                                        ),
                                        backgroundColor: success
                                            ? AppColors.primary
                                            : Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Submit PAN Card',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showUploadCertificateSheet() {
    final titleCtrl = TextEditingController();
    final issuerCtrl = TextEditingController();
    final issueDateCtrl = TextEditingController();
    final credentialIdCtrl = TextEditingController();

    Uint8List? pickedFileBytes;
    String? pickedFileName;
    int? pickedFileSize;
    bool isPickingFile = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isSubmitting =
                context.watch<ExpertVerificationProvider>().isSubmitting;

            Future<void> pickFile() async {
              setSheetState(() => isPickingFile = true);
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
                  withData: true,
                );

                if (result != null && result.files.isNotEmpty) {
                  final file = result.files.single;
                  Uint8List? bytes = file.bytes;
                  if (bytes == null && file.path != null) {
                    bytes = await File(file.path!).readAsBytes();
                  }

                  if (bytes != null) {
                    setSheetState(() {
                      pickedFileBytes = bytes;
                      pickedFileName = file.name;
                      pickedFileSize = file.size;
                    });
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('File picker error: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              } finally {
                setSheetState(() => isPickingFile = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Upload Credential Certificate',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Certificate Name *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. AWS Certified Solutions Architect',
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Issuing Organization *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: issuerCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Amazon Web Services / Google Cloud',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Issue Date / Year',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: issueDateCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. 2024',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Credential ID (optional)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: credentialIdCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. AWS-123456',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Proof Document (PDF or Image) *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: isPickingFile ? null : pickFile,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: pickedFileName != null
                                ? const Color(0xFFEAF7EF)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: pickedFileName != null
                                  ? const Color(0xFF22C55E)
                                  : AppColors.line,
                              width: pickedFileName != null ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                pickedFileName != null
                                    ? Icons.check_circle_rounded
                                    : Icons.cloud_upload_outlined,
                                size: 32,
                                color: pickedFileName != null
                                    ? const Color(0xFF22C55E)
                                    : AppColors.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                pickedFileName ??
                                    'Tap to select PDF or Image (Max 10MB)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pickedFileName != null
                                      ? const Color(0xFF15803D)
                                      : AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                pickedFileSize != null
                                    ? '${(pickedFileSize! / 1024).toStringAsFixed(1)} KB • Tap to replace'
                                    : 'Supported: PDF, JPG, PNG',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final title = titleCtrl.text.trim();
                                  final issuer = issuerCtrl.text.trim();

                                  if (title.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter certificate name',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (issuer.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter issuing organization',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (pickedFileBytes == null) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please select a proof file (PDF or Image)',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final provider = context
                                      .read<ExpertVerificationProvider>();
                                  final success =
                                      await provider.uploadCertificate(
                                    title: title,
                                    issuer: issuer,
                                    issueDate: issueDateCtrl.text.trim(),
                                    credentialId:
                                        credentialIdCtrl.text.trim(),
                                    fileBytes: pickedFileBytes!,
                                    filename: pickedFileName ?? '$title.pdf',
                                  );

                                  if (ctx.mounted) Navigator.pop(ctx);

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'Certificate uploaded and submitted for review!'
                                              : 'Upload failed: ${provider.errorMessage ?? ""}',
                                        ),
                                        backgroundColor: success
                                            ? AppColors.primary
                                            : Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Submit Certificate',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddAchievementSheet() {
    final titleCtrl = TextEditingController();
    final yearCtrl =
        TextEditingController(text: DateTime.now().year.toString());
    final descCtrl = TextEditingController();
    String selectedCategory = 'Award';

    final categories = [
      'Award',
      'Speaker',
      'Publication',
      'Patent',
      'Milestone',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isSubmitting =
                context.watch<ExpertVerificationProvider>().isSubmitting;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Add Achievement or Honor',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Title *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Keynote Speaker at Flutter Global Summit',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Category *',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  value: selectedCategory,
                                  items: categories
                                      .map(
                                        (cat) => DropdownMenuItem(
                                          value: cat,
                                          child: Text(cat),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setSheetState(
                                        () => selectedCategory = val,
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Year *',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: yearCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. 2024',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText:
                              'Brief context about this achievement or milestone...',
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final title = titleCtrl.text.trim();
                                  final year = yearCtrl.text.trim();

                                  if (title.isEmpty) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter achievement title',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final provider = context
                                      .read<ExpertVerificationProvider>();
                                  final success =
                                      await provider.addAchievement(
                                    title: title,
                                    category: selectedCategory,
                                    year: year.isEmpty
                                        ? DateTime.now().year.toString()
                                        : year,
                                    description: descCtrl.text.trim(),
                                  );

                                  if (ctx.mounted) Navigator.pop(ctx);

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'Achievement added!'
                                              : 'Failed to add achievement: ${provider.errorMessage ?? ""}',
                                        ),
                                        backgroundColor: success
                                            ? AppColors.primary
                                            : Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Save Achievement',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteCertificate(
    ExpertCertificateItem cert,
    ExpertVerificationProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Certificate?'),
        content: Text('Are you sure you want to remove "${cert.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final success = await provider.deleteCertificate(cert.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Certificate removed.'
                          : 'Failed to delete certificate: ${provider.errorMessage ?? ""}',
                    ),
                    backgroundColor:
                        success ? AppColors.primary : Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAchievement(
    ExpertAchievementItem item,
    ExpertVerificationProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Achievement?'),
        content: Text('Are you sure you want to remove "${item.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final success = await provider.deleteAchievement(item.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Achievement removed.'
                          : 'Failed to delete achievement: ${provider.errorMessage ?? ""}',
                    ),
                    backgroundColor:
                        success ? AppColors.primary : Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
