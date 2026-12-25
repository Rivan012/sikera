import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/admin_assessment_model.dart';
import 'package:sikera/app/data/models/dashboard_model.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/admin/admin_assessment_controller.dart';
import 'package:sikera/app/modules/admin/admin_posttest_page.dart';
import 'package:sikera/app/modules/admin/admin_pretest_page.dart';
import 'package:sikera/app/modules/admin/admin_question_form_page.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/education_tab.dart';
import 'package:sikera/app/modules/education/module_detail_page.dart';
import 'package:sikera/app/modules/education/posttest_page.dart';
import 'package:sikera/app/modules/education/pretest_page.dart';
import 'package:sikera/app/modules/education/topic_page.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';
import 'package:sikera/app/modules/main_nav/main_nav_page.dart';
import 'package:sikera/app/modules/profile/profile_controller.dart';
import 'package:sikera/app/modules/profile/profile_tab.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _FakeEducationController extends EducationController {
  int? fetchedPretestModuleId;
  int pretestFetches = 0;
  int? fetchedDetailModuleId;
  bool fetchedGlobalPosttest = false;
  bool submittedGlobalPosttest = false;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchModules({bool forceRefresh = false}) async {}

  @override
  Future<void> fetchModuleDetail(int id) async {
    fetchedDetailModuleId = id;
  }

  @override
  Future<void> fetchPretest([int? moduleId]) async {
    pretestFetches++;
    fetchedPretestModuleId = moduleId;
  }

  @override
  Future<void> fetchGlobalPosttest() async {
    fetchedGlobalPosttest = true;
  }

  @override
  Future<void> submitGlobalPosttest() async {
    submittedGlobalPosttest = true;
  }

  @override
  Future<void> refreshAllProgress([int? moduleId]) async {}
}

class _FakeAdminController extends AdminAssessmentController {
  int pretestLoads = 0;
  int posttestLoads = 0;
  bool shouldSaveSucceed = true;
  int? savedModuleId;
  AssessmentKind? savedKind;
  String? savedAnswerFormat;
  String? savedText;
  String? savedCorrectAnswer;
  int? deletedId;

  @override
  Future<void> loadPretestTab({bool forceRefresh = false}) async {
    pretestLoads++;
  }

  @override
  Future<void> fetchModules({bool forceRefresh = false}) async {}

  @override
  Future<void> fetchPretestQuestions({
    int? moduleId,
    bool forceRefresh = false,
  }) async {
    pretestLoads++;
  }

  @override
  Future<void> fetchPosttestQuestions({bool forceRefresh = false}) async {
    posttestLoads++;
  }

  @override
  Future<bool> saveQuestion({
    required AssessmentKind kind,
    int? moduleId,
    int? editingId,
    String answerFormat = 'multiple_choice',
    required String questionText,
    required List<QuestionOption> options,
    required String correctAnswer,
    String? explanation,
  }) async {
    savedKind = kind;
    savedModuleId = moduleId;
    savedAnswerFormat = answerFormat;
    savedText = questionText;
    savedCorrectAnswer = correctAnswer;
    if (!shouldSaveSucceed) {
      formErrorMessage.value = 'Server menolak penyimpanan soal.';
      return false;
    }
    return true;
  }

  @override
  Future<bool> deleteQuestion(AdminQuestionModel question) async {
    deletedId = question.id;
    if (question.kind == AssessmentKind.pretest) {
      pretestQuestions.removeWhere((q) => q.id == question.id);
    } else {
      posttestQuestions.removeWhere((q) => q.id == question.id);
    }
    return true;
  }
}

class _FakeHomeController extends HomeController {
  @override
  // ignore: must_call_super
  void onInit() => isLoading.value = false;

  @override
  Future<void> fetchDashboard({bool forceRefresh = false}) async {}
}

class _FakeProfileController extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool forceRefresh = false}) async {}
}

class _FakeNavController extends MainNavController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void changeTab(int index) {
    currentIndex.value = index.clamp(0, tabCount - 1);
  }
}

AdminQuestionModel _adminQuestion({
  required int id,
  required AssessmentKind kind,
  int? moduleId,
  String text = 'Pertanyaan kesehatan reproduksi mahasiswa?',
  String correct = 'B',
}) {
  return AdminQuestionModel(
    id: id,
    moduleId: moduleId,
    kind: kind,
    questionText: text,
    correctAnswer: correct,
    options: [
      QuestionOption(label: 'A', text: 'Jawaban A'),
      QuestionOption(label: 'B', text: 'Jawaban B yang benar'),
      QuestionOption(label: 'C', text: 'Jawaban C'),
      QuestionOption(label: 'D', text: 'Jawaban D'),
    ],
  );
}

