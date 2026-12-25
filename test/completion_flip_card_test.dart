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
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/core/widgets/completion_flip_card.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/selfcare_model.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/result_page.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';
import 'package:sikera/app/modules/selfcare/bmi_page.dart';
import 'package:sikera/app/modules/selfcare/period_page.dart';
import 'package:sikera/app/modules/selfcare/selfcare_controller.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _TestEducationController extends EducationController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> refreshAllProgress([int? moduleId]) async {}

  @override
  Future<void> fetchModuleDetail(int id) async {}
}

class _TestSelfcareController extends SelfcareController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchSummary({bool forceRefresh = false}) async {}

  @override
  Future<void> fetchBmiHistory() async {}

  @override
  Future<void> fetchPeriodHistory() async {}

  @override
  Future<void> fetchPeriodPrediction() async {}
}

Future<void> _loadCaptureFonts() async {
  if (Platform.environment['SIKERA_CAPTURE_FLIP'] != '1') return;
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  final font = File('C:/Windows/Fonts/arial.ttf');
  if (font.existsSync()) {
    await (FontLoader('Roboto')..addFont(
          Future.value(ByteData.sublistView(font.readAsBytesSync())),
        ))
        .load();
  }
}

Future<void> _captureBoundary(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  if (Platform.environment['SIKERA_CAPTURE_FLIP'] != '1') return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build').create(recursive: true);
    await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});
    await StorageService.init();
  });

  tearDown(Get.reset);

  testWidgets('CompletionFlipCard auto-flips, toggles on tap, and honors reduced motion', (
    tester,
  ) async {
    await _loadCaptureFonts();
    final key = GlobalKey();
    var completed = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: RepaintBoundary(
                key: key,
                child: CompletionFlipCard(
                  frontIcon: Icons.assignment_turned_in_rounded,
                  frontEyebrow: 'Pre-Test Modul',
                  frontTitle: 'Pre-Test Selesai!',
                  frontSubtitle: 'Membuka hasil nilaimu...',
                  backChild: const Text('Nilai: 80 / 100', textAlign: TextAlign.center),
                  onFlipCompleted: () => completed++,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    bool isFaceVisible(String keyValue) {
      final vis = tester.widget<Visibility>(
        find.ancestor(
          of: find.byKey(ValueKey(keyValue)),
          matching: find.byType(Visibility),
        ).first,
      );
      return vis.visible;
    }

    // Front face is initially visible before flip finishes.
    await tester.pump(const Duration(milliseconds: 50));
    expect(isFaceVisible('completion-flip-front'), isTrue);
    expect(isFaceVisible('completion-flip-back'), isFalse);
    await _captureBoundary(tester, key, 'flip-front');

    // Mid-flip frame for visual verification.
    await tester.pump(const Duration(milliseconds: 450));
    await _captureBoundary(tester, key, 'flip-mid');

    await tester.pumpAndSettle();
    expect(isFaceVisible('completion-flip-front'), isFalse);
    expect(isFaceVisible('completion-flip-back'), isTrue);
    expect(find.text('Nilai: 80 / 100'), findsOneWidget);
    expect(completed, 1);

    // Manual tap flips back to front, then again to back.
    await tester.tap(find.byKey(const ValueKey('completion-flip-card-toggle')));
    await tester.pumpAndSettle();
    expect(isFaceVisible('completion-flip-front'), isTrue);

    await tester.tap(find.byKey(const ValueKey('completion-flip-card-toggle')));
    await tester.pumpAndSettle();
    expect(isFaceVisible('completion-flip-front'), isFalse);
    expect(isFaceVisible('completion-flip-back'), isTrue);

    // Reduced motion renders back face immediately.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(
          body: Center(
            child: CompletionFlipCard(
              frontIcon: Icons.check_rounded,
              frontTitle: 'Selesai!',
              backChild: Text('Langsung Tampil'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(isFaceVisible('completion-flip-front'), isFalse);
    expect(isFaceVisible('completion-flip-back'), isTrue);
    expect(find.text('Langsung Tampil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submitPretest navigates to ResultPage and displays Pre-Test score', (
    tester,
  ) async {
    await _loadCaptureFonts();
    final edu = Get.put<EducationController>(_TestEducationController());
    Get.put<MainNavController>(MainNavController());
    Get.put<HomeController>(HomeController());
    edu.questions.assignAll([
      QuestionModel(
        id: 1,
        questionText: 'Pertanyaan 1?',
        options: [
          QuestionOption(label: 'A', text: 'Benar'),
          QuestionOption(label: 'B', text: 'Salah'),
        ],
      ),
    ]);
    edu.answers['1'] = 'A';

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final captureKey = GlobalKey();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            initialRoute: Routes.EDUCATION_PRETEST,
            getPages: [
              GetPage(
                name: Routes.EDUCATION_PRETEST,
                page: () => const Scaffold(body: Text('Pre-Test Form')),
              ),
              GetPage(
                name: Routes.EDUCATION_RESULT,
                page: () => RepaintBoundary(
                  key: captureKey,
                  child: const ResultPage(),
                ),
              ),
              GetPage(
                name: Routes.EDUCATION_MODULE_DETAIL,
                page: () => const Scaffold(body: Text('Detail Modul')),
              ),
              GetPage(
                name: Routes.HOME,
                page: () => const Scaffold(body: Text('Beranda')),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.runAsync(() => edu.submitPretest(1));
        await tester.pumpAndSettle();

        expect(Get.currentRoute, Routes.EDUCATION_RESULT);
        expect(find.text('Hasil Pre-Test'), findsOneWidget);
        expect(find.text('80 / 100'), findsWidgets);
        expect(find.text('+25 Poin'), findsOneWidget);
        expect(find.text('Pre-Test Selesai'), findsOneWidget);
        await _captureBoundary(tester, captureKey, 'flip-pretest-light');

        await tester.tap(find.text('Lanjut ke Materi Modul'));
        await tester.pumpAndSettle();
        expect(Get.currentRoute, Routes.EDUCATION_MODULE_DETAIL);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Pre-Test Modul 1 selesai!',
            'data': {'score': 80, 'points_earned': 25},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });

  testWidgets('Post-Test, Period, and BMI flip cards fit 320px at 2.0x in light & dark', (
    tester,
  ) async {
    await _loadCaptureFonts();
    Get.put<EducationController>(_TestEducationController());
    final selfcare = Get.put<SelfcareController>(_TestSelfcareController());
    selfcare.isFemale.value = true;
    selfcare.summaryData.value = {'is_female': true};
    selfcare.lastSavedPeriodPoints.value = 10;
    selfcare.lastSavedPeriodRecord.value = PeriodRecordModel(
      id: 1,
      startDate: '2026-12-01',
      periodDuration: 5,
      cycleLength: 28,
      flowLevel: 'sedang',
      flowColor: 'Merah Terang',
      nrsPainScore: 2,
      symptoms: const ['Kram Perut'],
    );
    selfcare.periodSuccess.value = 'Catatan haid berhasil disimpan. +10 poin.';
    selfcare.bmiResult.value = BmiRecordModel(
      id: 2,
      weightKg: 54,
      heightCm: 162,
      bmiScore: 20.6,
      category: 'Normal',
      advice: 'Pertahankan pola makan seimbang.',
    );
    selfcare.bmiFlipSequence.value = 1;

    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final dark in [false, true]) {
      tester.view.physicalSize = const Size(320, 640);
      final postKey = GlobalKey();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('post-res-$dark'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          initialRoute: '/',
          getPages: [
            GetPage(
              name: '/',
              page: () => const Scaffold(body: SizedBox.shrink()),
            ),
            GetPage(
              name: Routes.EDUCATION_RESULT,
              page: () => RepaintBoundary(
                key: postKey,
                child: const ResultPage(),
              ),
            ),
          ],
        ),
      );
      await tester.pump();
      Get.offNamed(
        Routes.EDUCATION_RESULT,
        arguments: {
          'isPretest': false,
          'isGlobalPosttest': true,
          'data': {
            'pretest_score': 70,
            'posttest_score': 90,
            'n_gain_score': 0.67,
            'effectiveness_category': 'Sedang',
            'points_earned': 50,
          },
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('90 / 100'), findsWidgets);
      expect(find.text('N-Gain: 0.67 (Sedang)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final periodKey = GlobalKey();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('period-res-$dark'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: RepaintBoundary(key: periodKey, child: const PeriodPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('period-saved-flip-card')), findsOneWidget);
      expect(find.text('+10 Poin'), findsOneWidget);
      expect(find.text('Mulai: 1 Dec 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final bmiKey = GlobalKey();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('bmi-res-$dark'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: RepaintBoundary(key: bmiKey, child: const BmiPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bmi-result-flip-1')), findsOneWidget);
      expect(find.text('IMT: 20.6 kg/m²'), findsOneWidget);
      expect(tester.takeException(), isNull);

      if (dark) {
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            key: const ValueKey('period-cap-dark'),
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: RepaintBoundary(key: periodKey, child: const PeriodPage()),
          ),
        );
        await tester.pumpAndSettle();
        await _captureBoundary(tester, periodKey, 'flip-period-dark');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            key: const ValueKey('bmi-cap-dark'),
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: RepaintBoundary(key: bmiKey, child: const BmiPage()),
          ),
        );
        await tester.pumpAndSettle();
        await _captureBoundary(tester, bmiKey, 'flip-bmi-dark');
      }
    }
  });
}
