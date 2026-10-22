import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;

class ApiConstants {
  // May be overridden for another OAuth application at build time.
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue:
        '135959347706-qrgrfsq07l9s67lsc8jteuv9huufn5p6.apps.googleusercontent.com',
  );

  static const String _baseUrlFromEnv = String.fromEnvironment('API_BASE_URL');

  static const String _iosFirebaseApiKey = String.fromEnvironment(
    'FIREBASE_IOS_API_KEY',
  );
  static const String _legacyWebFirebaseApiKey = String.fromEnvironment(
    '135959347706-qrgrfsq07l9s67lsc8jteuv9huufn5p6.apps.googleusercontent.com',
  );

  static void logDartDefines() {
    if (!kDebugMode) return;

    debugPrint('--- Dart defines ---');
    debugPrint('API_BASE_URL=${_display(_baseUrlFromEnv)}');
    debugPrint('GOOGLE_CLIENT_ID=${_display(googleClientId)}');
    debugPrint('FIREBASE_IOS_API_KEY=${_redact(_iosFirebaseApiKey)}');
    debugPrint(
      'legacy Firebase web API-key define=${_redact(_legacyWebFirebaseApiKey)}',
    );
    debugPrint('--------------------');
  }

  static String _display(String value) => value.isEmpty ? '<not set>' : value;

  static String _redact(String value) {
    if (value.isEmpty) return '<not set>';
    if (value.length <= 8) return '<configured>';
    return '${value.substring(0, 4)}...${value.substring(value.length - 4)}';
  }

  static const bool useAndroidEmulatorHost = false;

  static String get baseUrl {
    if (_baseUrlFromEnv.trim().isNotEmpty) {
      return _baseUrlFromEnv.trim();
    }

    if (kDebugMode) {
      if (kIsWeb) {
        return 'http://localhost:5000/v1';
      }
      if (Platform.isAndroid) {
        if (useAndroidEmulatorHost) {
          return 'http://10.243.234.246:5000/v1';
        }

        return 'http://10.243.234.246:5000/v1';
      }
      if (Platform.isIOS) {
        return 'http://localhost:5000/v1';
      }
    }
    return 'https://api.expertmentor.in/v1';
  }

  static String get registerUrl => '$baseUrl/auth/register';
  static String get loginUrl => '$baseUrl/auth/login';
  static String get forgotPasswordUrl => '$baseUrl/auth/forgot-password';
  static String get verifyOtpUrl => '$baseUrl/auth/verify-otp';
  static String get resetPasswordUrl => '$baseUrl/auth/reset-password';
  static String get changePasswordUrl => '$baseUrl/auth/change-password';
  static String get googleLoginUrl => '$baseUrl/auth/google';
  static String get logoutUrl => '$baseUrl/auth/logout';
  static String get expertsUrl => '$baseUrl/experts';
  static String get generateRoadmapUrl => '$baseUrl/roadmap/generate';
  static String get myRoadmapUrl => '$baseUrl/roadmap/my-roadmap';
  static String getPhaseDetailUrl(int phaseId) =>
      '$baseUrl/roadmap/phase/$phaseId';
  static String getCompletePhaseUrl(int phaseId) =>
      '$baseUrl/roadmap/phase/$phaseId';
  static String get createBookingUrl => '$baseUrl/bookings';
  static String get myBookingsUrl => '$baseUrl/bookings';
  static String get sessionHistoryUrl => '$baseUrl/bookings/session-history';
  static String get verifyPaymentUrl => '$baseUrl/payments/verify';
  static String get createOrderUrl => '$baseUrl/payments/create-order';
  static String get paymentHistoryUrl => '$baseUrl/payments/history';
  static String cancelBookingUrl(int id) => '$baseUrl/bookings/$id/cancel';
  static String acceptBookingUrl(int id) => '$baseUrl/bookings/$id/accept';
  static String rejectBookingUrl(int id) => '$baseUrl/bookings/$id/reject';
  static String get communityPostsUrl => '$baseUrl/community/posts';
  static String get communityTagsUrl => '$baseUrl/community/tags';
  static String getPostAnswersUrl(int id) =>
      '$baseUrl/community/posts/$id/answers';
  static String getLikePostUrl(int id) => '$baseUrl/community/posts/$id/like';
  static String getPostDetailUrl(int id) => '$baseUrl/community/posts/$id';

  // Notifications & Likes
  static String get notificationsUrl => '$baseUrl/notifications';
  static String get readAllNotificationsUrl =>
      '$baseUrl/notifications/read-all';
  static String getLikeAnswerUrl(int id) =>
      '$baseUrl/community/answers/$id/like';
  static String getLikeReviewUrl(int id) => '$baseUrl/experts/reviews/$id/like';
  static String get myReviewsUrl => '$baseUrl/experts/my-reviews';
  static String submitReviewUrl(int expertId) =>
      '$baseUrl/experts/$expertId/reviews';

  // Chat APIs
  static String get socketUrl => baseUrl.replaceAll('/v1', '');
  static String get conversationsUrl => '$baseUrl/conversations';
  static String conversationWithUserUrl(dynamic userId) =>
      '$baseUrl/conversations/with/$userId';
  static String conversationMessagesUrl(dynamic id) =>
      '$baseUrl/conversations/$id/messages';
  static String markConversationReadUrl(dynamic id) =>
      '$baseUrl/conversations/$id/read';
  static String get sendMessageUrl => '$baseUrl/messages';

  // Expert Side Endpoints
  static String get expertDashboardUrl => '$baseUrl/experts/dashboard';
  static String get expertAnalyticsUrl => '$baseUrl/experts/analytics';
  static String get expertTodaySessionsUrl => '$baseUrl/experts/today-sessions';
  static String get expertProfileUrl => '$baseUrl/experts/profile';
  static String get expertSkillsUrl => '$baseUrl/experts/skills';
  static String get expertServicesUrl => '$baseUrl/experts/services';
  static String expertServiceItemUrl(String id) =>
      '$baseUrl/experts/services/$id';
  static String expertServiceToggleUrl(String id) =>
      '$baseUrl/experts/services/$id/toggle';
  static String expertPublicServicesUrl(dynamic expertId) =>
      '$baseUrl/experts/$expertId/services';
  static String get expertEarningsUrl => '$baseUrl/experts/earnings';
  static String get expertPayoutMethodsUrl => '$baseUrl/experts/payout-methods';
  static String expertPayoutMethodItemUrl(String id) =>
      '$baseUrl/experts/payout-methods/$id';
  static String expertPayoutMethodDefaultUrl(String id) =>
      '$baseUrl/experts/payout-methods/$id/default';
  static String get expertWithdrawUrl => '$baseUrl/experts/withdraw';
  static String get expertWithdrawalsHistoryUrl =>
      '$baseUrl/experts/withdrawals';
  static String expertWithdrawalReceiptUrl(String id) =>
      '$baseUrl/experts/withdrawals/$id/receipt';
  static String get expertLearnersUrl => '$baseUrl/experts/learners';
  static String expertLearnerProgressUrl(dynamic id) =>
      '$baseUrl/experts/learners/$id/progress';
  static String expertLearnerNoteUrl(dynamic id) =>
      '$baseUrl/experts/learners/$id/note';
  static String get expertResourcesUrl => '$baseUrl/experts/resources';
  static String expertResourceByIdUrl(dynamic id) =>
      '$baseUrl/experts/resources/$id';
  static String get expertResourceUploadUrl =>
      '$baseUrl/experts/resources/upload';
  static String expertResourceDownloadUrl(dynamic id) =>
      '$baseUrl/experts/resources/$id/download';
  static String bookingResourcesUrl(dynamic bookingId) =>
      '$baseUrl/bookings/$bookingId/resources';
  static String bookingSessionNotesUrl(dynamic id) =>
      '$baseUrl/bookings/$id/notes';
  static String get expertVerificationUrl => '$baseUrl/experts/verification';
  static String get expertVerificationUploadUrl =>
      '$baseUrl/experts/verification/upload';
  static String get expertCertificateUploadUrl =>
      '$baseUrl/experts/verification/certificate';
  static String expertCertificateItemUrl(dynamic id) =>
      '$baseUrl/experts/verification/certificate/$id';
  static String get expertAchievementUrl =>
      '$baseUrl/experts/verification/achievement';
  static String expertAchievementItemUrl(dynamic id) =>
      '$baseUrl/experts/verification/achievement/$id';
  static String get expertMilestoneSubmitUrl =>
      '$baseUrl/experts/verification/milestone';
  static String get expertIdentityUploadUrl =>
      '$baseUrl/experts/verification/identity';
  static String get expertPanUploadUrl =>
      '$baseUrl/experts/verification/pan';
  static String expertReplyReviewUrl(dynamic id) =>
      '$baseUrl/experts/reviews/$id/reply';
  static String get expertMyAvailabilityUrl =>
      '$baseUrl/experts/availability';
  static String get expertVacationModeUrl =>
      '$baseUrl/experts/availability/vacation-mode';
  static String get expertBlockDateUrl =>
      '$baseUrl/experts/availability/block-date';
  static String expertUnblockDateUrl(String date) =>
      '$baseUrl/experts/availability/block-date/$date';
  static String expertAvailabilityUrl(dynamic expertId) =>
      '$baseUrl/experts/$expertId/availability';
  static String completeBookingUrl(dynamic id) =>
      '$baseUrl/bookings/$id/complete';
  static String meetingLinkUrl(dynamic id) =>
      '$baseUrl/bookings/$id/meeting-link';
  static String get callsConfigUrl => '$baseUrl/calls/config';
  static String bookingCallAccessUrl(dynamic bookingId) =>
      '$baseUrl/calls/booking/$bookingId/access';
  static String get activeCallUrl => '$baseUrl/calls/active';

  /// Resolves either an absolute CDN URL (e.g. Cloudinary) or a relative backend path.
  static String resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final origin = baseUrl.replaceFirst(RegExp(r'/v1/?$'), '');
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$origin$normalizedPath';
  }
}
