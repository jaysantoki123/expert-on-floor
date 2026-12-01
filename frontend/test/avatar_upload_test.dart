import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/exceptions/app_exceptions.dart';
import 'package:flutter_application_1/models/user_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/screens/expert/expert_profile_screen.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/utils/api_constants.dart';

class _FakeAuthService extends AuthService {
  String nextUploadedUrl =
      'https://res.cloudinary.com/demo/image/upload/v1700000000/expert_on_floor/avatars/user_1.jpg';
  bool shouldFailUpload = false;
  UserModel? lastCachedUser;

  @override
  Future<String> uploadAvatar(File imageFile) async {
    if (shouldFailUpload) {
      throw UnknownException('Cloudinary upload failed');
    }
    return nextUploadedUrl;
  }

  @override
  Future<void> cacheUser(UserModel user) async {
    lastCachedUser = user;
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    required String phone,
    String? avatar,
  }) async {
    return UserModel(
      id: '1',
      name: name,
      email: 'expert@example.com',
      phone: phone,
      role: UserRole.expert,
      profileImage: avatar,
    );
  }
}

void main() {
  group('Profile image & Cloudinary upload verification', () {
    test('ApiConstants.resolveMediaUrl handles Cloudinary and legacy paths', () {
      expect(ApiConstants.resolveMediaUrl(null), '');
      expect(ApiConstants.resolveMediaUrl('  '), '');

      const cloudinaryUrl =
          'https://res.cloudinary.com/mycloud/image/upload/v123/expert_on_floor/avatars/u1.png';
      expect(ApiConstants.resolveMediaUrl(cloudinaryUrl), cloudinaryUrl);

      final origin = ApiConstants.baseUrl.replaceFirst(RegExp(r'/v1/?$'), '');
      expect(
        ApiConstants.resolveMediaUrl('/uploads/profiles/a.jpg'),
        '$origin/uploads/profiles/a.jpg',
      );
      expect(
        ApiConstants.resolveMediaUrl('uploads/profiles/a.jpg'),
        '$origin/uploads/profiles/a.jpg',
      );
    });

    test('UserModel.fromJson reads profileImage, profile_image, and avatar', () {
      final fromCamel = UserModel.fromJson({
        'id': 1,
        'name': 'Alex',
        'email': 'a@b.com',
        'role': 'expert',
        'profileImage': 'https://res.cloudinary.com/demo/a.jpg',
      });
      expect(fromCamel.profileImage, 'https://res.cloudinary.com/demo/a.jpg');

      final fromSnake = UserModel.fromJson({
        'id': 2,
        'name': 'Sam',
        'email': 's@b.com',
        'role': 'learner',
        'profile_image': 'https://res.cloudinary.com/demo/b.png',
      });
      expect(fromSnake.profileImage, 'https://res.cloudinary.com/demo/b.png');

      final fromAvatar = UserModel.fromJson({
        'id': 3,
        'name': 'Pat',
        'email': 'p@b.com',
        'role': 'learner',
        'avatar': 'https://res.cloudinary.com/demo/c.webp',
      });
      expect(fromAvatar.profileImage, 'https://res.cloudinary.com/demo/c.webp');
    });

    test('AuthProvider.uploadAvatar syncs user profileImage and caches user', () async {
      final fakeService = _FakeAuthService();
      final provider = AuthProvider(authService: fakeService);
      provider.setUserForTest(
        UserModel(
          id: '1',
          name: 'Dr. Test',
          email: 'expert@example.com',
          phone: '9876543210',
          role: UserRole.expert,
          profileImage: null,
        ),
      );

      final uploaded = await provider.uploadAvatar(File('dummy_avatar.jpg'));

      expect(uploaded, fakeService.nextUploadedUrl);
      expect(provider.user?.profileImage, fakeService.nextUploadedUrl);
      expect(fakeService.lastCachedUser?.profileImage, fakeService.nextUploadedUrl);
      expect(provider.error, isNull);
      expect(provider.isLoading, isFalse);
    });

    test('AuthProvider.uploadAvatar exposes clean error when upload fails', () async {
      final fakeService = _FakeAuthService()..shouldFailUpload = true;
      final provider = AuthProvider(authService: fakeService);
      provider.setUserForTest(
        UserModel(
          id: '1',
          name: 'Dr. Test',
          email: 'expert@example.com',
          role: UserRole.expert,
        ),
      );

      final uploaded = await provider.uploadAvatar(File('dummy_avatar.jpg'));

      expect(uploaded, isNull);
      expect(provider.error, 'Cloudinary upload failed');
      expect(provider.isLoading, isFalse);
    });

    testWidgets('ExpertProfileScreen exposes Edit Profile sheet with Change Photo action', (
      WidgetTester tester,
    ) async {
      final fakeService = _FakeAuthService();
      final provider = AuthProvider(authService: fakeService);
      provider.setUserForTest(
        UserModel(
          id: '1',
          name: 'Dr. Expert',
          email: 'expert@example.com',
          phone: '9876543210',
          role: UserRole.expert,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: ExpertProfileScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));

      await tester.tap(find.byIcon(Icons.edit_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsWidgets);
      expect(find.text('Change Photo'), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
    });
  });
}
