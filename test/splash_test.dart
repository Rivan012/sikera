import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/modules/splash/splash_page.dart';
import 'package:sikera/app/routes/app_pages.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Splash shows logo and animated loading bar, dark=$dark', (
      tester,
    ) async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues(
        dark
            ? {
                'auth_token': 'test-token',
                'auth_user_json': '{"id":1}',
                'terms_privacy_accepted_1': true,
              }
            : {'onboarding_completed': true},
      );
      await StorageService.init();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(Get.reset);

      final capture = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('splash-app-$dark'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: RepaintBoundary(key: capture, child: const SplashPage()),
          getPages: [
            GetPage(
              name: Routes.HOME,
              page: () => const Scaffold(body: Text('Home test')),
            ),
            GetPage(
              name: Routes.LOGIN,
              page: () => const Scaffold(body: Text('Login test')),
            ),
          ],
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/logo/sikera_logo_putih.png'),
          capture.currentContext!,
        ),
      );
      await tester.pump(const Duration(milliseconds: 1300));

      final background =
          tester.widget<Container>(find.byType(Container).first).decoration
              as BoxDecoration;
      expect(
        background.color,
        dark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
      );

      final logo = find.byKey(const ValueKey('splash-logo'));
      final bar = find.byKey(const ValueKey('splash-loading-bar'));
      expect(logo, findsOneWidget);
      expect(bar, findsOneWidget);
      expect(find.byType(Text), findsNothing);

      expect(
        tester.getTopLeft(bar).dy,
        greaterThan(tester.getBottomLeft(logo).dy),
      );

      final progressWidget = tester.widget<LinearProgressIndicator>(bar);
      expect(progressWidget.value, isNotNull);
      expect(progressWidget.value!, greaterThan(0.0));
      expect(progressWidget.value!, lessThan(1.0));
      expect(tester.takeException(), isNull);

      if (Platform.environment['SIKERA_CAPTURE_SPLASH'] == '1') {
        await tester.runAsync(() async {
          final image =
              await (capture.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory('build').create(recursive: true);
          await File(
            'build/splash-review-${dark ? 'dark' : 'light'}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(dark ? 'Home test' : 'Login test'), findsOneWidget);
    });
  }

  testWidgets('Splash fits narrow/landscape viewports and reduced motion', (
    tester,
  ) async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await StorageService.init();
    addTearDown(Get.reset);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(320, 640), const Size(844, 390)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey('splash-size-${size.width}-${size.height}'),
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const SplashPage(),
          getPages: [
            GetPage(
              name: Routes.LOGIN,
              page: () => const Scaffold(body: Text('Login test')),
            ),
          ],
        ),
      );
      await tester.pump();
      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('splash-loading-bar')),
      );
      expect(bar.value, 1.0);
      expect(tester.takeException(), isNull);
    }

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Login test'), findsOneWidget);
  });
}
