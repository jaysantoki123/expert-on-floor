import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/models/expert_verification_model.dart';
import 'package:flutter_application_1/providers/expert_verification_provider.dart';
import 'package:flutter_application_1/repositories/expert_verification_repository.dart';
import 'package:flutter_application_1/screens/expert/expert_verification_screen.dart';

class MockVerificationRepository extends ExpertVerificationRepository {
  final ExpertVerificationData data;

  MockVerificationRepository(this.data);

  @override
  Future<ExpertVerificationData> getVerificationStatus() async => data;

  @override
  Future<ExpertIdentityProofItem> uploadIdentityProof({
    required String idType,
    required String idNumber,
    required String nameOnId,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    return ExpertIdentityProofItem(
      idType: idType,
      idNumberMasked: '•••• •••• ${idNumber.replaceAll(" ", "").substring(idNumber.length - 4)}',
      nameOnId: nameOnId,
      status: 'pending',
    );
  }

  @override
  Future<ExpertPanCardItem> uploadPanCard({
    required String panNumber,
    required String nameOnPan,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    return ExpertPanCardItem(
      panNumberMasked: '${panNumber.substring(0, 2)}•••••${panNumber.substring(panNumber.length - 2)}',
      nameOnPan: nameOnPan,
      status: 'pending',
    );
  }
}

void main() {
  group('Expert Verification Model, Provider & 3-Tab UI Tests', () {
    final sampleJson = {
      'overallStatus': 'verified',
      'trustScore': 95,
      'tierLabel': 'Tier 1 Certified',
      'identityProof': {
        'idType': 'Aadhaar Card',
        'idNumberMasked': '•••• •••• 1098',
        'nameOnId': 'Rahul Sharma',
        'documentUrl': 'https://res.cloudinary.com/demo/image/upload/aadhaar.pdf',
        'status': 'verified',
        'submittedAt': '2026-11-26T10:00:00Z',
      },
      'panCard': {
        'panNumberMasked': 'AB•••••4F',
        'nameOnPan': 'Rahul Sharma',
        'documentUrl': 'https://res.cloudinary.com/demo/image/upload/pan.pdf',
        'status': 'verified',
        'submittedAt': '2026-11-26T10:05:00Z',
      },
      'steps': [
        {
          'id': 'gov_id',
          'title': 'Government Identity Proof',
          'description': 'Aadhaar Card / Passport verified.',
          'status': 'verified',
        },
        {
          'id': 'certifications',
          'title': 'Cloud & Tech Certifications',
          'description': 'Google Cloud Certified Professional Cloud Architect.',
          'status': 'verified',
        },
      ],
      'certificates': [
        {
          'id': 101,
          'title': 'AWS Certified Solutions Architect',
          'issuer': 'Amazon Web Services',
          'issueDate': '2024',
          'credentialId': 'AWS-12345',
          'fileUrl': 'https://res.cloudinary.com/demo/image/upload/sample.pdf',
          'status': 'verified',
        },
      ],
      'achievements': [
        {
          'id': 'ach-1',
          'title': 'Keynote Speaker at FlutterConf',
          'category': 'Speaker',
          'year': '2024',
          'description': 'Spoke about high performance Flutter state management.',
        },
      ],
    };

    test('ExpertVerificationData parses identityProof and panCard correctly', () {
      final data = ExpertVerificationData.fromJson(sampleJson);

      expect(data.trustScore, 95);
      expect(data.tierLabel, 'Tier 1 Certified');
      expect(data.identityProof, isNotNull);
      expect(data.identityProof!.idType, 'Aadhaar Card');
      expect(data.identityProof!.idNumberMasked, '•••• •••• 1098');
      expect(data.identityProof!.nameOnId, 'Rahul Sharma');
      expect(data.identityProof!.status, 'verified');

      expect(data.panCard, isNotNull);
      expect(data.panCard!.panNumberMasked, 'AB•••••4F');
      expect(data.panCard!.nameOnPan, 'Rahul Sharma');
      expect(data.panCard!.status, 'verified');

      expect(data.certificates.length, 1);
      expect(data.achievements.length, 1);
    });

    test('ExpertVerificationProvider loads data and exposes identity & PAN getters', () async {
      final parsedData = ExpertVerificationData.fromJson(sampleJson);
      final repo = MockVerificationRepository(parsedData);
      final provider = ExpertVerificationProvider(repository: repo);

      await provider.fetchVerificationStatus();

      expect(provider.trustScore, 95);
      expect(provider.identityProof?.idNumberMasked, '•••• •••• 1098');
      expect(provider.panCard?.panNumberMasked, 'AB•••••4F');
      expect(provider.certificates.length, 1);
      expect(provider.achievements.length, 1);
    });

    testWidgets('ExpertVerificationScreen renders 3-tab layout and switches tabs seamlessly',
        (WidgetTester tester) async {
      final parsedData = ExpertVerificationData.fromJson(sampleJson);
      final repo = MockVerificationRepository(parsedData);
      final provider = ExpertVerificationProvider(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ExpertVerificationProvider>.value(
            value: provider,
            child: const ExpertVerificationScreen(),
          ),
        ),
      );

      // Trigger post frame callback
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Verify Tab 1 (Identity & KYC) default view
      expect(find.text('Identity & KYC'), findsOneWidget);
      expect(find.text('Government & Tax Identification'), findsOneWidget);
      expect(find.text('Aadhaar Card'), findsOneWidget);
      expect(find.text('•••• •••• 1098'), findsOneWidget);
      expect(find.text('Permanent Account Number (PAN)'), findsOneWidget);
      expect(find.text('AB•••••4F'), findsOneWidget);

      // 2. Switch to Tab 2 (Certificates)
      await tester.tap(find.text('Certificates'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('AWS Certified Solutions Architect'), findsOneWidget);
      expect(find.text('Amazon Web Services • 2024'), findsOneWidget);

      // 3. Switch to Tab 3 (Honors & Video)
      await tester.tap(find.text('Honors & Video'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Key Honors & Talks (1)'), findsOneWidget);
      expect(find.text('Keynote Speaker at FlutterConf'), findsOneWidget);
      expect(find.text('Speaker'), findsOneWidget);
    });
  });
}
