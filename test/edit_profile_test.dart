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
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/profile/edit_profile_page.dart';
import 'package:sikera/app/modules/profile/profile_controller.dart';
import 'package:sikera/app/modules/profile/profile_tab.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _TestHomeController extends HomeController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchDashboard({bool forceRefresh = false}) async {}
}

class _TestProfileController extends ProfileController {
  Future<ProfileUpdateResult> Function(Map<String, dynamic> payload)?
  updateHandler;
  final List<Map<String, dynamic>> sentPayloads = [];
  int fetchCalls = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool forceRefresh = false}) async {
    fetchCalls++;
  }

  @override
  Future<ProfileUpdateResult> updateBiodata({
    required String? initials,
    required int usia,
    required String gender,
    required String agama,
    required String prodi,
    required String? fakultas,
    required String pendidikanTerakhir,
  }) async {
    final payload = {
      'initials': initials,
      'usia': usia,
      'gender': gender,
      'agama': agama,
      'prodi': prodi,
      'fakultas': fakultas,
      'pendidikan_terakhir': pendidikanTerakhir,
    };
    sentPayloads.add(payload);
    if (updateHandler != null) return updateHandler!(payload);
    return super.updateBiodata(
      initials: initials,
      usia: usia,
      gender: gender,
      agama: agama,
      prodi: prodi,
      fakultas: fakultas,
      pendidikanTerakhir: pendidikanTerakhir,
    );
  }
}

UserModel _sampleUser() => UserModel(
  id: 7,
  name: 'Aisyah Putri',
  email: 'aisyah@kampus.ac.id',
  nim: 'A1D026045',
  initials: 'AP',
  usia: 20,
  gender: 'P',
  agama: 'Islam',
  prodi: 'Sistem Informasi',
  fakultas: 'Teknik',
  pendidikanTerakhir: 'SMA/SMK/MA/Sederajat',
  points: 120,
  streakDays: 5,
);