List<DashboardModuleModel> _sampleModules({bool allCompleted = false}) {
  return [
    DashboardModuleModel(
      id: 1,
      moduleNumber: 1,
      title: 'Anatomi dan Higienitas Reproduksi',
      totalTopics: 4,
      completedTopics: allCompleted ? 4 : 2,
      progressPercentage: allCompleted ? 100 : 50,
      hasPretest: true,
      hasPosttest: false,
    ),
    DashboardModuleModel(
      id: 2,
      moduleNumber: 2,
      title: 'Pubertas dan Perubahan Tubuh',
      totalTopics: 4,
      completedTopics: allCompleted ? 4 : 0,
      progressPercentage: allCompleted ? 100 : 0,
      hasPretest: allCompleted,
      hasPosttest: false,
    ),
  ];
}

void main() {
  group('Model unit tests: UserModel role & GlobalPosttestStatus 3-day rule', () {
    test('UserModel detects admin and non-admin roles', () {
      expect(UserModel.fromJson({'id': 1, 'name': 'Admin', 'role': 'admin'}).isAdmin, isTrue);
      expect(UserModel.fromJson({'id': 2, 'name': 'Super', 'role': 'super_admin'}).isAdmin, isTrue);
      expect(UserModel.fromJson({'id': 3, 'name': 'Flag', 'is_admin': true}).isAdmin, isTrue);
      expect(UserModel.fromJson({'id': 4, 'name': 'Mhs', 'role': 'student'}).isAdmin, isFalse);
      expect(UserModel.fromJson({'id': 5, 'name': 'Default'}).isAdmin, isFalse);
    });

    test('GlobalPosttestStatus enforces 3-day waiting window after all modules done', () {
      final completedAt = DateTime(2026, 11, 20, 10, 0);
      final incomplete = GlobalPosttestStatus(
        totalModules: 4,
        completedModules: 3,
        allModulesCompleted: false,
      );
      expect(
        incomplete.availabilityAt(completedAt),
        PosttestAvailability.lockedIncompleteModules,
      );

      final waiting = GlobalPosttestStatus(
        totalModules: 4,
        completedModules: 4,
        allModulesCompleted: true,
        allModulesCompletedAt: completedAt,
      );
      expect(
        waiting.availabilityAt(completedAt.add(const Duration(days: 2, hours: 23))),
        PosttestAvailability.waitingCooldown,
      );
      expect(
        waiting.formatRemaining(completedAt.add(const Duration(days: 2, hours: 23))),
        '1 jam lagi',
      );
      expect(
        waiting.availabilityAt(completedAt.add(const Duration(days: 3))),
        PosttestAvailability.available,
      );

      final done = waiting.copyWith(hasCompletedPosttest: true, posttestScore: 95);
      expect(done.availabilityAt(completedAt), PosttestAvailability.completed);
    });

    test('AdminQuestionModel parses flat and nested options and serializes payload', () {
      final parsed = AdminQuestionModel.fromJson(
        {
          'id': 12,
          'module_target': null,
          'answer_format': 'multiple_choice',
          'question_text': 'Contoh soal',
          'option_a': 'Satu',
          'option_b': 'Dua',
          'answer_key': 'b',
        },
        defaultKind: AssessmentKind.pretest,
      );
      expect(parsed.options.length, 2);
      expect(parsed.correctAnswer, 'B');
      expect(parsed.moduleId, isNull);
      expect(parsed.toPayload().containsKey('module_id'), isFalse);
      expect(parsed.toPayload()['type'], 'pretest');
      expect(parsed.toPayload()['answer_format'], 'multiple_choice');
      expect(parsed.toPayload()['correct_answer'], 'B');

      final likert = AdminQuestionModel.fromJson(
        {
          'id': 15,
          'answer_format': 'likert',
          'question_text': 'Saya memahami higienitas reproduksi.',
        },
        defaultKind: AssessmentKind.pretest,
      );
      expect(likert.answerFormat, 'likert');
      expect(likert.options.length, 5);
    });

    test('Sequential module locking: Pre-Test 1x unlocks Modul 1, locks Modul 2+, ignores empty modules', () {
      final rawModules = [
        DashboardModuleModel(
          id: 1,
          moduleNumber: 1,
          title: 'Modul 1',
          totalTopics: 3,
          completedTopics: 0,
          progressPercentage: 0,
          hasPretest: false,
          hasPosttest: false,
        ),
        DashboardModuleModel(
          id: 2,
          moduleNumber: 2,
          title: 'Modul Kosong',
          totalTopics: 0,
          completedTopics: 0,
          progressPercentage: 0,
          hasPretest: false,
          hasPosttest: false,
        ),
        DashboardModuleModel(
          id: 3,
          moduleNumber: 3,
          title: 'Modul 3',
          totalTopics: 2,
          completedTopics: 0,
          progressPercentage: 0,
          hasPretest: false,
          hasPosttest: false,
        ),
      ];

      // Before 1x Pre-Test: all modules locked with pretest_required.
      final beforePretest = DashboardModuleModel.resolveSequentialLocks(
        rawModules,
        pretestStatus: const GlobalPretestStatus(hasCompletedPretest: false),
      );
      expect(beforePretest[0].isLockedForPretest, isTrue);
      expect(beforePretest[2].isLockedForPretest, isTrue);

      // After 1x Pre-Test (Modul 1 incomplete): Modul 1 unlocked, Modul 3 locked waiting for Modul 1.
      final afterPretest = DashboardModuleModel.resolveSequentialLocks(
        rawModules,
        pretestStatus: const GlobalPretestStatus(
          state: 'completed',
          hasCompletedPretest: true,
          score: 80,
        ),
      );
      expect(afterPretest[0].isLocked, isFalse);
      expect(afterPretest[2].isLockedForPreviousModule, isTrue);
      expect(afterPretest[2].requiredModuleNumber, 1);

      // After Modul 1 completed: empty Modul 2 does NOT block Modul 3.
      final mod1Done = [
        rawModules[0].copyWith(completedTopics: 3, progressPercentage: 100),
        rawModules[1],
        rawModules[2],
      ];
      final afterMod1 = DashboardModuleModel.resolveSequentialLocks(
        mod1Done,
        pretestStatus: const GlobalPretestStatus(
          state: 'completed',
          hasCompletedPretest: true,
        ),
      );
      expect(afterMod1[0].isLocked, isFalse);
      expect(afterMod1[2].isLocked, isFalse);
    });
  });

  group('Student flow: Pre-Test gate before material & 3-day Global Post-Test', () {
    late _FakeEducationController edu;

    setUp(() {
      Get.testMode = true;
      edu = _FakeEducationController();
      Get.put<EducationController>(edu);
    });

    tearDown(Get.reset);

    testWidgets('ModuleDetailPage gates materials behind 1x Pre-Test when Pre-Test not completed', (
      tester,
    ) async {
      edu.currentModule.value = ModuleDetailModel(
        id: 1,
        moduleNumber: 1,
        title: 'Anatomi dan Higienitas Reproduksi',
        description: 'Pelajari organ reproduksi dan cara menjaganya.',
        isLocked: true,
        lockReason: ModuleLockReason.pretestRequired,
        hasPretest: false,
        hasPosttest: false,
        topics: [
          TopicModel(id: 10, topicCode: '1.1', title: 'Submateri Rahasia', isLocked: true),
        ],
      );

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final dark in [false, true]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const ModuleDetailPage(),
            getPages: [
              GetPage(
                name: Routes.EDUCATION_PRETEST,
                page: () => const Scaffold(body: Text('Halaman Pre-Test')),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('pretest-gate-view')), findsOneWidget);
        expect(find.text('Pre-Test Awal Sebelum Belajar'), findsOneWidget);
        expect(find.text('Submateri Rahasia'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      final startBtn = find.byKey(const ValueKey('pretest-gate-start-btn'));
      expect(tester.getSize(startBtn).height, greaterThanOrEqualTo(48));
      await tester.ensureVisible(startBtn);
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();
      expect(edu.pretestFetches, 1);
      expect(Get.currentRoute, Routes.EDUCATION_PRETEST);
    });

    testWidgets('Module 2+ locks when previous module incomplete and unlocks navigation to required module', (
      tester,
    ) async {
      edu.pretestStatus.value = const GlobalPretestStatus(
        state: 'completed',
        hasCompletedPretest: true,
        hasSubmittedPretest: true,
        isPretestUnlocked: false,
        score: 85,
      );
      edu.modules.assignAll(_sampleModules(allCompleted: false));
      edu.currentModule.value = ModuleDetailModel(
        id: 2,
        moduleNumber: 2,
        title: 'Pubertas dan Perubahan Tubuh',
        description: 'Pelajari perubahan tubuh pada masa remaja.',
        isLocked: true,
        lockReason: ModuleLockReason.previousModuleIncomplete,
        requiredModuleId: 1,
        requiredModuleNumber: 1,
        requiredModuleTitle: 'Anatomi dan Higienitas Reproduksi',
        hasPretest: true,
        pretestScore: 85,
        hasPosttest: false,
        topics: [
          TopicModel(id: 20, topicCode: '2.1', title: 'Subbab Modul 2', isLocked: true),
        ],
      );

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final dark in [false, true]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const ModuleDetailPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('module-locked-gate-view')),
          findsOneWidget,
        );
        expect(find.text('Modul 2 Masih Terkunci'), findsOneWidget);
        expect(find.textContaining('Modul 1'), findsWidgets);
        expect(find.text('Subbab Modul 2'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      final openPrevBtn = find.byKey(
        const ValueKey('module-locked-open-prev-btn'),
      );
      expect(tester.getSize(openPrevBtn).height, greaterThanOrEqualTo(48));
      await tester.ensureVisible(openPrevBtn);
      await tester.tap(openPrevBtn);
      await tester.pumpAndSettle();
      expect(edu.fetchedDetailModuleId, 1);

      // EducationTab renders 1x Pre-Test completed card (no retake CTA) & locked Modul 2 status.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const EducationTab(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('global-pretest-card')), findsOneWidget);
      expect(find.text('Skor Pre-Test: 85/100'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('start-global-pretest-btn')),
        findsNothing,
      );
      expect(find.text('Terkunci · Selesaikan Modul 1'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // PretestPage &TopicPage handle already_completed and previous_module_incomplete cleanly.
      edu.isPretestAlreadyCompleted.value = true;
      edu.questions.clear();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const PretestPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pretest-already-completed-view')),
        findsOneWidget,
      );
      expect(find.text('Pre-Test Awal Sudah Selesai'), findsOneWidget);

      edu.topicLockReason.value = ModuleLockReason.previousModuleIncomplete;
      edu.topicRequiredModuleId.value = 1;
      edu.topicRequiredModuleNumber.value = 1;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const TopicPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('topic-previous-module-lock-view')),
        findsOneWidget,
      );
      expect(find.text('Modul Masih Terkunci'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TopicPage blocks reading when active module hasPretest is false', (
      tester,
    ) async {
      edu.currentModule.value = ModuleDetailModel(
        id: 1,
        moduleNumber: 1,
        title: 'Modul 1',
        hasPretest: false,
        hasPosttest: false,
      );
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const TopicPage(),
          getPages: [
            GetPage(
              name: Routes.EDUCATION_PRETEST,
              page: () => const Scaffold(body: Text('Pre-Test Dibuka')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pre-Test Diperlukan'), findsOneWidget);
      await tester.tap(find.text('Mulai Pre-Test Sekarang'));
      await tester.pumpAndSettle();
      expect(edu.fetchedPretestModuleId, 1);
      expect(Get.currentRoute, Routes.EDUCATION_PRETEST);
    });

    testWidgets('EducationTab shows 3-day countdown then unlocks Global Post-Test', (
      tester,
    ) async {
      final baseTime = DateTime(2026, 11, 20, 9, 0);
      edu.modules.assignAll(_sampleModules(allCompleted: true));
      edu.posttestStatus.value = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        allModulesCompletedAt: baseTime,
      );
      edu.nowProvider = () => baseTime.add(const Duration(days: 1));

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const EducationTab(),
          getPages: [
            GetPage(
              name: Routes.EDUCATION_POSTTEST,
              page: () => const PosttestPage(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final posttestCard = find.byKey(const ValueKey('global-posttest-card'));
      await tester.scrollUntilVisible(posttestCard, 240);
      await tester.pumpAndSettle();
      expect(posttestCard, findsOneWidget);
      expect(find.text('Menunggu 3 Hari'), findsOneWidget);
      expect(find.textContaining('2 hari lagi'), findsOneWidget);
      expect(find.byKey(const ValueKey('start-global-posttest-btn')), findsNothing);
      expect(tester.takeException(), isNull);

      // Advance time past 3 days
      edu.nowProvider = () => baseTime.add(const Duration(days: 3, minutes: 5));
      edu.posttestStatus.refresh();
      await tester.pumpAndSettle();

      expect(find.text('Tersedia Sekarang'), findsOneWidget);
      final startBtn = find.byKey(const ValueKey('start-global-posttest-btn'));
      expect(startBtn, findsOneWidget);
      expect(tester.getSize(startBtn).height, greaterThanOrEqualTo(48));

      edu.questions.assignAll([
        QuestionModel(
          id: 99,
          questionText: 'Soal Post-Test Akhir',
          options: [
            QuestionOption(label: 'A', text: 'Opsi A'),
            QuestionOption(label: 'B', text: 'Opsi B'),
          ],
        ),
      ]);

      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();
      expect(edu.fetchedGlobalPosttest, isTrue);
      expect(find.text('Post-Test Akhir'), findsOneWidget);

      await tester.tap(find.text('A. Opsi A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim Jawaban'));
      await tester.pumpAndSettle();
      expect(edu.submittedGlobalPosttest, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('Admin role: Separate Pre-Test (per modul) & Post-Test menus and mobile reflow', () {
    late _FakeAdminController admin;
    late _FakeHomeController home;
    late _FakeProfileController profile;
    late _FakeNavController nav;

    setUp(() {
      Get.testMode = true;
      admin = _FakeAdminController();
      admin.modules.assignAll(_sampleModules());
      admin.selectedModuleId.value = 1;
      admin.pretestQuestions.assignAll([
        _adminQuestion(
          id: 101,
          kind: AssessmentKind.pretest,
          moduleId: 1,
          text: 'Soal Pre-Test Modul 1?',
          correct: 'B',
        ),
      ]);
      admin.posttestQuestions.assignAll([
        _adminQuestion(
          id: 201,
          kind: AssessmentKind.posttest,
          text: 'Soal Post-Test Global?',
          correct: 'A',
        ),
      ]);
      home = _FakeHomeController();
      home.currentUser.value = UserModel(id: 9, name: 'Admin SIKERA', role: 'admin');
      profile = _FakeProfileController();
      profile.user.value = home.currentUser.value;
      nav = _FakeNavController();
      nav.isAdmin.value = true;

      Get.put<AdminAssessmentController>(admin);
      Get.put<HomeController>(home);
      Get.put<ProfileController>(profile);
      Get.put<MainNavController>(nav);
    });

    tearDown(Get.reset);

    testWidgets('MainNavPage for Admin uses 4-tab BottomNav on phone and NavigationRail on desktop', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Mobile phone (390x844)
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const MainNavPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('admin-bottom-nav')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-nav-rail')), findsNothing);
      expect(find.text('Pre-Test'), findsOneWidget);
      expect(find.text('Post-Test'), findsOneWidget);

      await tester.tap(find.text('Pre-Test'));
      await tester.pumpAndSettle();
      expect(nav.currentIndex.value, 1);
      expect(find.text('Kelola Pre-Test'), findsOneWidget);

      await tester.tap(find.text('Post-Test'));
      await tester.pumpAndSettle();
      expect(nav.currentIndex.value, 2);
      expect(find.text('Kelola Post-Test'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tablet / Desktop (1024x900)
      tester.view.physicalSize = const Size(1024, 900);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-nav-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-bottom-nav')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdminPretestPage manages global 1x Pre-Test bank, fits 320px 200% text, and deletes question', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final dark in [false, true]) {
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const AdminPretestPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kelola Pre-Test'), findsOneWidget);
        expect(find.text('Pre-Test Awal (Sebelum Modul 1)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPretestPage(),
          getPages: [
            GetPage(
              name: Routes.ADMIN_QUESTION_FORM,
              page: () => const AdminQuestionFormPage(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Verify delete confirmation dialog works
      final deleteBtn = find.byKey(const ValueKey('delete-question-101'));
      await tester.ensureVisible(deleteBtn);
      expect(tester.getSize(deleteBtn).height, greaterThanOrEqualTo(44));
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(find.text('Hapus soal Pre-Test?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(admin.deletedId, 101);
      expect(admin.pretestQuestions, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdminPosttestPage and AdminQuestionFormPage validate and submit cleanly', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPosttestPage(),
          getPages: [
            GetPage(
              name: Routes.ADMIN_QUESTION_FORM,
              page: () => const AdminQuestionFormPage(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kelola Post-Test'), findsOneWidget);
      expect(find.textContaining('3 hari setelah mahasiswa menyelesaikan'), findsOneWidget);
      expect(find.text('Soal Post-Test Global?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('add-posttest-question-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Soal Post-Test'), findsOneWidget);

      // Empty submit triggers inline validation
      await tester.tap(find.byKey(const ValueKey('form-save-question-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Pertanyaan wajib diisi.'), findsOneWidget);
      expect(admin.savedText, isNull);

      // Fill valid question and options
      await tester.enterText(
        find.byKey(const ValueKey('form-question-input')),
        'Apa manfaat pemeriksaan kesehatan reproduksi berkala?',
      );
      await tester.enterText(find.byKey(const ValueKey('form-option-A')), 'Deteksi dini');
      await tester.enterText(find.byKey(const ValueKey('form-option-B')), 'Tidak ada');
      await tester.enterText(find.byKey(const ValueKey('form-option-C')), 'Menunda pengobatan');
      await tester.enterText(find.byKey(const ValueKey('form-option-D')), 'Hanya formalitas');
      await tester.tap(find.byKey(const ValueKey('form-correct-A')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('form-save-question-btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(admin.savedKind, AssessmentKind.posttest);
      expect(admin.savedModuleId, isNull);
      expect(admin.savedCorrectAnswer, 'A');
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdminPosttestPage, AdminPretestPage desktop two-pane, form error, and ProfileTab admin menu hold up across breakpoints', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // AdminPosttestPage empty, error, loading, and narrow 320px 200% text in both themes
      for (final dark in [false, true]) {
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const AdminPosttestPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kelola Post-Test'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Empty & error state recovery on AdminPosttestPage
      tester.view.physicalSize = const Size(390, 844);
      admin.posttestQuestions.clear();
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPosttestPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Belum ada soal Post-Test Akhir.'), findsOneWidget);

      admin.posttestError.value = 'Gagal memuat Post-Test.';
      await tester.pumpAndSettle();
      expect(find.text('Gagal memuat Post-Test.'), findsOneWidget);
      final beforeRetry = admin.posttestLoads;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(admin.posttestLoads, greaterThan(beforeRetry));
      admin.posttestError.value = '';

      // AdminPretestPage desktop layout (1024x900)
      tester.view.physicalSize = const Size(1024, 900);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPretestPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pre-Test Awal (Sebelum Modul 1)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // AdminQuestionFormPage inline API error without closing + 320px 200% text
      admin.shouldSaveSucceed = false;
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Get.to(
                  () => const AdminQuestionFormPage(),
                  arguments: {
                    'kind': AssessmentKind.pretest,
                  },
                ),
                child: const Text('Buka Form'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('form-question-input')),
        'Pertanyaan Pre-Test?',
      );
      await tester.enterText(find.byKey(const ValueKey('form-option-A')), 'Opsi A');
      await tester.enterText(find.byKey(const ValueKey('form-option-B')), 'Opsi B');
      await tester.enterText(find.byKey(const ValueKey('form-option-C')), 'Opsi C');
      await tester.enterText(find.byKey(const ValueKey('form-option-D')), 'Opsi D');
      await tester.tap(find.byKey(const ValueKey('form-save-question-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Server menolak penyimpanan soal.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // ProfileTab for Admin shows role indicator and separate Admin menu items
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileTab(),
          getPages: [
            GetPage(
              name: Routes.ADMIN_PRETEST,
              page: () => const Scaffold(body: Text('Route Admin Pre-Test')),
            ),
            GetPage(
              name: Routes.ADMIN_POSTTEST,
              page: () => const Scaffold(body: Text('Route Admin Post-Test')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Peran: Admin'), findsOneWidget);
      expect(find.text('Menu Admin'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-admin-pretest-tile')));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, Routes.ADMIN_PRETEST);
      Get.back();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile-admin-posttest-tile')));
      await tester.pumpAndSettle();
      expect(Get.currentRoute, Routes.ADMIN_POSTTEST);
      expect(tester.takeException(), isNull);
    });
  });
}
