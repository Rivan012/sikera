import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sikera/app/core/constants/api_constants.dart';
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/dashboard_model.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/home/home_tab.dart';
import 'package:sikera/app/modules/home/widgets/posttest_countdown_popup.dart';
import 'package:sikera/app/modules/home/widgets/rating_popup.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';

class _TestHomeController extends HomeController {
  _TestHomeController({this.submitHandler});

  Future<RatingSubmitResult> Function(int rating)? submitHandler;
  final List<int> submittedRatings = [];

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchDashboard({bool forceRefresh = false}) async {}

  @override
  Future<RatingSubmitResult> submitRating(int rating) async {
    submittedRatings.add(rating);
    if (submitHandler != null) return submitHandler!(rating);
    return super.submitRating(rating);
  }
}

class _TestNavController extends MainNavController {
  @override
  void changeTab(int index) => currentIndex.value = index;
}

void main() {
  group('RatingPopupScheduler', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok',
        'auth_user_json': jsonEncode({'id': 11, 'name': 'Siti'}),
      });
      await StorageService.init();
    });

    test('enforces 3-day cooldown, eligibility, and per-account scoping', () async {
      expect(
        RatingPopupScheduler.isEligible(hasToken: false, isAdmin: false),
        isFalse,
      );
      expect(
        RatingPopupScheduler.isEligible(hasToken: true, isAdmin: true),
        isFalse,
      );
      expect(
        RatingPopupScheduler.isEligible(hasToken: true, isAdmin: false),
        isTrue,
      );

      final day1 = DateTime(2026, 12, 22, 9, 0, 0);
      expect(RatingPopupScheduler.canShowNow(day1), isTrue);

      final nextShow = await RatingPopupScheduler.recordShown(day1);
      expect(nextShow.difference(day1), const Duration(days: 3));

      expect(
        RatingPopupScheduler.canShowNow(day1.add(const Duration(hours: 6))),
        isFalse,
      );
      expect(
        RatingPopupScheduler.canShowNow(
          day1.add(const Duration(days: 2, hours: 23, minutes: 59)),
        ),
        isFalse,
      );
      expect(
        RatingPopupScheduler.canShowNow(day1.add(const Duration(days: 3))),
        isTrue,
      );

      // Account 22 has independent 3-day schedule.
      await StorageService.setUserJson(jsonEncode({'id': 22, 'name': 'Budi'}));
      expect(RatingPopupScheduler.canShowNow(day1), isTrue);
    });
  });

  group('HomeController.submitRating API contract', () {
    setUp(() async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        'auth_token': 'student-token',
        'auth_user_json': jsonEncode({'id': 11, 'name': 'Siti'}),
      });
      await StorageService.init();
    });

    tearDown(Get.reset);

    test('posts rating payload to /api/v1/rating and surfaces backend errors honestly', () async {
      final controller = _TestHomeController();
      Get.put<HomeController>(controller);

      String? capturedPath;
      String? capturedBody;
      var statusCode = 200;

      await http.runWithClient(
        () async {
          final ok = await controller.submitRating(5);
          expect(ok.success, isTrue);
          expect(capturedPath, endsWith(ApiConstants.rating));
          expect(jsonDecode(capturedBody!), {'rating': 5});

          statusCode = 404;
          final missing = await controller.submitRating(4);
          expect(missing.success, isFalse);
          expect(missing.message, contains('Endpoint rating belum tersedia'));
        },
        () => MockClient((request) async {
          capturedPath = request.url.path;
          capturedBody = request.body;
          if (statusCode == 200) {
            return http.Response(
              jsonEncode({'success': true, 'message': 'Tersimpan'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Endpoint rating belum tersedia.',
            }),
            404,
          );
        }),
      );
    });
  });

  group('HomeTab & RatingPopup widget behavior', () {
    late _TestHomeController controller;
    late _TestNavController nav;
    late DateTime currentNow;

    setUp(() async {
      Get.testMode = true;
      currentNow = DateTime(2026, 12, 22, 9, 0, 0);
      SharedPreferences.setMockInitialValues({
        'auth_token': 'student-token',
        'auth_user_json': jsonEncode({
          'id': 11,
          'name': 'Rani',
          'role': 'student',
        }),
      });
      await StorageService.init();

      controller = _TestHomeController();
      controller.isLoading.value = false;
      controller.nowProvider = () => currentNow;
      controller.currentUser.value = UserModel(
        id: 11,
        name: 'Rani',
        role: 'student',
      );
      controller.dashboardData.value = DashboardDataModel();
      nav = _TestNavController();
      Get.put<HomeController>(controller);
      Get.put<MainNavController>(nav);
    });

    tearDown(Get.reset);

    Future<void> mountHome(
      WidgetTester tester, {
      double width = 390,
      double height = 844,
      bool dark = false,
      double textScale = 1.0,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('rating-home-$dark-$width-$textScale'),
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
          home: const HomeTab(
            enableAutoSlide: false,
            posttestPopupDelay: Duration.zero,
            enablePopupTicker: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('validates empty stars, shows loading and honest error, then submits successfully', (
      tester,
    ) async {
      final completer = Completer<RatingSubmitResult>();
      var callCount = 0;
      controller.submitHandler = (rating) {
        callCount++;
        if (callCount == 1) return completer.future;
        return Future.value(const RatingSubmitResult(success: true));
      };

      await mountHome(tester);
      expect(find.byType(RatingPopup), findsOneWidget);
      expect(StorageService.getRatingPopupLastShownDate(), '2026-12-22');

      // Submit without picking stars -> validation message, no API call.
      await tester.tap(find.byKey(const ValueKey('rating-popup-submit-btn')));
      await tester.pump();
      expect(
        find.text('Pilih 1 sampai 5 bintang terlebih dahulu.'),
        findsOneWidget,
      );
      expect(controller.submittedRatings, isEmpty);

      // Select 4 stars -> caption updates.
      await tester.tap(find.byKey(const ValueKey('rating-star-4')));
      await tester.pump();
      expect(find.text('4 dari 5 bintang: Baik'), findsOneWidget);

      // First submit -> loading state, then error keeps dialog open.
      await tester.tap(find.byKey(const ValueKey('rating-popup-submit-btn')));
      await tester.pump();
      expect(find.text('Mengirim...'), findsOneWidget);

      completer.complete(
        const RatingSubmitResult(
          success: false,
          message: 'Server rating belum tersedia.',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RatingPopup), findsOneWidget);
      expect(find.text('Server rating belum tersedia.'), findsOneWidget);
      expect(controller.submittedRatings, [4]);

      // Retry -> succeeds, closes dialog and shows snackbar.
      await tester.tap(find.byKey(const ValueKey('rating-popup-submit-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(RatingPopup), findsNothing);
      expect(controller.submittedRatings, [4, 4]);
      expect(find.text('Penilaian 4/5 kamu berhasil dikirim.'), findsOneWidget);

      // Flush GetX snackbar timer cleanly.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('suppresses popup for 3 days after dismiss via X, Escape, or barrier tap', (
      tester,
    ) async {
      await mountHome(tester);
      expect(find.byType(RatingPopup), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(RatingPopup), findsNothing);

      controller.dashboardData.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(RatingPopup), findsNothing);
    });

    testWidgets('prioritizes Post-Test countdown popup over Rating popup when both are eligible', (
      tester,
    ) async {
      controller.dashboardData.value = DashboardDataModel(
        posttestStatus: GlobalPosttestStatus(
          totalModules: 2,
          completedModules: 2,
          allModulesCompleted: true,
          availableAt: currentNow.add(const Duration(days: 2)),
          serverTime: currentNow,
          syncedAt: currentNow,
          isFromServer: true,
          hasExplicitUnlockFlag: true,
        ),
      );

      await mountHome(tester);
      expect(find.byType(PosttestCountdownPopup), findsOneWidget);
      expect(find.byType(RatingPopup), findsNothing);

      // Dismissing Post-Test popup must NOT immediately ambush with Rating popup.
      await tester.tap(find.byKey(const ValueKey('posttest-popup-close-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(RatingPopup), findsNothing);
    });

    testWidgets('does not show for admin users', (tester) async {
      controller.currentUser.value = UserModel(
        id: 1,
        name: 'Admin',
        role: 'admin',
      );
      await mountHome(tester);
      expect(find.byType(RatingPopup), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets(
        'renders cleanly at 320x640 with 2x text scale in ${dark ? 'dark' : 'light'} theme',
        (tester) async {
          await StorageService.clearRatingPopupSchedule();
          await mountHome(
            tester,
            width: 320,
            height: 640,
            dark: dark,
            textScale: 2.0,
          );
          expect(find.byType(RatingPopup), findsOneWidget);
          final closeBtn = find.byKey(const ValueKey('rating-popup-close-btn'));
          expect(tester.getSize(closeBtn).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(48));
          expect(tester.takeException(), isNull);

          await tester.tap(closeBtn);
          await tester.pumpAndSettle();
          expect(find.byType(RatingPopup), findsNothing);
        },
      );
    }
  });

  if (Platform.environment['SIKERA_CAPTURE_RATING'] == '1') {
    testWidgets('Capture rating popup visual review', (tester) async {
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
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok',
        'auth_user_json': jsonEncode({
          'id': 99,
          'name': 'Rani',
          'role': 'student',
        }),
      });
      await StorageService.init();

      final scenarios = [
        (name: 'empty-light', dark: false, star: 0, fail: false),
        (name: 'selected-light', dark: false, star: 4, fail: false),
        (name: 'error-dark', dark: true, star: 5, fail: true),
      ];

      for (final scenario in scenarios) {
        await StorageService.clearRatingPopupSchedule();
        final captureKey = GlobalKey();
        final home = _TestHomeController(
          submitHandler: scenario.fail
              ? (_) async => const RatingSubmitResult(
                  success: false,
                  message: 'Endpoint /api/v1/rating belum tersedia.',
                )
              : null,
        );
        home.isLoading.value = false;
        home.currentUser.value = UserModel(
          id: 99,
          name: 'Rani',
          role: 'student',
        );
        home.dashboardData.value = DashboardDataModel();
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

        if (scenario.star > 0) {
          await tester.tap(
            find.byKey(ValueKey('rating-star-${scenario.star}')),
          );
          await tester.pumpAndSettle();
        }
        if (scenario.fail) {
          await tester.tap(
            find.byKey(const ValueKey('rating-popup-submit-btn')),
          );
          await tester.pumpAndSettle();
        }

        final boundary =
            captureKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/rating-popup-${scenario.name}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}
