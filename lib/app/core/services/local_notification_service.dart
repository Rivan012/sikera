import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/module_model.dart';
import '../../data/models/user_model.dart';
import '../../modules/education/education_controller.dart';
import '../../modules/main_nav/main_nav_controller.dart';
import '../../routes/app_pages.dart';
import 'storage_service.dart';

class PosttestReminderState {
  const PosttestReminderState({
    required this.isEnabled,
    required this.isScheduled,
    required this.scheduledAt,
  });

  final bool isEnabled;
  final bool isScheduled;
  final DateTime? scheduledAt;
}

abstract class LocalNotificationsGateway {
  Future<String?> init({
    required void Function(String? payload) onNotificationTap,
  });

  Future<bool> requestPermission();

  Future<({bool scheduled, bool isExact})> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String payload,
  });

  Future<bool> showNow({
    required int id,
    required String title,
    required String body,
    required String payload,
  });

  Future<void> cancel(int id);
}

class _NoOpNotificationsGateway implements LocalNotificationsGateway {
  const _NoOpNotificationsGateway();

  @override
  Future<String?> init({
    required void Function(String? payload) onNotificationTap,
  }) async => null;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<({bool scheduled, bool isExact})> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String payload,
  }) async => (scheduled: false, isExact: false);

  @override
  Future<bool> showNow({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async => false;

  @override
  Future<void> cancel(int id) async {}
}

class _PluginNotificationsGateway implements LocalNotificationsGateway {
  _PluginNotificationsGateway()
    : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  static bool _timeZonesInitialized = false;

  static const String _channelId = 'sikera_posttest_countdown';
  static const String _channelName = 'Jadwal Post-Test Akhir';
  static const String _channelDescription =
      'Pengingat saat masa tunggu Post-Test Akhir selesai dan siap dikerjakan.';

  NotificationDetails _buildNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        color: Color(0xFF0077B6),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
      linux: LinuxNotificationDetails(
        defaultActionName: 'Buka Post-Test Akhir',
      ),
      windows: WindowsNotificationDetails(),
    );
  }

  void _ensureTimeZonesInitialized() {
    if (_timeZonesInitialized) return;
    tz_data.initializeTimeZones();
    _timeZonesInitialized = true;
  }

  @override
  Future<String?> init({
    required void Function(String? payload) onNotificationTap,
  }) async {
    _ensureTimeZonesInitialized();
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentAlert: true,
          defaultPresentBadge: true,
          defaultPresentSound: true,
          defaultPresentBanner: true,
          defaultPresentList: true,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentAlert: true,
          defaultPresentBadge: true,
          defaultPresentSound: true,
          defaultPresentBanner: true,
          defaultPresentList: true,
        ),
        linux: LinuxInitializationSettings(
          defaultActionName: 'Buka Post-Test Akhir',
        ),
        windows: WindowsInitializationSettings(
          appName: 'SIKERA',
          appUserModelId: 'Com.Sikera.App',
          guid: '7a9e4c12-5d3b-4f8a-9c21-6e8b1d4f0a35',
        ),
      );

      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTap(response.payload);
        },
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        return launchDetails?.notificationResponse?.payload;
      }
    } catch (_) {
      // Abaikan kegagalan inisialisasi pada platform yang belum mendukung.
    }
    return null;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? true;
      }

      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macos != null) {
        final granted = await macos.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<({bool scheduled, bool isExact})> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String payload,
  }) async {
    _ensureTimeZonesInitialized();
    final targetUtc = tz.TZDateTime.from(scheduledAt.toUtc(), tz.UTC);
    final details = _buildNotificationDetails();

    var useExact = true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final canExact = await android.canScheduleExactNotifications();
        if (canExact == false) {
          useExact = false;
        }
      }
    } catch (_) {
      useExact = false;
    }

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: targetUtc,
        notificationDetails: details,
        androidScheduleMode: useExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
      return (scheduled: true, isExact: useExact);
    } on PlatformException {
      if (!useExact) {
        return (scheduled: false, isExact: false);
      }
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: targetUtc,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
        return (scheduled: true, isExact: false);
      } catch (_) {
        return (scheduled: false, isExact: false);
      }
    } catch (_) {
      return (scheduled: false, isExact: false);
    }
  }

  @override
  Future<bool> showNow({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _buildNotificationDetails(),
        payload: payload,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }
}

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  static const int posttestUnlockNotificationId = 1001;
  static const String _payloadTypeGlobalPosttest = 'global_posttest';
  static const Duration _rescheduleTolerance = Duration(seconds: 5);

  LocalNotificationsGateway? _customGateway;
  LocalNotificationsGateway? _activeGateway;
  bool _initialized = false;
  bool _pendingPosttestNavigation = false;

  bool _isTestOrUnsupportedEnvironment() {
    if (kIsWeb) return true;
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      return bindingName.contains('TestWidgetsFlutterBinding') ||
          bindingName.contains('AutomatedTestWidgetsFlutterBinding') ||
          bindingName.contains('LiveTestWidgetsFlutterBinding');
    } catch (_) {
      return true;
    }
  }

  LocalNotificationsGateway get _gateway {
    if (_customGateway != null) return _customGateway!;
    if (_activeGateway != null) return _activeGateway!;
    if (_isTestOrUnsupportedEnvironment()) {
      return const _NoOpNotificationsGateway();
    }
    _activeGateway = _PluginNotificationsGateway();
    return _activeGateway!;
  }

  @visibleForTesting
  void setGatewayForTesting(LocalNotificationsGateway? gateway) {
    _customGateway = gateway;
    _initialized = false;
    _pendingPosttestNavigation = false;
  }

  @visibleForTesting
  void resetForTesting() {
    _customGateway = null;
    _activeGateway = null;
    _initialized = false;
    _pendingPosttestNavigation = false;
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final launchPayload = await _gateway.init(
      onNotificationTap: (payload) {
        unawaited(handleNotificationTap(payload));
      },
    );
    if (isGlobalPosttestPayload(launchPayload)) {
      _pendingPosttestNavigation = true;
    }
  }

  bool consumePendingPosttestNavigation() {
    final pending = _pendingPosttestNavigation;
    _pendingPosttestNavigation = false;
    return pending;
  }

  bool isGlobalPosttestPayload(String? rawPayload) {
    if (rawPayload == null || rawPayload.trim().isEmpty) return false;
    final trimmed = rawPayload.trim();
    if (trimmed == _payloadTypeGlobalPosttest) return true;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['type'] == _payloadTypeGlobalPosttest) {
        return true;
      }
    } catch (_) {}
    return false;
  }

  bool _isCurrentUserAdmin() {
    final raw = StorageService.getUserJson();
    if (raw == null || raw.trim().isEmpty) return false;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserModel.fromJson(decoded).isAdmin;
      }
    } catch (_) {}
    return false;
  }

  String _formatClock(DateTime dateTime) {
    return DateFormat('d MMM yyyy, HH.mm').format(dateTime.toLocal());
  }

  String _buildPayload(DateTime unlockAt) {
    return jsonEncode({
      'type': _payloadTypeGlobalPosttest,
      'account_id': StorageService.currentAccountId,
      'unlock_at': unlockAt.toUtc().toIso8601String(),
    });
  }

  Future<PosttestReminderState> syncPosttestCountdown(
    GlobalPosttestStatus status, {
    required DateTime now,
    bool forceReschedule = false,
    bool requestPermissionIfNeeded = true,
  }) async {
    if (!StorageService.hasToken || _isCurrentUserAdmin()) {
      await cancelPosttestNotifications();
      return const PosttestReminderState(
        isEnabled: false,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    await init();
    final enabled = StorageService.posttestReminderEnabled;
    final availability = status.availabilityAt(now);

    if (availability == PosttestAvailability.completed ||
        availability == PosttestAvailability.lockedIncompleteModules) {
      await cancelPosttestNotifications();
      return PosttestReminderState(
        isEnabled: enabled,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    if (availability == PosttestAvailability.available) {
      final prevScheduled = StorageService.getScheduledPosttestUnlockAt();
      final wasExact = StorageService.isScheduledPosttestExact;
      await StorageService.clearScheduledPosttestUnlockAt();

      if (prevScheduled != null) {
        await _gateway.cancel(posttestUnlockNotificationId);
        final shouldShowImmediate =
            enabled && (prevScheduled.isAfter(now) || !wasExact);
        if (shouldShowImmediate) {
          final lastNotified = StorageService.getLastNotifiedPosttestUnlockAt();
          final alreadyNotified =
              lastNotified != null &&
              prevScheduled.difference(lastNotified).abs() <=
                  const Duration(minutes: 1);
          if (!alreadyNotified) {
            final shown = await _gateway.showNow(
              id: posttestUnlockNotificationId,
              title: 'Post-Test Akhir Sudah Terbuka',
              body:
                  'Masa tunggu telah selesai. Buka SIKERA untuk mengerjakan Post-Test Akhir sekarang.',
              payload: _buildPayload(now),
            );
            if (shown) {
              await StorageService.setLastNotifiedPosttestUnlockAt(
                prevScheduled,
              );
            }
          }
        }
      }

      return PosttestReminderState(
        isEnabled: enabled,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    final deviceUnlockAt = status.targetDeviceUnlockAt(now);
    final displayTime = status.displayUnlockAt(now);
    if (deviceUnlockAt == null || displayTime == null) {
      if (status.isWaitingServerUnlock) {
        await cancelPosttestNotifications();
      }
      return PosttestReminderState(
        isEnabled: enabled,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    if (!enabled) {
      await cancelPosttestNotifications();
      return const PosttestReminderState(
        isEnabled: false,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    final prevScheduled = StorageService.getScheduledPosttestUnlockAt();
    if (!forceReschedule &&
        prevScheduled != null &&
        prevScheduled.isAfter(now) &&
        prevScheduled.difference(deviceUnlockAt).abs() <=
            _rescheduleTolerance) {
      return PosttestReminderState(
        isEnabled: true,
        isScheduled: true,
        scheduledAt: displayTime,
      );
    }

    if (requestPermissionIfNeeded) {
      final granted = await _gateway.requestPermission();
      if (!granted) {
        await StorageService.clearScheduledPosttestUnlockAt();
        return const PosttestReminderState(
          isEnabled: true,
          isScheduled: false,
          scheduledAt: null,
        );
      }
    }

    final formattedTime = _formatClock(displayTime);
    final outcome = await _gateway.schedule(
      id: posttestUnlockNotificationId,
      title: 'Post-Test Akhir Sudah Terbuka',
      body:
          'Masa tunggu hingga $formattedTime telah selesai. Buka SIKERA untuk mengerjakan Post-Test Akhir.',
      scheduledAt: deviceUnlockAt,
      payload: _buildPayload(deviceUnlockAt),
    );

    if (outcome.scheduled) {
      await StorageService.setScheduledPosttestUnlockAt(deviceUnlockAt);
      await StorageService.setScheduledPosttestExact(outcome.isExact);
      return PosttestReminderState(
        isEnabled: true,
        isScheduled: true,
        scheduledAt: displayTime,
      );
    }

    await StorageService.clearScheduledPosttestUnlockAt();
    return const PosttestReminderState(
      isEnabled: true,
      isScheduled: false,
      scheduledAt: null,
    );
  }

  Future<PosttestReminderState> togglePosttestReminder(
    GlobalPosttestStatus status, {
    required DateTime now,
  }) async {
    final currentlyScheduled =
        StorageService.posttestReminderEnabled &&
        StorageService.getScheduledPosttestUnlockAt() != null;
    if (currentlyScheduled) {
      await StorageService.setPosttestReminderEnabled(false);
      await cancelPosttestNotifications();
      return const PosttestReminderState(
        isEnabled: false,
        isScheduled: false,
        scheduledAt: null,
      );
    }

    await StorageService.setPosttestReminderEnabled(true);
    return syncPosttestCountdown(
      status,
      now: now,
      forceReschedule: true,
      requestPermissionIfNeeded: true,
    );
  }

  Future<void> cancelPosttestNotifications({
    bool clearStoredSchedule = true,
  }) async {
    await _gateway.cancel(posttestUnlockNotificationId);
    if (clearStoredSchedule) {
      await StorageService.clearScheduledPosttestUnlockAt();
    }
  }

  Future<void> handleNotificationTap(String? rawPayload) async {
    if (!isGlobalPosttestPayload(rawPayload)) return;
    final currentRoute = Get.currentRoute;
    final hasLiveNav =
        Get.key.currentState != null &&
        currentRoute.isNotEmpty &&
        currentRoute != Routes.SPLASH;
    if (!hasLiveNav) {
      _pendingPosttestNavigation = true;
      return;
    }
    await openPosttestDestination();
  }

  Future<void> openPosttestDestination() async {
    if (!StorageService.hasToken ||
        !StorageService.termsPrivacyAccepted ||
        _isCurrentUserAdmin()) {
      return;
    }

    final hasMainNav = Get.isRegistered<MainNavController>();
    if (hasMainNav) {
      Get.find<MainNavController>().changeTab(1);
    }

    final edu = Get.isRegistered<EducationController>()
        ? Get.find<EducationController>()
        : Get.put(EducationController());
    await edu.fetchGlobalPosttestStatus(forceRefresh: true);

    final availability = edu.effectivePosttestStatus.availabilityAt(
      edu.nowProvider(),
    );
    if (availability == PosttestAvailability.available) {
      if (Get.currentRoute != Routes.EDUCATION_POSTTEST) {
        edu.fetchGlobalPosttest();
        Get.toNamed(Routes.EDUCATION_POSTTEST, arguments: const {'global': true});
      }
      return;
    }

    if (!hasMainNav && Get.currentRoute != Routes.EDUCATION_MODULE_LIST) {
      Get.toNamed(Routes.EDUCATION_MODULE_LIST);
    }
  }
}
