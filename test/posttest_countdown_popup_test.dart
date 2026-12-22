import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/dashboard_model.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/home/home_tab.dart';
import 'package:sikera/app/modules/home/widgets/posttest_countdown_popup.dart';
import 'package:sikera/app/modules/home/widgets/rating_popup.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _TestHomeController extends HomeController {
  int quietRefreshes = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchDashboard({bool forceRefresh = false}) async {
    if (!forceRefresh) quietRefreshes++;
  }
}

class _TestNavController extends MainNavController {
  @override
  void changeTab(int index) => currentIndex.value = index;
}

class _TestEducationController extends EducationController {
  int globalPosttestFetches = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchGlobalPosttest() async {
    globalPosttestFetches++;
  }
}

DashboardModuleModel _completedModule(int id) => DashboardModuleModel(
  id: id,
  moduleNumber: id,
  title: 'Modul $id',
  totalTopics: 2,
  completedTopics: 2,
  progressPercentage: 100,
  hasPretest: true,
  hasPosttest: false,
);

GlobalPosttestStatus _waitingStatus(
  DateTime now, {
  Duration remaining = const Duration(days: 2, hours: 4, minutes: 5, seconds: 3),
}) {
  return GlobalPosttestStatus(
    totalModules: 2,
    completedModules: 2,
    allModulesCompleted: true,
    allModulesCompletedAt: now.subtract(const Duration(hours: 1)),
    availableAt: now.add(remaining),
    delayDuration: remaining + const Duration(hours: 1),
    serverTime: now,
    syncedAt: now,
    isFromServer: true,
    hasExplicitUnlockFlag: true,
  );
}

