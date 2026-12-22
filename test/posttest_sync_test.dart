import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sikera/app/core/constants/api_constants.dart';
import 'package:sikera/app/core/services/api_service.dart';
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/modules/admin/admin_assessment_controller.dart';
import 'package:sikera/app/modules/admin/admin_posttest_page.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/widgets/global_posttest_card.dart';

class _TestEducationController extends EducationController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _TestAdminController extends AdminAssessmentController {
  @override
  Future<void> fetchPosttestQuestions({bool forceRefresh = false}) async {}
}

void main() {
  group('ApiService serverTime extraction', () {
    test('extracts serverTime from HTTP Date header and JSON server_time', () async {
      await http.runWithClient(
        () async {
          final fromHeader = await ApiService.get('/posttest/status', auth: false);
          expect(fromHeader.success, isTrue);
          expect(
            fromHeader.serverTime?.toUtc(),
            DateTime.utc(2026, 12, 16, 2, 50, 23),
          );

          final fromJson = await ApiService.get('/health', auth: false);
          expect(fromJson.success, isTrue);
          expect(
            fromJson.serverTime?.toUtc(),
            DateTime.utc(2026, 12, 16, 3, 0, 0),
          );

          final fromForbidden = await ApiService.get('/posttest', auth: false);
          expect(fromForbidden.success, isFalse);
          expect(fromForbidden.statusCode, 403);
          expect(
            fromForbidden.serverTime?.toUtc(),
            DateTime.utc(2026, 12, 16, 2, 50, 23),
          );
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/health')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'timestamp': '2026-12-16T03:00:00Z',
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 02:50:23 GMT'},
            );
          }
          if (request.url.path.endsWith('/posttest')) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Belum terbuka'}),
              403,
              headers: {'date': 'Wed, 16 Dec 2026 02:50:23 GMT'},
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': {}}),
            200,
            headers: {'date': 'Wed, 16 Dec 2026 02:50:23 GMT'},
          );
        }),
      );
    });
  });

  group('GlobalPosttestStatus API sync & clock skew handling', () {
    test('parses naive API datetime strings as UTC and adjusts for device clock skew', () {
      final deviceNow = DateTime.utc(2026, 12, 16, 10, 0, 0).toLocal();
      final serverTime = DateTime.utc(2026, 12, 16, 3, 0, 0).toLocal();

      final status = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 4,
          'completed_modules': 4,
          'all_modules_completed': true,
          'all_modules_completed_at': '2026-12-16 02:55:00',
          'available_at': '2026-12-16 03:05:00',
          'unlock_delay_days': 0,
          'unlock_delay_minutes': 10,
          'is_unlocked': false,
          'has_posttest': false,
        },
        serverTime: serverTime,
        syncedAt: deviceNow,
      );

      // Even though device clock is 7h ahead of server, server clock still has 5 minutes left.
      expect(status.availabilityAt(deviceNow), PosttestAvailability.waitingCooldown);
      expect(status.remainingDuration(deviceNow), const Duration(minutes: 5));
      expect(status.formatRemaining(deviceNow), '5 menit lagi');
      expect(status.formatDelayLabel(titleCase: true), '10 Menit');

      final laterDevice = deviceNow.add(const Duration(minutes: 4, seconds: 20));
      expect(status.formatRemaining(laterDevice), '40 detik lagi');
    });

    test('supports remaining_seconds without available_at and stays locked when server explicitly says is_unlocked false', () {
      final syncLocal = DateTime(2026, 12, 16, 10, 0, 0);
      final fromRemaining = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 4,
          'completed_modules': 4,
          'all_modules_completed': true,
          'remaining_seconds': 90,
          'unlock_delay_minutes': 5,
          'is_unlocked': false,
        },
        syncedAt: syncLocal,
      );

      expect(fromRemaining.remainingDuration(syncLocal), const Duration(seconds: 90));
      expect(fromRemaining.formatRemaining(syncLocal), '1 menit 30 detik lagi');
      expect(
        fromRemaining.remainingDuration(syncLocal.add(const Duration(seconds: 45))),
        const Duration(seconds: 45),
      );

      // When server says is_unlocked: false even though server_time >= available_at, keep locked.
      final serverLockedPastTime = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 4,
          'completed_modules': 4,
          'all_modules_completed': true,
          'all_modules_completed_at': '2026-12-10T02:00:00Z',
          'available_at': '2026-12-13T02:00:00Z',
          'is_unlocked': false,
        },
        serverTime: DateTime.utc(2026, 12, 16, 2, 0, 0).toLocal(),
        syncedAt: syncLocal,
      );

      expect(serverLockedPastTime.isWaitingServerUnlock, isTrue);
      expect(
        serverLockedPastTime.availabilityAt(syncLocal),
        PosttestAvailability.waitingCooldown,
      );
    });

    test('parses live API data.posttest_gate wrapper with is_posttest_unlocked and state', () {
      final now = DateTime.utc(2026, 12, 16, 3, 23, 50).toLocal();
      final readyStatus = GlobalPosttestStatus.fromJson(
        {
          'pretest_average_score': 0,
          'posttest_gate': {
            'state': 'ready',
            'total_modules': 2,
            'completed_modules': 2,
            'total_topics': 3,
            'completed_topics': 3,
            'all_modules_completed': true,
            'all_modules_completed_at': '2026-12-12T00:00:00+00:00',
            'posttest_available_at': '2026-12-15T00:00:00+00:00',
            'is_posttest_unlocked': true,
            'remaining_seconds': 0,
            'delay_days': 3,
            'has_completed_posttest': false,
            'latest_posttest': null,
          },
        },
        serverTime: now,
        syncedAt: now,
      );

      expect(readyStatus.totalModules, 2);
      expect(readyStatus.completedModules, 2);
      expect(readyStatus.allModulesCompleted, isTrue);
      expect(readyStatus.isUnlocked, isTrue);
      expect(readyStatus.hasCompletedPosttest, isFalse);
      expect(readyStatus.delayDays, 3);
      expect(readyStatus.availabilityAt(now), PosttestAvailability.available);
      expect(readyStatus.remainingDuration(now), Duration.zero);

      final waitingStatus = GlobalPosttestStatus.fromJson(
        {
          'pretest_average_score': 75,
          'posttest_gate': {
            'state': 'waiting',
            'total_modules': 2,
            'completed_modules': 2,
            'all_modules_completed': true,
            'all_modules_completed_at': '2026-12-16T00:00:00+00:00',
            'posttest_available_at': '2026-12-19T00:00:00+00:00',
            'is_posttest_unlocked': false,
            'remaining_seconds': 259200,
            'delay_days': 3,
            'has_completed_posttest': false,
          },
        },
        serverTime: DateTime.utc(2026, 12, 16, 0, 0, 0).toLocal(),
        syncedAt: now,
      );

      expect(waitingStatus.isUnlocked, isFalse);
      expect(waitingStatus.availabilityAt(now), PosttestAvailability.waitingCooldown);
      expect(waitingStatus.remainingDuration(now), const Duration(days: 3));
      expect(waitingStatus.formatRemaining(now), '3 hari lagi');
    });
  });

  group('EducationController API synchronization', () {
    setUp(() async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        'auth_token': 'test-token',
        'auth_user_json': jsonEncode({'id': 42, 'name': 'Mahasiswa Uji'}),
        'global_posttest_completed_42': true,
      });
      await StorageService.init();
    });

    tearDown(Get.reset);

    test('does not fabricate local timestamp when /posttest/status fails and clears stale storage when API returns false', () async {
      final edu = _TestEducationController();
      final fixedDeviceNow = DateTime.utc(2026, 12, 16, 15, 0, 0).toLocal();
      edu.nowProvider = () => fixedDeviceNow;
      Get.put<EducationController>(edu);

      var failStatus = true;
      await http.runWithClient(
        () async {
          await edu.fetchModules(forceRefresh: true);
          expect(edu.modules.length, 2);
          expect(edu.posttestStatus.value, isNull);
          expect(edu.posttestStatusError.value, isNotEmpty);
          expect(StorageService.getAllModulesCompletedAt(), isNull);
          expect(edu.effectivePosttestStatus.hasKnownSchedule, isFalse);

          // Now API succeeds with authoritative server state (has_posttest: false, 2h remaining).
          failStatus = false;
          await edu.fetchModules(forceRefresh: true);
          expect(edu.posttestStatusError.value, isEmpty);
          expect(edu.effectivePosttestStatus.hasCompletedPosttest, isFalse);
          expect(StorageService.globalPosttestCompleted, isFalse);
          expect(
            edu.effectivePosttestStatus.availabilityAt(fixedDeviceNow),
            PosttestAvailability.waitingCooldown,
          );
          expect(
            edu.effectivePosttestStatus.remainingDuration(fixedDeviceNow),
            const Duration(hours: 2),
          );
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith(ApiConstants.modules)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'module_number': 1,
                    'title': 'Modul 1',
                    'total_topics': 2,
                    'completed_topics': 2,
                    'progress_percentage': 100,
                    'has_pretest': true,
                    'has_posttest': false,
                  },
                  {
                    'id': 2,
                    'module_number': 2,
                    'title': 'Modul 2',
                    'total_topics': 2,
                    'completed_topics': 2,
                    'progress_percentage': 100,
                    'has_pretest': true,
                    'has_posttest': false,
                  },
                ],
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:00:00 GMT'},
            );
          }
          if (request.url.path.endsWith(ApiConstants.globalPosttestStatus)) {
            if (failStatus) {
              return http.Response(
                jsonEncode({'success': false, 'message': 'Server sibuk'}),
                503,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'total_modules': 2,
                  'completed_modules': 2,
                  'all_modules_completed': true,
                  'all_modules_completed_at': '2026-12-16T02:00:00Z',
                  'available_at': '2026-12-16T05:00:00Z',
                  'unlock_delay_days': 0,
                  'unlock_delay_hours': 3,
                  'is_unlocked': false,
                  'has_posttest': false,
                },
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:00:00 GMT'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
    });

    test('fetchGlobalPosttest refreshes status before opening and syncs on 403 Forbidden', () async {
      final edu = _TestEducationController();
      final now = DateTime.utc(2026, 12, 16, 3, 0, 0).toLocal();
      edu.nowProvider = () => now;
      Get.put<EducationController>(edu);

      // Pretend client held stale isUnlocked = true, then server returns 403 with remaining_seconds.
      edu.posttestStatus.value = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        isUnlocked: true,
      );

      var statusCalls = 0;
      await http.runWithClient(
        () async {
          await edu.fetchGlobalPosttest();
          expect(edu.errorMessage.value, contains('Belum saatnya'));
          expect(statusCalls, 1);
          expect(
            edu.effectivePosttestStatus.availabilityAt(now),
            PosttestAvailability.waitingCooldown,
          );
          expect(
            edu.effectivePosttestStatus.remainingDuration(now),
            const Duration(minutes: 15),
          );
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith(ApiConstants.globalPosttest)) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Belum saatnya mengerjakan Post-Test.',
              }),
              403,
              headers: {'date': 'Wed, 16 Dec 2026 03:00:00 GMT'},
            );
          }
          if (request.url.path.endsWith(ApiConstants.globalPosttestStatus)) {
            statusCalls++;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'total_modules': 2,
                  'completed_modules': 2,
                  'all_modules_completed': true,
                  'remaining_seconds': 900,
                  'unlock_delay_minutes': 15,
                  'is_unlocked': false,
                  'has_posttest': false,
                },
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:00:00 GMT'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
    });

    test('fetchModules + fetchGlobalPosttest work end-to-end with data.posttest_gate payload', () async {
      final edu = _TestEducationController();
      final now = DateTime.utc(2026, 12, 16, 3, 23, 50).toLocal();
      edu.nowProvider = () => now;
      Get.put<EducationController>(edu);

      await http.runWithClient(
        () async {
          await edu.fetchModules(forceRefresh: true);
          expect(edu.posttestStatusError.value, isEmpty);
          expect(edu.effectivePosttestStatus.isUnlocked, isTrue);
          expect(
            edu.effectivePosttestStatus.availabilityAt(now),
            PosttestAvailability.available,
          );

          await edu.fetchGlobalPosttest();
          expect(edu.errorMessage.value, isEmpty);
          expect(edu.questions.length, 1);
          expect(edu.questions.first.questionText, 'Soal Post-Test Live');
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith(ApiConstants.modules)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'module_number': 1,
                    'title': 'Modul 1',
                    'total_topics': 2,
                    'completed_topics': 2,
                    'progress_percentage': 100,
                    'has_pretest': true,
                    'has_posttest': false,
                  },
                  {
                    'id': 2,
                    'module_number': 2,
                    'title': 'Modul 2',
                    'total_topics': 1,
                    'completed_topics': 1,
                    'progress_percentage': 100,
                    'has_pretest': true,
                    'has_posttest': false,
                  },
                ],
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:23:50 GMT'},
            );
          }
          if (request.url.path.endsWith(ApiConstants.globalPosttestStatus)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Status kelayakan Post-Test berhasil dimuat.',
                'data': {
                  'pretest_average_score': 0,
                  'posttest_gate': {
                    'state': 'ready',
                    'total_modules': 2,
                    'completed_modules': 2,
                    'total_topics': 3,
                    'completed_topics': 3,
                    'all_modules_completed': true,
                    'all_modules_completed_at': '2026-12-12T00:00:00+00:00',
                    'posttest_available_at': '2026-12-15T00:00:00+00:00',
                    'is_posttest_unlocked': true,
                    'remaining_seconds': 0,
                    'delay_days': 3,
                    'has_completed_posttest': false,
                    'latest_posttest': null,
                  },
                },
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:23:50 GMT'},
            );
          }
          if (request.url.path.endsWith(ApiConstants.globalPosttest)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'questions': [
                    {
                      'id': 1,
                      'question_text': 'Soal Post-Test Live',
                      'options': [
                        {'label': 'A', 'text': 'Opsi A'},
                        {'label': 'B', 'text': 'Opsi B'},
                      ],
                    },
                  ],
                },
              }),
              200,
              headers: {'date': 'Wed, 16 Dec 2026 03:23:50 GMT'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
    });
  });

  group('GlobalPosttestCard & AdminPosttestPage live countdown and sync states', () {
    setUp(() => Get.testMode = true);
    tearDown(Get.reset);

    testWidgets('GlobalPosttestCard renders syncing, error retry, and ticks down live to unlock sync', (
      tester,
    ) async {
      var retryCount = 0;
      var refreshCount = 0;
      final base = DateTime(2026, 12, 16, 10, 0, 0);
      var currentTime = base;

      final unsyncedStatus = const GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
      );

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Syncing state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: GlobalPosttestCard(
              status: unsyncedStatus,
              now: currentTime,
              isSyncing: true,
              onStartPosttest: () {},
            ),
          ),
        ),
      );
      expect(find.text('Menyinkronkan'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // Sync error state with retry button >= 48px
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: GlobalPosttestCard(
              status: unsyncedStatus,
              now: currentTime,
              syncError: 'Gagal menyinkronkan jadwal Post-Test.',
              onRetrySync: () => retryCount++,
              onStartPosttest: () {},
            ),
          ),
        ),
      );
      expect(find.text('Belum Tersinkron'), findsOneWidget);
      final retryBtn = find.byKey(const ValueKey('posttest-retry-sync-btn'));
      expect(tester.getSize(retryBtn).height, greaterThanOrEqualTo(48));
      await tester.tap(retryBtn);
      await tester.pump();
      expect(retryCount, 1);

      // Live countdown ticker (3 seconds remaining, ticks down, then triggers onRefreshStatus)
      final waitingStatus = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        allModulesCompletedAt: base.subtract(const Duration(seconds: 57)),
        availableAt: base.add(const Duration(seconds: 3)),
        delayDuration: const Duration(minutes: 1),
        serverTime: base,
        syncedAt: base,
        isFromServer: true,
        hasExplicitUnlockFlag: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: GlobalPosttestCard(
              status: waitingStatus,
              now: currentTime,
              nowProvider: () => currentTime,
              enableTicker: true,
              onRefreshStatus: () async {
                refreshCount++;
              },
              onStartPosttest: () {},
            ),
          ),
        ),
      );
      expect(find.text('Menunggu 1 Menit'), findsOneWidget);
      expect(find.textContaining('3 detik lagi'), findsOneWidget);

      currentTime = base.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('2 detik lagi'), findsOneWidget);

      currentTime = base.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 2));
      expect(refreshCount, 1);

      // App resume triggers status sync
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(refreshCount, greaterThanOrEqualTo(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdminPosttestPage displays sub-day server delay label accurately', (
      tester,
    ) async {
      final admin = _TestAdminController();
      admin.posttestDelayDuration.value = const Duration(minutes: 15);
      admin.posttestDelayDays.value = 0;
      Get.put<AdminAssessmentController>(admin);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPosttestPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('15 menit setelah mahasiswa menyelesaikan'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