void main() {
  group('ProfileController.updateBiodata API contract', () {
    setUp(() async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        'auth_token': 'tok-123',
        'auth_user_json': jsonEncode(_sampleUser().toJson()),
      });
      await StorageService.init();
    });

    tearDown(Get.reset);

    test('PUTs /auth/biodata, syncs storage/home, and maps 422 field errors', () async {
      final home = _TestHomeController();
      Get.put<HomeController>(home);
      final profile = _TestProfileController();
      profile.user.value = _sampleUser();
      Get.put<ProfileController>(profile);

      String? capturedMethod;
      String? capturedPath;
      Map<String, dynamic>? capturedBody;
      var returnValidationError = false;
      var omitUserInResponse = false;

      await http.runWithClient(
        () async {
          final ok = await profile.updateBiodata(
            initials: '  ',
            usia: 21,
            gender: 'L',
            agama: 'Hindu',
            prodi: 'Informatika',
            fakultas: '',
            pendidikanTerakhir: 'Sarjana (S1)',
          );
          expect(ok.success, isTrue);
          expect(capturedMethod, 'PUT');
          expect(capturedPath, endsWith(ApiConstants.updateBiodata));
          expect(capturedBody, {
            'initials': null,
            'usia': 21,
            'gender': 'L',
            'agama': 'Hindu',
            'prodi': 'Informatika',
            'fakultas': null,
            'pendidikan_terakhir': 'Sarjana (S1)',
          });
          expect(profile.user.value?.prodi, 'Informatika');
          expect(profile.user.value?.usia, 21);
          expect(home.currentUser.value?.prodi, 'Informatika');
          expect(
            jsonDecode(StorageService.getUserJson()!)['prodi'],
            'Informatika',
          );

          // Missing user in PUT response falls back to fetchProfile().
          omitUserInResponse = true;
          final fallbackOk = await profile.updateBiodata(
            initials: 'AP',
            usia: 22,
            gender: 'P',
            agama: 'Islam',
            prodi: 'Keperawatan',
            fakultas: 'FKIK',
            pendidikanTerakhir: 'Diploma (D3/D4)',
          );
          expect(fallbackOk.success, isTrue);
          expect(profile.fetchCalls, 1);

          // 422 maps field errors accurately.
          returnValidationError = true;
          final invalid = await profile.updateBiodata(
            initials: 'AP',
            usia: 12,
            gender: 'P',
            agama: 'Islam',
            prodi: '',
            fakultas: 'FKIK',
            pendidikanTerakhir: 'Sarjana (S1)',
          );
          expect(invalid.success, isFalse);
          expect(invalid.fieldErrors['usia'], contains('15'));
          expect(invalid.fieldErrors['prodi'], contains('wajib'));
        },
        () => MockClient((request) async {
          capturedMethod = request.method;
          capturedPath = request.url.path;
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          if (returnValidationError) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Data tidak valid.',
                'errors': {
                  'usia': ['Usia minimal 15 tahun.'],
                  'prodi': ['Program studi wajib diisi.'],
                },
              }),
              422,
            );
          }
          if (omitUserInResponse) {
            return http.Response(
              jsonEncode({'success': true, 'message': 'Tersimpan'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Biodata diperbarui.',
              'data': {
                'user': {
                  ..._sampleUser().toJson(),
                  'initials': null,
                  'usia': 21,
                  'gender': 'L',
                  'agama': 'Hindu',
                  'prodi': 'Informatika',
                  'fakultas': null,
                  'pendidikan_terakhir': 'Sarjana (S1)',
                },
              },
            }),
            200,
          );
        }),
      );
    });
  });

  group('EditProfilePage & ProfileTab integration', () {
    late _TestProfileController profile;

    setUp(() {
      Get.testMode = true;
      profile = _TestProfileController();
      profile.user.value = _sampleUser();
      Get.put<ProfileController>(profile);
    });

    tearDown(Get.reset);

    Future<void> mount(
      WidgetTester tester, {
      Widget? home,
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
          key: ValueKey('edit-profile-$dark-$width-$textScale-${home.runtimeType}'),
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
          home: home ?? const ProfileTab(),
          getPages: [
            GetPage(
              name: Routes.PROFILE_EDIT,
              page: () => const EditProfilePage(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('opens Edit Profil from ProfileTab, validates, maps 422, shows loading, and saves', (
      tester,
    ) async {
      final completer = Completer<ProfileUpdateResult>();
      var callCount = 0;
      profile.updateHandler = (payload) {
        callCount++;
        if (callCount == 1) return completer.future;
        profile.user.value = UserModel(
          id: 7,
          name: 'Aisyah Putri',
          email: 'aisyah@kampus.ac.id',
          nim: 'A1D026045',
          initials: payload['initials'] as String?,
          usia: payload['usia'] as int,
          gender: payload['gender'] as String,
          agama: payload['agama'] as String,
          prodi: payload['prodi'] as String,
          fakultas: payload['fakultas'] as String?,
          pendidikanTerakhir: payload['pendidikan_terakhir'] as String,
        );
        return Future.value(
          const ProfileUpdateResult(
            success: true,
            message: 'Biodata berhasil disimpan.',
          ),
        );
      };

      await mount(tester);
      await tester.tap(find.byKey(const ValueKey('profile-edit-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.text('Aisyah Putri'), findsOneWidget);
      expect(find.text('aisyah@kampus.ac.id'), findsOneWidget);
      expect(find.text('A1D026045'), findsOneWidget);

      Future<void> scrollTo(Finder finder) async {
        final pos = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(EditProfilePage),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        final delta = (tester.getCenter(finder).dy - 400).clamp(
          -pos.pixels,
          pos.maxScrollExtent - pos.pixels,
        );
        pos.jumpTo((pos.pixels + delta).clamp(0.0, pos.maxScrollExtent));
        await tester.pumpAndSettle();
      }

      Future<void> tapScrolled(Finder finder) async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await scrollTo(finder);
        await tester.tap(finder);
      }

      // Invalid age -> inline error, no API request.
      final ageField = find.byKey(const ValueKey('edit-profile-age'));
      await tester.enterText(ageField, '12');
      final saveBtn = find.byKey(const ValueKey('edit-profile-save-btn'));
      await tapScrolled(saveBtn);
      await tester.pump();
      expect(
        find.text('Masukkan usia antara 15 dan 40 tahun.'),
        findsOneWidget,
      );
      expect(profile.sentPayloads, isEmpty);

      // Fix age, update prodi, switch gender to L, submit -> loading -> 422.
      await scrollTo(ageField);
      await tester.enterText(ageField, '22');
      final prodiField = find.byKey(const ValueKey('edit-profile-prodi'));
      await scrollTo(prodiField);
      await tester.enterText(prodiField, 'Ilmu Komputer');
      final genderL = find.byKey(const ValueKey('edit-profile-gender-L'));
      await scrollTo(genderL);
      await tester.tap(genderL);
      await tester.pump();

      await tapScrolled(saveBtn);
      await tester.pump();
      expect(find.text('Menyimpan...'), findsOneWidget);

      completer.complete(
        const ProfileUpdateResult(
          success: false,
          message: 'Validasi server gagal.',
          fieldErrors: {'prodi': 'Nama program studi terlalu pendek.'},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nama program studi terlalu pendek.'), findsOneWidget);
      expect(find.byType(EditProfilePage), findsOneWidget);

      // Retry -> succeeds, pops back to ProfileTab, displays updated values.
      await tapScrolled(saveBtn);
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Ilmu Komputer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ilmu Komputer'), findsOneWidget);
      expect(find.text('22 tahun'), findsOneWidget);
      expect(find.text('Laki-laki'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('prompts before discarding unsaved changes', (tester) async {
      await mount(tester);
      await tester.tap(find.byKey(const ValueKey('profile-edit-btn')));
      await tester.pumpAndSettle();

      await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('edit-profile-fakultas'))),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('edit-profile-fakultas')),
        'MIPA',
      );
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);

      await tester.tap(find.text('Lanjut Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsNothing);
    });

    testWidgets('handles non-preset dropdown values without crashing', (
      tester,
    ) async {
      profile.user.value = UserModel(
        id: 8,
        name: 'Raka',
        usia: 21,
        gender: 'L',
        agama: 'Kepercayaan',
        prodi: 'Hukum',
        pendidikanTerakhir: 'Magister (S2)',
      );
      await mount(tester, home: const EditProfilePage());
      expect(find.text('Kepercayaan'), findsOneWidget);
      expect(find.text('Magister (S2)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final dark in [false, true]) {
      testWidgets(
        'fits 320px at 2x text scale in ${dark ? 'dark' : 'light'} theme',
        (tester) async {
          await mount(
            tester,
            home: const EditProfilePage(),
            width: 320,
            height: 640,
            dark: dark,
            textScale: 2.0,
          );
          expect(tester.takeException(), isNull);
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -1800),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  if (Platform.environment['SIKERA_CAPTURE_PROFILE_EDIT'] == '1') {
    testWidgets('Capture edit profile and profile tab review', (tester) async {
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
      for (final dark in [false, true]) {
        for (final entry in [
          ('edit-profile', const EditProfilePage(), 1080.0),
          ('profile-with-edit', const ProfileTab(), 1320.0),
        ]) {
          Get.reset();
          final p = _TestProfileController();
          p.user.value = _sampleUser();
          Get.put<ProfileController>(p);
          final key = GlobalKey();
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(390, entry.$3);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: GetMaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                defaultTransition: Transition.noTransition,
                home: entry.$2,
              ),
            ),
          );
          await tester.pumpAndSettle();
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File(
              'build/${entry.$1}-${dark ? 'dark' : 'light'}.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    });
  }
}