void main() {
  group('PosttestPopupScheduler', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok',
        'auth_user_json': jsonEncode({'id': 11, 'name': 'Siti'}),
      });
      await StorageService.init();
    });

    test('evaluates status eligibility accurately and rejects incomplete, completed, or unscheduled states', () {
      final now = DateTime(2026, 12, 22, 9, 0, 0);
      expect(PosttestPopupScheduler.isStatusEligible(null, now), isFalse);
      expect(
        PosttestPopupScheduler.isStatusEligible(
          const GlobalPosttestStatus(
            totalModules: 2,
            completedModules: 1,
            allModulesCompleted: false,
          ),
          now,
        ),
        isFalse,
      );
      expect(
        PosttestPopupScheduler.isStatusEligible(
          const GlobalPosttestStatus(
            totalModules: 2,
            completedModules: 2,
            allModulesCompleted: true,
          ),
          now,
        ),
        isFalse,
      );
      expect(
        PosttestPopupScheduler.isStatusEligible(
          _waitingStatus(now).copyWith(hasCompletedPosttest: true),
          now,
        ),
        isFalse,
      );
      expect(
        PosttestPopupScheduler.isStatusEligible(_waitingStatus(now), now),
        isTrue,
      );
      expect(
        PosttestPopupScheduler.isStatusEligible(
          _waitingStatus(now).copyWith(isUnlocked: true),
          now,
        ),
        isTrue,
      );
    });

    test('enforces max once per local day, random 18-30h cooldown, and per-account scoping', () async {
      final day1 = DateTime(2026, 12, 22, 9, 0, 0);
      expect(PosttestPopupScheduler.canShowNow(day1), isTrue);

      final nextShow = await PosttestPopupScheduler.recordShown(
        day1,
        random: math.Random(42),
      );
      final delta = nextShow.difference(day1);
      expect(delta.inHours, greaterThanOrEqualTo(18));
      expect(delta.inHours, lessThanOrEqualTo(30));

      // Same day later -> blocked.
      expect(
        PosttestPopupScheduler.canShowNow(day1.add(const Duration(hours: 6))),
        isFalse,
      );

      // Next day before nextShowAt -> still blocked by random cooldown.
      expect(
        PosttestPopupScheduler.canShowNow(
          nextShow.subtract(const Duration(minutes: 1)),
        ),
        isFalse,
      );

      // At/after nextShowAt on a new calendar day -> allowed again.
      expect(PosttestPopupScheduler.canShowNow(nextShow), isTrue);

      // Different account on the same device has its own independent schedule.
      await StorageService.setUserJson(
        jsonEncode({'id': 22, 'name': 'Budi'}),
      );
      expect(PosttestPopupScheduler.canShowNow(day1), isTrue);
    });

    test('banner asset PNG aspect ratios match popup layout constants', () {
      for (final entry in [
        (
          PosttestCountdownPopup.bannerAssetPath,
          PosttestCountdownPopup.bannerAspectRatio,
        ),
        (RatingPopup.bannerAssetPath, RatingPopup.bannerAspectRatio),
      ]) {
        final bytes = File(entry.$1).readAsBytesSync();
        final data = ByteData.sublistView(bytes);
        final width = data.getUint32(16);
        final height = data.getUint32(20);
        expect(
          width / height,
          closeTo(entry.$2, 0.005),
          reason: '${entry.$1} (${width}x$height) drifted from layout ratio',
        );
      }
    });

    test('generates trigger delay within 450-1150ms range', () {
      final rng = math.Random(7);
      for (var i = 0; i < 30; i++) {
        final delay = PosttestPopupScheduler.nextTriggerDelay(random: rng);
        expect(delay.inMilliseconds, greaterThanOrEqualTo(450));
        expect(delay.inMilliseconds, lessThanOrEqualTo(1150));
      }
    });
  });

  group('HomeTab & PosttestCountdownPopup widget behavior', () {
    late _TestHomeController controller;
    late _TestNavController nav;
    late _TestEducationController edu;
    late DateTime currentNow;

    setUp(() async {
      Get.testMode = true;
      currentNow = DateTime(2026, 12, 22, 9, 0, 0);
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok',
        'auth_user_json': jsonEncode({'id': 11, 'name': 'Rani', 'role': 'student'}),
      });
      await StorageService.init();

      controller = _TestHomeController();
      controller.isLoading.value = false;
      controller.nowProvider = () => currentNow;
      controller.popupRandom = math.Random(10);
      controller.currentUser.value = UserModel(
        id: 11,
        name: 'Rani',
        role: 'student',
      );
      nav = _TestNavController();
      edu = _TestEducationController();
      edu.nowProvider = () => currentNow;
      Get.put<HomeController>(controller);
      Get.put<MainNavController>(nav);
      Get.put<EducationController>(edu);
    });

    tearDown(() {
      Get.reset();
    });

    Future<void> mountHome(
      WidgetTester tester, {
      double width = 390,
      double height = 844,
      bool dark = false,
      double textScale = 1.0,
      bool? enablePopupTicker,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('posttest-home-$dark-$width-$textScale'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          defaultTransition: Transition.noTransition,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: HomeTab(
            enableAutoSlide: false,
            posttestPopupDelay: Duration.zero,
            enablePopupTicker: enablePopupTicker,
          ),
          getPages: [
            GetPage(
              name: Routes.EDUCATION_MODULE_LIST,
              page: () => const Scaffold(body: Text('Module List Page')),
            ),
            GetPage(
              name: Routes.EDUCATION_POSTTEST,
              page: () => const Scaffold(body: Text('Global Posttest Page')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows countdown popup once, ticks live, handles locked tap, and stays suppressed same day', (
      tester,
    ) async {
      controller.dashboardData.value = DashboardDataModel(
        modules: [_completedModule(1), _completedModule(2)],
        posttestStatus: _waitingStatus(
          currentNow,
          remaining: const Duration(seconds: 3),
        ),
      );

      await mountHome(tester, enablePopupTicker: true);
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);
      expect(find.byKey(const ValueKey('posttest-popup-digit-0')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('posttest-popup-digit-3'))).data,
        '03',
      );
      expect(StorageService.getPosttestPopupLastShownDate(), '2026-12-22');

      // Locked start button shows clear inline notice without closing popup.
      await tester.tap(find.byKey(const ValueKey('posttest-popup-start-btn')));
      await tester.pump();
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);
      expect(
        find.textContaining('Belum terbuka. Sisa'),
        findsOneWidget,
      );
      expect(edu.globalPosttestFetches, 0);

      // Ticks down live every second and requests refresh at zero.
      currentNow = currentNow.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('posttest-popup-digit-3'))).data,
        '02',
      );

      currentNow = currentNow.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('posttest-popup-digit-3'))).data,
        '00',
      );
      expect(controller.quietRefreshes, greaterThanOrEqualTo(1));

      // Dismiss via Escape key.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(PosttestCountdownPopup), findsNothing);

      // Re-emitting dashboard data on the same day must NOT re-open popup.
      controller.dashboardData.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(PosttestCountdownPopup), findsNothing);
    });

    testWidgets('Cek Materi Lagi closes popup and switches to Edukasi tab', (
      tester,
    ) async {
      controller.dashboardData.value = DashboardDataModel(
        modules: [_completedModule(1), _completedModule(2)],
        posttestStatus: _waitingStatus(currentNow),
      );
      await mountHome(tester);
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('posttest-popup-review-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(PosttestCountdownPopup), findsNothing);
      expect(nav.currentIndex.value, 1);
    });

    testWidgets('Unlocked popup opens Global Post-Test route when Mulai Post-Test tapped', (
      tester,
    ) async {
      controller.dashboardData.value = DashboardDataModel(
        modules: [_completedModule(1), _completedModule(2)],
        posttestStatus: _waitingStatus(currentNow).copyWith(isUnlocked: true),
      );
      await mountHome(tester);
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);
      expect(
        find.text('Post-Test Akhir sudah terbuka dan siap dikerjakan.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('posttest-popup-start-btn')));
      await tester.pumpAndSettle();
      expect(edu.globalPosttestFetches, 1);
      expect(Get.currentRoute, Routes.EDUCATION_POSTTEST);
      expect(Get.arguments, const {'global': true});
    });

    testWidgets('Does not pop up for admin users', (tester) async {
      controller.currentUser.value = UserModel(id: 1, name: 'Admin', role: 'admin');
      controller.dashboardData.value = DashboardDataModel(
        modules: [_completedModule(1), _completedModule(2)],
        posttestStatus: _waitingStatus(currentNow),
      );
      await mountHome(tester);
      expect(find.byType(PosttestCountdownPopup), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets(
        'Renders cleanly in ${dark ? 'dark' : 'light'} theme at 320x640 with 2x text scale and close button >= 48px',
        (tester) async {
          await StorageService.clearPosttestPopupSchedule();
          controller.dashboardData.value = DashboardDataModel(
            modules: [_completedModule(1), _completedModule(2)],
            posttestStatus: _waitingStatus(currentNow),
          );
          await mountHome(
            tester,
            width: 320,
            height: 640,
            dark: dark,
            textScale: 2.0,
          );
          expect(find.byType(PosttestCountdownPopup), findsOneWidget);
          final closeBtn = find.byKey(
            const ValueKey('posttest-popup-close-btn'),
          );
          expect(tester.getSize(closeBtn).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(48));
          expect(tester.takeException(), isNull);

          await tester.tap(closeBtn);
          await tester.pumpAndSettle();
          expect(find.byType(PosttestCountdownPopup), findsNothing);
        },
      );
    }

    testWidgets('Barrier tap outside dialog closes popup', (tester) async {
      controller.dashboardData.value = DashboardDataModel(
        modules: [_completedModule(1), _completedModule(2)],
        posttestStatus: _waitingStatus(currentNow),
      );
      await mountHome(tester);
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(PosttestCountdownPopup), findsNothing);
    });
  });

  if (Platform.environment['SIKERA_CAPTURE_POPUP'] == '1') {
    testWidgets('Capture posttest countdown popup visual review', (tester) async {
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final font = File('C:/Windows/Fonts/arial.ttf');
      if (font.existsSync()) {
        final loader = FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
        await loader.load();
      }

      Get.testMode = true;
      addTearDown(Get.reset);
      final now = DateTime(2026, 12, 22, 9, 0, 0);
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok',
        'auth_user_json': jsonEncode({'id': 99, 'name': 'Rani', 'role': 'student'}),
      });
      await StorageService.init();

      final scenarios = [
        (name: 'waiting-light', dark: false, unlocked: false),
        (name: 'waiting-dark', dark: true, unlocked: false),
        (name: 'unlocked-light', dark: false, unlocked: true),
      ];

      for (final scenario in scenarios) {
        await StorageService.clearPosttestPopupSchedule();
        final captureKey = GlobalKey();
        final home = _TestHomeController();
        home.isLoading.value = false;
        home.nowProvider = () => now;
        home.currentUser.value = UserModel(
          id: 99,
          name: 'Rani',
          role: 'student',
        );
        home.dashboardData.value = DashboardDataModel(
          modules: [_completedModule(1), _completedModule(2)],
          posttestStatus: _waitingStatus(now).copyWith(
            isUnlocked: scenario.unlocked,
          ),
        );
        Get.reset();
        Get.put<HomeController>(home);
        Get.put<MainNavController>(_TestNavController());

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          RepaintBoundary(
            key: captureKey,
            child: GetMaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: scenario.dark ? ThemeMode.dark : ThemeMode.light,
              defaultTransition: Transition.noTransition,
              home: const HomeTab(
                enableAutoSlide: false,
                posttestPopupDelay: Duration.zero,
                enablePopupTicker: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        bool imagesReady() => tester
            .widgetList<RawImage>(find.byType(RawImage))
            .every((image) => image.image != null);
        for (var attempt = 0; attempt < 100 && !imagesReady(); attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final boundary =
            captureKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/posttest-popup-${scenario.name}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}
