import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  ApiConstants._();

  static const String _apiBaseUrlDefine = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const String _googleAndroidClientIdDefine = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
  );
  static const String _googleIosClientIdDefine = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const String _googleClientIdDefine = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );
  static const String _googleAndroidRedirectUriDefine = String.fromEnvironment(
    'GOOGLE_ANDROID_REDIRECT_URI',
  );
  static const String _googleIosRedirectUriDefine = String.fromEnvironment(
    'GOOGLE_IOS_REDIRECT_URI',
  );
  static const String _googleRedirectUriDefine = String.fromEnvironment(
    'GOOGLE_REDIRECT_URI',
  );

  static String _readEnv(
    String key, {
    required String defineValue,
    String fallback = '',
  }) {
    final trimmedDefine = defineValue.trim();
    if (trimmedDefine.isNotEmpty) return trimmedDefine;

    if (dotenv.isInitialized) {
      final dotEnvValue = dotenv.maybeGet(key)?.trim();
      if (dotEnvValue != null && dotEnvValue.isNotEmpty) {
        return dotEnvValue;
      }
    }

    return fallback;
  }

  static String get baseUrl => _readEnv(
    'API_BASE_URL',
    defineValue: _apiBaseUrlDefine,
    fallback: 'https://sikera.my.id/api/v1',
  );

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String updateBiodata = '/auth/biodata';
  static const String logout = '/auth/logout';

  // Google OAuth 2.0 API endpoints (Authorization Code + PKCE)
  static const String googleAuthEndpoint =
      'https://accounts.google.com/o/oauth2/v2/auth';
  static const String googleTokenEndpoint =
      'https://oauth2.googleapis.com/token';
  static const String googleRevokeEndpoint =
      'https://oauth2.googleapis.com/revoke';

  // Google Cloud OAuth 2.0 public client config (.env / --dart-define)
  static String get googleAndroidClientId => _readEnv(
    'GOOGLE_ANDROID_CLIENT_ID',
    defineValue: _googleAndroidClientIdDefine,
  );
  static String get googleIosClientId => _readEnv(
    'GOOGLE_IOS_CLIENT_ID',
    defineValue: _googleIosClientIdDefine,
  );
  static String get googleClientId => _readEnv(
    'GOOGLE_CLIENT_ID',
    defineValue: _googleClientIdDefine,
  );
  static String get googleAndroidRedirectUri => _readEnv(
    'GOOGLE_ANDROID_REDIRECT_URI',
    defineValue: _googleAndroidRedirectUriDefine,
  );
  static String get googleIosRedirectUri => _readEnv(
    'GOOGLE_IOS_REDIRECT_URI',
    defineValue: _googleIosRedirectUriDefine,
  );
  static String get googleRedirectUri => _readEnv(
    'GOOGLE_REDIRECT_URI',
    defineValue: _googleRedirectUriDefine,
  );

  // Dashboard
  static const String dashboard = '/dashboard';

  // Modules & Education
  static const String modules = '/modules';
  static String moduleDetail(int id) => '/modules/$id';
  static String moduleBanner(int id) => '/modules/$id/banner';
  static String topic(int moduleId, int topicId) =>
      '/modules/$moduleId/topic/$topicId';
  static String topicVideo(int moduleId, int topicId) =>
      '/modules/$moduleId/topic/$topicId/video';
  static String topicQuiz(int moduleId, int topicId) =>
      '/modules/$moduleId/topic/$topicId/quiz';
  static String topicQuizAttempts(int moduleId, int topicId) =>
      '/modules/$moduleId/topic/$topicId/quiz/attempts';
  static String posttest(int id) => '/modules/$id/posttest';

  // Global Pre-Test (1x di awal sebelum Modul 1)
  static const String globalPretest = '/pretest';
  static const String globalPretestStatus = '/pretest/status';

  // Global Post-Test (terbuka 3 hari setelah semua modul aktif selesai)
  static const String globalPosttest = '/posttest';
  static const String globalPosttestStatus = '/posttest/status';

  // Admin: Dashboard
  static const String adminDashboard = '/admin/dashboard';

  // Admin: Manajemen Pengguna
  static const String adminUsers = '/admin/users';
  static String adminUserItem(int userId) => '/admin/users/$userId';

  // Admin: Manajemen Modul, Subbab PDF, Banner, Kuis, & Video
  static const String adminModules = '/admin/modules';
  static String adminModuleItem(int moduleId) => '/admin/modules/$moduleId';
  static const String adminModulesTemplate = '/admin/modules/template';
  static const String adminModulesImport = '/admin/modules/import';
  static const String adminModulesPreviewBanner =
      '/admin/modules/preview-banner';
  static String adminModuleBanner(int moduleId) =>
      '/admin/modules/$moduleId/banner';
  static String adminModuleTopics(int moduleId) =>
      '/admin/modules/$moduleId/topics';
  static String adminTopicsReorder(int moduleId) =>
      '/admin/modules/$moduleId/topics/reorder';
  static String adminModuleTopicItem(int moduleId, int topicId) =>
      '/admin/modules/$moduleId/topic/$topicId';
  static String adminTopicQuiz(int moduleId, int topicId) =>
      '/admin/modules/$moduleId/topic/$topicId/quiz';
  static String adminTopicVideo(int moduleId, int topicId) =>
      '/admin/modules/$moduleId/topic/$topicId/video';

  // Admin: Bank Soal Pre-Test & Post-Test Umum
  static const String adminPretests = '/admin/pretest-questions';
  static String adminPretestItem(int questionId) =>
      '/admin/pretest-questions/$questionId';
  static const String adminPretestTemplate =
      '/admin/pretest-questions/template';
  static const String adminPretestImport = '/admin/pretest-questions/import';
  static const String adminPretestsLegacy = '/admin/pretest';
  static String adminPretestItemLegacy(int questionId) =>
      '/admin/pretest/$questionId';

  static const String adminPosttests = '/admin/posttest-questions';
  static String adminPosttestItem(int questionId) =>
      '/admin/posttest-questions/$questionId';
  static const String adminPosttestTemplate =
      '/admin/posttest-questions/template';
  static const String adminPosttestImport = '/admin/posttest-questions/import';
  static const String adminPosttestsLegacy = '/admin/posttest';
  static String adminPosttestItemLegacy(int questionId) =>
      '/admin/posttest/$questionId';

  // Admin: Poster Visual Kaspro
  static const String adminPosters = '/admin/posters';
  static String adminPosterItem(int posterId) => '/admin/posters/$posterId';

  // Admin: Analisis & Lembar Jawaban Evaluasi
  static const String adminEvaluations = '/admin/evaluations';
  static String adminEvaluationDetail(int evaluationId) =>
      '/admin/evaluations/$evaluationId';
  static const String adminEvaluationsExport = '/admin/evaluations/export';

  // Admin: Google Sheets & Log Sinkronisasi
  static const String adminSheets = '/admin/sheets';

  // Admin: Rating Aplikasi
  static const String adminRatings = '/admin/ratings';
  static String adminRatingItem(int ratingId) => '/admin/ratings/$ratingId';

  // Admin: Direktori Layanan (Hotlines) & Endpoint Publik
  static const String adminHotlines = '/admin/hotlines';
  static String adminHotlineItem(int hotlineId) => '/admin/hotlines/$hotlineId';
  static const String hotlines = '/hotlines';

  // Selfcare
  static const String selfcareSummary = '/selfcare/summary';
  static const String period = '/selfcare/period';
  static const String periodHistory = '/selfcare/period/history';
  static const String periodPrediction = '/selfcare/period/prediction';
  static const String periodCalculate = '/selfcare/period/calculate';
  static const String periodWaliddCalculate =
      '/selfcare/period/walidd/calculate';
  static const String periodPbacCalculate = '/selfcare/period/pbac/calculate';
  static const String bmi = '/selfcare/bmi';
  static const String bmiHistory = '/selfcare/bmi/history';
  static const String bloodGuide = '/selfcare/guides/blood';
  static const String hygieneGuide = '/selfcare/guides/hygiene';

  // Posters
  static const String posters = '/posters';
  static String posterDownload(int id) => '/posters/$id/download';
  static String posterShare(int id) => '/posters/$id/share';

  // Cases & Forum
  static const String cases = '/cases';
  static String caseDetail(int id) => '/cases/$id';
  static const String forum = '/forum';
  static String forumDetail(int id) => '/forum/$id';
  static String forumReply(int id) => '/forum/$id/reply';

  // Gamification
  static const String trivia = '/gamification/trivia';
  static const String mythFact = '/gamification/myth-fact';

  // Rating / Feedback
  static const String rating = '/rating';
}
