import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sikera/app/core/constants/api_constants.dart';
import 'package:sikera/app/core/services/local_notification_service.dart';
import 'package:sikera/app/core/services/storage_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/widgets/global_posttest_card.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';
import 'package:sikera/app/modules/profile/profile_controller.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _ScheduledCall {
  const _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String payload;
}

class _ShownCall {
  const _ShownCall({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final String payload;
}

class _FakeNotificationsGateway implements LocalNotificationsGateway {
  _FakeNotificationsGateway({this.launchPayload});

  final String? launchPayload;
  bool permissionGranted = true;
  bool scheduleSucceeds = true;
  bool scheduleIsExact = true;

  int initCount = 0;
  int permissionRequestCount = 0;
  void Function(String? payload)? onTapCallback;
  final List<_ScheduledCall> scheduledCalls = [];
  final List<_ShownCall> shownCalls = [];
  final List<int> cancelledIds = [];

  @override
  Future<String?> init({
    required void Function(String? payload) onNotificationTap,
  }) async {
    initCount++;
    onTapCallback = onNotificationTap;
    return launchPayload;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequestCount++;
    return permissionGranted;
  }

  @override
  Future<({bool scheduled, bool isExact})> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String payload,
  }) async {
    scheduledCalls.add(
      _ScheduledCall(
        id: id,
        title: title,
        body: body,
        scheduledAt: scheduledAt,
        payload: payload,
      ),
    );
    return (scheduled: scheduleSucceeds, isExact: scheduleIsExact);
  }

