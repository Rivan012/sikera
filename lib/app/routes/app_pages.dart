// ignore_for_file: constant_identifier_names

import 'package:get/get.dart';

import '../modules/admin/admin_binding.dart';
import '../modules/admin/admin_dashboard_page.dart';
import '../modules/admin/admin_evaluation_detail_page.dart';
import '../modules/admin/admin_evaluations_page.dart';
import '../modules/admin/admin_hotlines_page.dart';
import '../modules/admin/admin_module_detail_page.dart';
import '../modules/admin/admin_modules_page.dart';
import '../modules/admin/admin_posters_page.dart';
import '../modules/admin/admin_posttest_page.dart';
import '../modules/admin/admin_pretest_page.dart';
import '../modules/admin/admin_question_form_page.dart';
import '../modules/admin/admin_ratings_page.dart';
import '../modules/admin/admin_sheets_page.dart';
import '../modules/admin/admin_topic_quiz_form_page.dart';
import '../modules/admin/admin_topic_quiz_page.dart';
import '../modules/admin/admin_users_page.dart';
import '../modules/auth/login/login_binding.dart';
import '../modules/auth/login/login_page.dart';
import '../modules/auth/register/register_binding.dart';
import '../modules/auth/register/register_page.dart';
import '../modules/cases/case_detail_page.dart';
import '../modules/cases/case_list_page.dart';
import '../modules/cases/cases_binding.dart';
import '../modules/education/education_binding.dart';
import '../modules/education/module_detail_page.dart';
import '../modules/education/module_list_page.dart';
import '../modules/education/posttest_page.dart';
import '../modules/education/pretest_page.dart';
import '../modules/education/result_page.dart';
import '../modules/education/topic_page.dart';
import '../modules/forum/forum_binding.dart';
import '../modules/forum/forum_create_page.dart';
import '../modules/forum/forum_detail_page.dart';
import '../modules/forum/forum_list_page.dart';
import '../modules/main_nav/main_nav_binding.dart';
import '../modules/main_nav/main_nav_page.dart';
import '../modules/posters/poster_detail_page.dart';
import '../modules/posters/poster_list_page.dart';
import '../modules/posters/posters_binding.dart';
import '../modules/profile/edit_profile_page.dart';
import '../modules/profile/profile_binding.dart';
import '../modules/splash/splash_page.dart';
import '../modules/onboarding/onboarding_controller.dart';
import '../modules/onboarding/onboarding_page.dart';
import '../modules/legal/legal_guard.dart';
import '../modules/legal/terms_of_service_page.dart';
import '../modules/legal/privacy_policy_page.dart';
import '../modules/legal/terms_privacy_consent_page.dart';
import '../modules/selfcare/blood_guide_page.dart';
import '../modules/selfcare/bmi_page.dart';
import '../modules/selfcare/hygiene_guide_page.dart';
import '../modules/selfcare/period_page.dart';
import '../modules/selfcare/selfcare_binding.dart';
import '../modules/selfcare/selfcare_tab.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.SPLASH;

  static final routes = [
    GetPage(
      name: _Paths.TERMS_OF_SERVICE,
      page: () => const TermsOfServicePage(),
    ),
    GetPage(name: _Paths.PRIVACY_POLICY, page: () => const PrivacyPolicyPage()),
    GetPage(
      name: _Paths.TERMS_PRIVACY_CONSENT,
      page: () => const TermsPrivacyConsentPage(),
      middlewares: [LegalGuard(consentPage: true)],
    ),
    GetPage(
      name: _Paths.ONBOARDING,
      page: () => const OnboardingPage(),
      binding: BindingsBuilder(() => Get.lazyPut(() => OnboardingController())),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(name: _Paths.SPLASH, page: () => const SplashPage()),
    GetPage(
      name: _Paths.HOME,
      middlewares: [LegalGuard()],
      page: () => const MainNavPage(),
      binding: MainNavBinding(),
    ),
    GetPage(
      name: _Paths.LOGIN,
      page: () => const LoginPage(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: _Paths.REGISTER,
      page: () => const RegisterPage(),
      binding: RegisterBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_MODULE_LIST,
      page: () => const ModuleListPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_MODULE_DETAIL,
      page: () => const ModuleDetailPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_PRETEST,
      page: () => const PretestPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_TOPIC,
      page: () => const TopicPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_POSTTEST,
      page: () => const PosttestPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.EDUCATION_RESULT,
      page: () => const ResultPage(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: _Paths.SELFCARE,
      page: () => const SelfcareTab(),
      binding: SelfcareBinding(),
    ),
    GetPage(
      name: _Paths.SELFCARE_PERIOD,
      page: () => const PeriodPage(),
      binding: SelfcareBinding(),
    ),
    GetPage(
      name: _Paths.SELFCARE_BMI,
      page: () => const BmiPage(),
      binding: SelfcareBinding(),
    ),
    GetPage(
      name: _Paths.SELFCARE_BLOOD_GUIDE,
      page: () => const BloodGuidePage(),
      binding: SelfcareBinding(),
    ),
    GetPage(
      name: _Paths.SELFCARE_HYGIENE_GUIDE,
      page: () => const HygieneGuidePage(),
      binding: SelfcareBinding(),
    ),
    GetPage(
      name: _Paths.POSTERS,
      page: () => const PosterListPage(),
      binding: PostersBinding(),
    ),
    GetPage(
      name: _Paths.POSTER_DETAIL,
      page: () => const PosterDetailPage(),
      binding: PostersBinding(),
    ),
    GetPage(
      name: _Paths.CASES,
      page: () => const CaseListPage(),
      binding: CasesBinding(),
    ),
    GetPage(
      name: _Paths.CASE_DETAIL,
      page: () => const CaseDetailPage(),
      binding: CasesBinding(),
    ),
    GetPage(
      name: _Paths.FORUM,
      page: () => const ForumListPage(),
      binding: ForumBinding(),
    ),
    GetPage(
      name: _Paths.FORUM_DETAIL,
      page: () => const ForumDetailPage(),
      binding: ForumBinding(),
    ),
    GetPage(
      name: _Paths.FORUM_CREATE,
      page: () => const ForumCreatePage(),
      binding: ForumBinding(),
    ),
    GetPage(
      name: _Paths.PROFILE_EDIT,
      page: () => const EditProfilePage(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_DASHBOARD,
      page: () => const AdminDashboardPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_USERS,
      page: () => const AdminUsersPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_MODULES,
      page: () => const AdminModulesPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_MODULE_DETAIL,
      page: () => const AdminModuleDetailPage(),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_PRETEST,
      page: () => const AdminPretestPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_POSTTEST,
      page: () => const AdminPosttestPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_QUESTION_FORM,
      page: () => const AdminQuestionFormPage(),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_TOPIC_QUIZ,
      page: () => const AdminTopicQuizPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_TOPIC_QUIZ_FORM,
      page: () => const AdminTopicQuizFormPage(),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_POSTERS,
      page: () => const AdminPostersPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_EVALUATIONS,
      page: () => const AdminEvaluationsPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_EVALUATION_DETAIL,
      page: () => const AdminEvaluationDetailPage(),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_SHEETS,
      page: () => const AdminSheetsPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_RATINGS,
      page: () => const AdminRatingsPage(standalone: true),
      binding: AdminBinding(),
    ),
    GetPage(
      name: _Paths.ADMIN_HOTLINES,
      page: () => const AdminHotlinesPage(standalone: true),
      binding: AdminBinding(),
    ),
  ];
}