  @override
  Future<bool> showNow({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    shownCalls.add(
      _ShownCall(id: id, title: title, body: body, payload: payload),
    );
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}

class _TestEducationController extends EducationController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _TestHomeController extends HomeController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _TestProfileController extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  group('GlobalPosttestStatus.targetDeviceUnlockAt & displayUnlockAt', () {
    test('derives exact local unlock time when device clock matches server', () {
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      final unlockUtc = DateTime.utc(2026, 12, 18, 6, 30, 0);
      final status = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 3,
          'completed_modules': 3,
          'all_modules_completed': true,
          'all_modules_completed_at': '2026-12-18T03:30:00Z',
          'posttest_available_at': '2026-12-18T06:30:00Z',
          'unlock_delay_hours': 3,
          'is_posttest_unlocked': false,
          'has_completed_posttest': false,
        },
        serverTime: now,
        syncedAt: now,
      );

      expect(status.targetDeviceUnlockAt(now), unlockUtc.toLocal());
      expect(status.displayUnlockAt(now), unlockUtc.toLocal());
    });

    test('adjusts scheduled OS alarm time for device-vs-server clock skew', () {
      final deviceNow = DateTime.utc(2026, 12, 18, 11, 0, 0).toLocal();
      final serverTime = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      final status = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 4,
          'completed_modules': 4,
          'all_modules_completed': true,
          'all_modules_completed_at': '2026-12-18 03:50:00',
          'available_at': '2026-12-18 04:15:00',
          'unlock_delay_minutes': 25,
          'is_unlocked': false,
          'has_posttest': false,
        },
        serverTime: serverTime,
        syncedAt: deviceNow,
      );

      final target = status.targetDeviceUnlockAt(deviceNow);
      expect(target, isNotNull);
      expect(target!.isAfter(deviceNow), isTrue);
      expect(target.difference(deviceNow), const Duration(minutes: 15));
      expect(
        status.displayUnlockAt(deviceNow),
        DateTime.utc(2026, 12, 18, 4, 15, 0).toLocal(),
      );
    });

    test('derives unlock time from remaining_seconds when available_at is absent', () {
      final syncedAt = DateTime(2026, 12, 18, 10, 0, 0);
      final status = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 2,
          'completed_modules': 2,
          'all_modules_completed': true,
          'remaining_seconds': 600,
          'is_unlocked': false,
        },
        syncedAt: syncedAt,
      );

      expect(
        status.targetDeviceUnlockAt(syncedAt),
        syncedAt.add(const Duration(minutes: 10)),
      );
    });

    test('returns null when incomplete, unlocked, waiting server unlock, completed, or unsynced', () {
      final now = DateTime(2026, 12, 18, 10, 0, 0);

      const incomplete = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 1,
        allModulesCompleted: false,
      );
      expect(incomplete.targetDeviceUnlockAt(now), isNull);

      final unlocked = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        availableAt: now.add(const Duration(hours: 1)),
        isUnlocked: true,
      );
      expect(unlocked.targetDeviceUnlockAt(now), isNull);

      final waitingServerUnlock = GlobalPosttestStatus.fromJson(
        {
          'total_modules': 2,
          'completed_modules': 2,
          'all_modules_completed': true,
          'available_at': '2026-12-17T02:00:00Z',
          'is_unlocked': false,
        },
        serverTime: DateTime.utc(2026, 12, 18, 3, 0, 0).toLocal(),
        syncedAt: now,
      );
      expect(waitingServerUnlock.isWaitingServerUnlock, isTrue);
      expect(waitingServerUnlock.targetDeviceUnlockAt(now), isNull);

      final completed = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        availableAt: now.add(const Duration(hours: 1)),
        hasCompletedPosttest: true,
      );
      expect(completed.targetDeviceUnlockAt(now), isNull);

      const unsynced = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
      );
      expect(unsynced.hasKnownSchedule, isFalse);
      expect(unsynced.targetDeviceUnlockAt(now), isNull);
    });
  });

  group('LocalNotificationService & EducationController scheduling', () {
    late _FakeNotificationsGateway gateway;

    setUp(() async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        'auth_token': 'student-token',
        'auth_user_json': jsonEncode({
          'id': 77,
          'name': 'Rani Mahasiswa',
          'role': 'student',
        }),
        'terms_privacy_accepted_77': true,
      });
      await StorageService.init();
      gateway = _FakeNotificationsGateway();
      LocalNotificationService.instance.setGatewayForTesting(gateway);
    });

    tearDown(() {
      LocalNotificationService.instance.resetForTesting();
      Get.reset();
    });

    test('schedules local notification from countdown clock time, deduplicates, and reschedules when server updates time', () async {
      final edu = _TestEducationController();
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      edu.nowProvider = () => now;
      Get.put<EducationController>(edu);

      var availableAtIso = '2026-12-18T06:00:00Z';
      await http.runWithClient(
        () async {
          await edu.fetchGlobalPosttestStatus(forceRefresh: true);
          expect(gateway.scheduledCalls.length, 1);
          final firstCall = gateway.scheduledCalls.first;
          expect(
            firstCall.id,
            LocalNotificationService.posttestUnlockNotificationId,
          );
          expect(
            firstCall.scheduledAt,
            DateTime.utc(2026, 12, 18, 6, 0, 0).toLocal(),
          );
          final expectedClock = DateFormat('d MMM yyyy, HH.mm')
              .format(DateTime.utc(2026, 12, 18, 6, 0, 0).toLocal());
          expect(firstCall.body, contains(expectedClock));
          expect(firstCall.title.contains('\u2014'), isFalse);
          expect(firstCall.body.contains('\u2014'), isFalse);
          expect(edu.isPosttestReminderScheduled.value, isTrue);
          expect(
            edu.scheduledPosttestReminderAt.value,
            DateTime.utc(2026, 12, 18, 6, 0, 0).toLocal(),
          );

          // Repeated sync with same schedule should deduplicate and not re-schedule.
          await edu.fetchGlobalPosttestStatus(forceRefresh: true);
          expect(gateway.scheduledCalls.length, 1);

          // Server updates unlock schedule by +30 minutes -> must reschedule.
          availableAtIso = '2026-12-18T06:30:00Z';
          await edu.fetchGlobalPosttestStatus(forceRefresh: true);
          expect(gateway.scheduledCalls.length, 2);
          expect(
            gateway.scheduledCalls.last.scheduledAt,
            DateTime.utc(2026, 12, 18, 6, 30, 0).toLocal(),
          );
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith(ApiConstants.globalPosttestStatus)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'total_modules': 2,
                  'completed_modules': 2,
                  'all_modules_completed': true,
                  'all_modules_completed_at': '2026-12-18T03:00:00Z',
                  'posttest_available_at': availableAtIso,
                  'is_posttest_unlocked': false,
                  'has_completed_posttest': false,
                },
              }),
              200,
              headers: {'date': 'Fri, 18 Dec 2026 04:00:00 GMT'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
    });

    test('cancels notification on completion, incomplete modules, admin account, and logout', () async {
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      final waiting = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        availableAt: now.add(const Duration(hours: 2)),
        serverTime: now,
        syncedAt: now,
        isFromServer: true,
        hasExplicitUnlockFlag: true,
      );

      final scheduled = await LocalNotificationService.instance
          .syncPosttestCountdown(waiting, now: now);
      expect(scheduled.isScheduled, isTrue);
      expect(gateway.scheduledCalls.length, 1);

      // Completed status cancels pending notification.
      final completedState = await LocalNotificationService.instance
          .syncPosttestCountdown(
            waiting.copyWith(hasCompletedPosttest: true),
            now: now,
          );
      expect(completedState.isScheduled, isFalse);
      expect(
        gateway.cancelledIds,
        contains(LocalNotificationService.posttestUnlockNotificationId),
      );
      expect(StorageService.getScheduledPosttestUnlockAt(), isNull);

      // Re-schedule, then revert to incomplete modules -> cancels.
      await LocalNotificationService.instance.syncPosttestCountdown(
        waiting,
        now: now,
      );
      final cancelCountBeforeIncomplete = gateway.cancelledIds.length;
      await LocalNotificationService.instance.syncPosttestCountdown(
        waiting.copyWith(allModulesCompleted: false, completedModules: 1),
        now: now,
      );
      expect(gateway.cancelledIds.length, cancelCountBeforeIncomplete + 1);

      // Logout via HomeController & ProfileController cancels notification before clearing auth.
      await LocalNotificationService.instance.syncPosttestCountdown(
        waiting,
        now: now,
      );
      expect(StorageService.getScheduledPosttestUnlockAt(), isNotNull);

      await http.runWithClient(
        () async {
          final home = _TestHomeController();
          await home.logout();
          expect(StorageService.hasToken, isFalse);
          expect(
            gateway.cancelledIds.last,
            LocalNotificationService.posttestUnlockNotificationId,
          );

          // Re-login and test ProfileController.logout too.
          await StorageService.setToken('student-token');
          await StorageService.setUserJson(
            jsonEncode({'id': 77, 'name': 'Rani', 'role': 'student'}),
          );
          await LocalNotificationService.instance.syncPosttestCountdown(
            waiting,
            now: now,
          );
          final cancelCountBeforeProfileLogout = gateway.cancelledIds.length;
          final profile = _TestProfileController();
          await profile.logout();
          expect(
            gateway.cancelledIds.length,
            cancelCountBeforeProfileLogout + 1,
          );
          expect(StorageService.hasToken, isFalse);
        },
        () => MockClient((request) async => http.Response('{}', 200)),
      );

      // Admin user never schedules student post-test notifications.
      await StorageService.setToken('admin-token');
      await StorageService.setUserJson(
        jsonEncode({'id': 1, 'name': 'Admin', 'role': 'admin'}),
      );
      final schedulesBeforeAdmin = gateway.scheduledCalls.length;
      final adminState = await LocalNotificationService.instance
          .syncPosttestCountdown(waiting, now: now);
      expect(adminState.isScheduled, isFalse);
      expect(gateway.scheduledCalls.length, schedulesBeforeAdmin);
    });

    test('handles early server unlock by cancelling future alarm and firing immediate notification once', () async {
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      final waiting = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        availableAt: now.add(const Duration(hours: 3)),
        serverTime: now,
        syncedAt: now,
        isFromServer: true,
        hasExplicitUnlockFlag: true,
      );

      await LocalNotificationService.instance.syncPosttestCountdown(
        waiting,
        now: now,
      );
      expect(gateway.scheduledCalls.length, 1);
      expect(gateway.shownCalls, isEmpty);

      // Admin unlocks early while alarm was still 3 hours in the future.
      final unlockedEarly = waiting.copyWith(isUnlocked: true);
      final state = await LocalNotificationService.instance
          .syncPosttestCountdown(unlockedEarly, now: now.add(const Duration(minutes: 5)));
      expect(state.isScheduled, isFalse);
      expect(
        gateway.cancelledIds,
        contains(LocalNotificationService.posttestUnlockNotificationId),
      );
      expect(gateway.shownCalls.length, 1);
      expect(gateway.shownCalls.first.title, 'Post-Test Akhir Sudah Terbuka');

      // Re-syncing unlocked state does not fire duplicate immediate notification.
      await LocalNotificationService.instance.syncPosttestCountdown(
        unlockedEarly,
        now: now.add(const Duration(minutes: 6)),
      );
      expect(gateway.shownCalls.length, 1);
    });

    test('toggling reminder off persists disabled preference across syncs and handles permission denial', () async {
      final edu = _TestEducationController();
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      edu.nowProvider = () => now;
      Get.put<EducationController>(edu);

      final waiting = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        availableAt: now.add(const Duration(hours: 2)),
        serverTime: now,
        syncedAt: now,
        isFromServer: true,
        hasExplicitUnlockFlag: true,
      );

      await edu.applyServerPosttestStatus(waiting, serverTime: now, syncedAt: now);
      expect(edu.isPosttestReminderEnabled.value, isTrue);
      expect(edu.isPosttestReminderScheduled.value, isTrue);
      expect(gateway.scheduledCalls.length, 1);

      // Toggle OFF -> cancels and persists disabled state across re-sync.
      await edu.togglePosttestReminder();
      expect(edu.isPosttestReminderEnabled.value, isFalse);
      expect(edu.isPosttestReminderScheduled.value, isFalse);
      expect(StorageService.posttestReminderEnabled, isFalse);

      await edu.applyServerPosttestStatus(waiting, serverTime: now, syncedAt: now);
      expect(edu.isPosttestReminderEnabled.value, isFalse);
      expect(edu.isPosttestReminderScheduled.value, isFalse);
      expect(gateway.scheduledCalls.length, 1);

      // Permission denied when re-enabling -> stays unscheduled.
      gateway.permissionGranted = false;
      final deniedState = await LocalNotificationService.instance
          .togglePosttestReminder(waiting, now: now);
      expect(deniedState.isEnabled, isTrue);
      expect(deniedState.isScheduled, isFalse);
      expect(gateway.scheduledCalls.length, 1);

      // Permission granted -> reschedules for countdown unlock time.
      gateway.permissionGranted = true;
      await edu.togglePosttestReminder();
      expect(edu.isPosttestReminderEnabled.value, isTrue);
      expect(edu.isPosttestReminderScheduled.value, isTrue);
      expect(gateway.scheduledCalls.length, 2);
    });

    test('cold-start launch payload records pending navigation and consumes once', () async {
      final launchGateway = _FakeNotificationsGateway(
        launchPayload: jsonEncode({'type': 'global_posttest'}),
      );
      LocalNotificationService.instance.setGatewayForTesting(launchGateway);

      await LocalNotificationService.instance.init();
      expect(
        LocalNotificationService.instance.consumePendingPosttestNavigation(),
        isTrue,
      );
      expect(
        LocalNotificationService.instance.consumePendingPosttestNavigation(),
        isFalse,
      );
    });
  });

  group('Notification tap navigation & GlobalPosttestCard reminder UI', () {
    late _FakeNotificationsGateway gateway;

    setUp(() async {
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        'auth_token': 'student-token',
        'auth_user_json': jsonEncode({
          'id': 88,
          'name': 'Nadia Mahasiswa',
          'role': 'student',
        }),
        'terms_privacy_accepted_88': true,
      });
      await StorageService.init();
      gateway = _FakeNotificationsGateway();
      LocalNotificationService.instance.setGatewayForTesting(gateway);
    });

    tearDown(() {
      LocalNotificationService.instance.resetForTesting();
      Get.reset();
    });

    testWidgets('warm notification tap switches to Edukasi tab and opens Global Post-Test when available', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 18, 4, 0, 0).toLocal();
      final nav = Get.put<MainNavController>(MainNavController());
      final edu = _TestEducationController()..nowProvider = () => now;
      Get.put<EducationController>(edu);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: Routes.HOME,
          getPages: [
            GetPage(
              name: Routes.HOME,
              page: () => const Scaffold(body: Text('Home Shell')),
            ),
            GetPage(
              name: Routes.EDUCATION_POSTTEST,
              page: () => const Scaffold(body: Text('Global Posttest Page')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await http.runWithClient(
        () async {
          await LocalNotificationService.instance.handleNotificationTap(
            jsonEncode({'type': 'global_posttest'}),
          );
          await tester.pumpAndSettle();

          expect(nav.currentIndex.value, 1);
          expect(Get.currentRoute, Routes.EDUCATION_POSTTEST);
          expect(find.text('Global Posttest Page'), findsOneWidget);
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith(ApiConstants.globalPosttestStatus)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'total_modules': 2,
                  'completed_modules': 2,
                  'all_modules_completed': true,
                  'posttest_available_at': '2026-12-18T03:00:00Z',
                  'is_posttest_unlocked': true,
                  'has_completed_posttest': false,
                },
              }),
              200,
              headers: {'date': 'Fri, 18 Dec 2026 04:00:00 GMT'},
            );
          }
          if (request.url.path.endsWith(ApiConstants.globalPosttest)) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'questions': []},
              }),
              200,
              headers: {'date': 'Fri, 18 Dec 2026 04:00:00 GMT'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
    });

    testWidgets('GlobalPosttestCard reminder UI renders cleanly at 320x640 with 2x text scale in light and dark themes and triggers toggle', (
      tester,
    ) async {
      final now = DateTime(2026, 12, 18, 10, 0, 0);
      final unlockAt = DateTime(2026, 12, 18, 14, 30, 0);
      final waitingStatus = GlobalPosttestStatus(
        totalModules: 2,
        completedModules: 2,
        allModulesCompleted: true,
        allModulesCompletedAt: now.subtract(const Duration(minutes: 30)),
        availableAt: unlockAt,
        delayDuration: const Duration(hours: 5),
        serverTime: now,
        syncedAt: now,
        isFromServer: true,
        hasExplicitUnlockFlag: true,
      );

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var toggleCount = 0;
      for (final isDark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: GlobalPosttestCard(
                  status: waitingStatus,
                  now: now,
                  onStartPosttest: () {},
                  isReminderEnabled: true,
                  isReminderScheduled: true,
                  scheduledReminderAt: unlockAt,
                  onToggleReminder: () => toggleCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Pengingat lokal aktif untuk'),
          findsOneWidget,
        );
        final toggleBtn = find.byKey(
          const ValueKey('posttest-toggle-reminder-btn'),
        );
        expect(toggleBtn, findsOneWidget);
        expect(find.text('Matikan Pengingat'), findsOneWidget);
        expect(tester.getSize(toggleBtn).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      }

      final toggleFinder = find.byKey(
        const ValueKey('posttest-toggle-reminder-btn'),
      );
      await tester.ensureVisible(toggleFinder);
      await tester.pumpAndSettle();
      await tester.tap(toggleFinder);
      await tester.pump();
      expect(toggleCount, 1);

      // Disabled state renders enable CTA cleanly without overflow.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: GlobalPosttestCard(
                status: waitingStatus,
                now: now,
                onStartPosttest: () {},
                isReminderEnabled: false,
                isReminderScheduled: false,
                onToggleReminder: () => toggleCount++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pengingat lokal Post-Test dimatikan.'), findsOneWidget);
      expect(find.text('Ingatkan Saat Terbuka'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
