import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import '../home/home_controller.dart';
import '../profile/profile_controller.dart';

class EducationController extends GetxController {
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  // Module List
  final modules = <DashboardModuleModel>[].obs;

  // Global Pre-Test Status (1x di awal sebelum Modul 1)
  final pretestStatus = Rxn<GlobalPretestStatus>();
  final isLoadingPretestStatus = false.obs;
  final pretestStatusError = ''.obs;
  final isPretestAlreadyCompleted = false.obs;

  // Global Post-Test Status (disinkronkan dengan endpoint /posttest/status)
  final posttestStatus = Rxn<GlobalPosttestStatus>();
  final isLoadingPosttestStatus = false.obs;
  final posttestStatusError = ''.obs;
  final isPosttestAlreadyCompleted = false.obs;
  final isPosttestReminderEnabled = true.obs;
  final isPosttestReminderScheduled = false.obs;
  final scheduledPosttestReminderAt = Rxn<DateTime>();
  final isTogglingPosttestReminder = false.obs;
  DateTime Function() nowProvider = DateTime.now;
  int _loadingDepth = 0;
  Future<bool>? _posttestStatusInFlight;
  Future<void>? _refreshInFlight;
  int _statusSyncGeneration = 0;
  DateTime? _lastDedicatedStatusSyncAt;

  void _beginLoading() {
    _loadingDepth++;
    isLoading.value = true;
  }

  void _endLoading() {
    if (_loadingDepth > 0) {
      _loadingDepth--;
    }
    if (_loadingDepth == 0) {
      isLoading.value = false;
    }
  }

  // Module Detail
  final currentModule = Rxn<ModuleDetailModel>();

  // Pretest / Posttest
  final questions = <QuestionModel>[].obs;
  final answers = <String, String>{}.obs; // questionId: optionLabel
  final isSubmitting = false.obs;
  final testResult = Rxn<Map<String, dynamic>>();

  // Active Topic & Unified Module Content
  final currentTopic = Rxn<TopicModel>();
  final currentTopicQuiz = Rxn<TopicQuizModel>();
  final unifiedTopics = <TopicModel>[].obs;
  final unifiedTopicQuizzes = <UnifiedTopicQuizEntry>[].obs;
  final activeSubchapterCode = ''.obs;
  final topicLoadWarning = ''.obs;
  final topicLockReason = ModuleLockReason.none.obs;
  final topicLockMessage = ''.obs;
  final topicRequiredModuleId = RxnInt();
  final topicRequiredModuleNumber = RxnInt();
  final isLoadingTopicQuiz = false.obs;
  final topicQuizError = ''.obs;
  final topicQuizAnswers = <String, String>{}.obs;
  final isSubmittingTopicQuiz = false.obs;
  final topicQuizSubmitError = ''.obs;
  final topicQuizResult = Rxn<TopicQuizAttemptResult>();
  final topicQuizAnswersByTopic = <int, Map<String, String>>{}.obs;
  final topicQuizResultsByTopic = <int, TopicQuizAttemptResult>{}.obs;
  final submittingQuizTopicIds = <int>{}.obs;
  final topicQuizSubmitErrorsByTopic = <int, String>{}.obs;
  int _topicLoadGeneration = 0;

  List<DashboardModuleModel> get resolvedModules =>
      DashboardModuleModel.resolveSequentialLocks(
        modules.toList(),
        pretestStatus: pretestStatus.value,
      );

  GlobalPretestStatus get effectivePretestStatus {
    final server = pretestStatus.value;
    if (server != null) return server;

    if (modules.isNotEmpty) {
      if (modules.any((m) => m.lockReason == ModuleLockReason.pretestRequired)) {
        return const GlobalPretestStatus(
          state: 'ready',
          hasCompletedPretest: false,
          hasSubmittedPretest: false,
          isPretestUnlocked: true,
        );
      }
      if (modules.any(
        (m) =>
            m.hasPretest ||
            m.pretestScore != null ||
            m.completedTopics > 0 ||
            m.progressPercentage > 0,
      )) {
        final score = modules
            .firstWhereOrNull((m) => m.pretestScore != null)
            ?.pretestScore;
        return GlobalPretestStatus(
          state: 'completed',
          hasCompletedPretest: true,
          hasSubmittedPretest: true,
          isPretestUnlocked: false,
          score: score,
        );
      }
      return const GlobalPretestStatus();
    }

    final detail = currentModule.value;
    if (detail != null) {
      if (detail.pretestStatus != null) return detail.pretestStatus!;
      final done =
          detail.hasPretest &&
          detail.lockReason != ModuleLockReason.pretestRequired;
      return GlobalPretestStatus(
        state: done ? 'completed' : 'ready',
        hasCompletedPretest: done,
        hasSubmittedPretest: done,
        isPretestUnlocked: !done,
        score: detail.pretestScore,
      );
    }

    return const GlobalPretestStatus();
  }

  int? get firstActiveModuleId {
    final list = resolvedModules;
    if (list.isEmpty) return currentModule.value?.id;
    final nonEmpty = list.firstWhereOrNull((m) => !m.isEmptyModule);
    return (nonEmpty ?? list.first).id;
  }

  void applyServerPretestStatus(GlobalPretestStatus status) {
    pretestStatus.value = status;
    pretestStatusError.value = '';
    if (status.hasCompletedPretest) {
      isPretestAlreadyCompleted.value = true;
    }
    if (modules.isNotEmpty) {
      modules.assignAll(
        DashboardModuleModel.resolveSequentialLocks(
          modules.toList(),
          pretestStatus: status,
        ),
      );
    }
  }

  Future<bool> fetchGlobalPretestStatus({bool forceRefresh = false}) async {
    if (isLoadingPretestStatus.value && !forceRefresh) return false;
    isLoadingPretestStatus.value = true;
    pretestStatusError.value = '';
    try {
      final response = await ApiService.get(ApiConstants.globalPretestStatus);
      if (response.success) {
        final parsed = GlobalPretestStatus.maybeFromDynamic(response.data);
        if (parsed != null) {
          applyServerPretestStatus(parsed);
          return true;
        }
      }
      pretestStatusError.value =
          response.message ?? 'Gagal memuat status Pre-Test awal.';
      return false;
    } finally {
      isLoadingPretestStatus.value = false;
    }
  }

  GlobalPosttestStatus get effectivePosttestStatus {
    final activeList = modules.any((m) => !m.isEmptyModule)
        ? modules.where((m) => !m.isEmptyModule).toList()
        : modules.toList();
    final total = activeList.length;
    final completed = activeList.where((m) => m.isTopicsCompleted).length;
    final allFromModules = total > 0 && completed == total;
    final server = posttestStatus.value;

    if (server != null) {
      final resolvedTotal = server.totalModules > 0 ? server.totalModules : total;
      final resolvedCompleted = server.totalModules > 0
          ? server.completedModules
          : completed;
      final resolvedAllDone = server.totalModules > 0
          ? server.allModulesCompleted
          : (server.allModulesCompleted || allFromModules);
      final fallbackCompletedAt =
          server.allModulesCompletedAt ?? _latestModuleCompletedAt();

      return server.copyWith(
        totalModules: resolvedTotal,
        completedModules: resolvedCompleted,
        allModulesCompleted: resolvedAllDone,
        allModulesCompletedAt: fallbackCompletedAt,
      );
    }

    final completedAt = allFromModules ? _latestModuleCompletedAt() : null;

    return GlobalPosttestStatus(
      totalModules: total,
      completedModules: completed,
      allModulesCompleted: allFromModules,
      allModulesCompletedAt: completedAt,
      hasCompletedPosttest: false,
      delayDays: GlobalPosttestStatus.requiredDelayDays,
    );
  }

  DateTime? _latestModuleCompletedAt() {
    DateTime? latest;
    for (final module in modules) {
      final timestamp = module.completedAt;
      if (timestamp != null && (latest == null || timestamp.isAfter(latest))) {
        latest = timestamp;
      }
    }
    return latest;
  }

  Future<void> applyServerPosttestStatus(
    GlobalPosttestStatus status, {
    DateTime? serverTime,
    DateTime? syncedAt,
    bool fromDedicatedEndpoint = false,
  }) async {
    final now = syncedAt ?? nowProvider();
    final synced = status.withSyncContext(
      serverTime: serverTime,
      syncedAt: now,
    );
    posttestStatus.value = synced;
    posttestStatusError.value = '';
    if (fromDedicatedEndpoint) {
      _lastDedicatedStatusSyncAt = now;
    }
    await StorageService.setGlobalPosttestCompleted(
      synced.hasCompletedPosttest,
    );
    if (synced.allModulesCompleted && synced.allModulesCompletedAt != null) {
      await StorageService.setAllModulesCompletedAt(
        synced.allModulesCompletedAt!,
      );
    } else if (!synced.allModulesCompleted) {
      await StorageService.clearAllModulesCompletedAt();
    }
    await syncPosttestNotification(now);
  }

  Future<void> syncPosttestNotification([DateTime? referenceNow]) async {
    final state = await LocalNotificationService.instance.syncPosttestCountdown(
      effectivePosttestStatus,
      now: referenceNow ?? nowProvider(),
    );
    isPosttestReminderEnabled.value = state.isEnabled;
    isPosttestReminderScheduled.value = state.isScheduled;
    scheduledPosttestReminderAt.value = state.scheduledAt;
  }

  Future<void> togglePosttestReminder() async {
    if (isTogglingPosttestReminder.value) return;
    isTogglingPosttestReminder.value = true;
    try {
      final state = await LocalNotificationService.instance
          .togglePosttestReminder(
            effectivePosttestStatus,
            now: nowProvider(),
          );
      isPosttestReminderEnabled.value = state.isEnabled;
      isPosttestReminderScheduled.value = state.isScheduled;
      scheduledPosttestReminderAt.value = state.scheduledAt;

      if (state.isEnabled && !state.isScheduled) {
        Get.snackbar(
          'Izin Notifikasi Diperlukan',
          'Aktifkan izin notifikasi SIKERA di pengaturan perangkat agar pengingat Post-Test dapat dijadwalkan.',
          backgroundColor: AppTheme.warning,
          colorText: Colors.white,
        );
      }
    } finally {
      isTogglingPosttestReminder.value = false;
    }
  }

  Future<void> applyDashboardPosttestStatus(
    GlobalPosttestStatus status, {
    DateTime? serverTime,
  }) async {
    final now = nowProvider();
    final lastDedicated = _lastDedicatedStatusSyncAt;
    if (lastDedicated != null &&
        now.difference(lastDedicated) < const Duration(seconds: 2)) {
      return;
    }
    await applyServerPosttestStatus(
      status,
      serverTime: serverTime,
      syncedAt: now,
    );
  }

  bool _looksLikePosttestStatus(Map<String, dynamic> map) {
    const keys = [
      'posttest_gate',
      'state',
      'all_modules_completed',
      'all_modules_completed_at',
      'available_at',
      'posttest_available_at',
      'unlock_at',
      'is_posttest_unlocked',
      'is_unlocked',
      'can_take_posttest',
      'has_completed_posttest',
      'remaining_seconds',
      'remaining_minutes',
      'remaining_hours',
      'remaining_days',
      'unlock_delay_days',
      'delay_days',
    ];
    return keys.any(map.containsKey);
  }

  @override
  void onInit() {
    super.onInit();
    fetchModules();
  }

  Future<void> fetchModules({bool forceRefresh = false}) async {
    final showLoading = modules.isEmpty || forceRefresh;
    if (showLoading) {
      _beginLoading();
    }
    errorMessage.value = '';

    try {
      final statusFuture = _fetchPosttestStatusRaw(forceRefresh: forceRefresh);
      final response = await ApiService.get(ApiConstants.modules);

      if (response.success && response.data != null) {
        List? rawList;
        GlobalPretestStatus? embeddedPretest;
        GlobalPosttestStatus? embeddedPosttest;
        if (response.data is List) {
          rawList = response.data as List;
        } else if (response.data is Map) {
          final map = response.data as Map;
          if (map['modules'] is List) {
            rawList = map['modules'] as List;
          } else if (map['data'] is List) {
            rawList = map['data'] as List;
          }
          embeddedPretest = GlobalPretestStatus.maybeFromDynamic(
            map['pretest_status'] ?? map,
          );
          final rawPosttest =
              map['posttest_gate'] ?? map['posttest'] ?? map['posttest_status'];
          if (rawPosttest is Map<String, dynamic>) {
            embeddedPosttest = GlobalPosttestStatus.fromJson(
              rawPosttest,
              serverTime: response.serverTime,
              syncedAt: nowProvider(),
            );
          }
        }

        if (embeddedPretest != null) {
          pretestStatus.value = embeddedPretest;
          pretestStatusError.value = '';
        }

        if (rawList != null) {
          final parsedList = rawList
              .map(
                (e) => DashboardModuleModel.fromJson(e as Map<String, dynamic>),
              )
              .toList();
          modules.value = DashboardModuleModel.resolveSequentialLocks(
            parsedList,
            pretestStatus: embeddedPretest ?? pretestStatus.value,
          );
        }

        final statusOk = await statusFuture;
        if (!statusOk && embeddedPosttest != null) {
          await applyServerPosttestStatus(
            embeddedPosttest,
            serverTime: response.serverTime,
          );
        } else if (statusOk) {
          await syncPosttestNotification();
        }
      } else {
        await statusFuture;
        if (modules.isEmpty) {
          errorMessage.value =
              response.message ?? 'Gagal memuat daftar modul.';
        }
      }
    } finally {
      if (showLoading) {
        _endLoading();
      }
    }
  }

  Future<void> fetchGlobalPosttestStatus({bool forceRefresh = false}) async {
    await _fetchPosttestStatusRaw(forceRefresh: forceRefresh);
  }

  Future<bool> _fetchPosttestStatusRaw({bool forceRefresh = false}) {
    if (!forceRefresh && _posttestStatusInFlight != null) {
      return _posttestStatusInFlight!;
    }
    final generation = ++_statusSyncGeneration;
    late final Future<bool> future;
    future = () async {
      isLoadingPosttestStatus.value = true;
      posttestStatusError.value = '';
      try {
        final response = await ApiService.get(ApiConstants.globalPosttestStatus);
        if (generation != _statusSyncGeneration) return true;
        if (response.success && response.data is Map<String, dynamic>) {
          final parsed = GlobalPosttestStatus.fromJson(
            response.data as Map<String, dynamic>,
            serverTime: response.serverTime,
            syncedAt: nowProvider(),
          );
          await applyServerPosttestStatus(
            parsed,
            serverTime: response.serverTime,
            syncedAt: parsed.syncedAt,
            fromDedicatedEndpoint: true,
          );
          return true;
        }
        if (posttestStatus.value == null) {
          posttestStatusError.value =
              response.message ??
              'Gagal menyinkronkan jadwal Post-Test dengan server.';
        } else {
              final activeList = modules.any((m) => !m.isEmptyModule)
                  ? modules.where((m) => !m.isEmptyModule).toList()
                  : modules.toList();
              final allLocalDone =
                  activeList.isNotEmpty &&
                  activeList.every((m) => m.isTopicsCompleted);
          if (allLocalDone && !posttestStatus.value!.allModulesCompleted) {
            posttestStatus.value = null;
            posttestStatusError.value =
                response.message ??
                'Gagal menyinkronkan jadwal Post-Test dengan server.';
          }
        }
        return false;
      } finally {
        if (generation == _statusSyncGeneration) {
          isLoadingPosttestStatus.value = false;
        }
        if (identical(_posttestStatusInFlight, future)) {
          _posttestStatusInFlight = null;
        }
      }
    }();
    _posttestStatusInFlight = future;
    return future;
  }

  Future<void> fetchModuleDetail(int id) async {
    final showLoading =
        currentModule.value == null || currentModule.value!.id != id;
    if (showLoading) {
      _beginLoading();
    }
    errorMessage.value = '';

    try {
      final response = await ApiService.get(ApiConstants.moduleDetail(id));
      if (response.success && response.data != null) {
        if (response.data is Map<String, dynamic>) {
          final rawMap = response.data as Map<String, dynamic>;
          var parsed = ModuleDetailModel.fromJson(rawMap);
          if (parsed.pretestStatus != null) {
            applyServerPretestStatus(parsed.pretestStatus!);
          }
          final hasExplicitLock =
              rawMap.containsKey('is_locked') ||
              (rawMap['module'] is Map &&
                  (rawMap['module'] as Map).containsKey('is_locked'));
          if (!hasExplicitLock && !parsed.isLocked) {
            final summary = resolvedModules.firstWhereOrNull((m) => m.id == id);
            if (summary != null && summary.isLocked) {
              parsed = ModuleDetailModel(
                id: parsed.id,
                moduleNumber: parsed.moduleNumber,
                title: parsed.title,
                subtitle: parsed.subtitle,
                description: parsed.description,
                bannerImage: parsed.bannerImage,
                estimatedTime: parsed.estimatedTime,
                isLocked: true,
                lockReason: summary.lockReason,
                requiredModuleId: summary.requiredModuleId,
                requiredModuleNumber: summary.requiredModuleNumber,
                requiredModuleTitle: summary.requiredModuleTitle,
                hasPretest: summary.hasPretest,
                pretestScore: parsed.pretestScore ?? summary.pretestScore,
                allTopicsDone: parsed.allTopicsDone,
                hasPosttest: parsed.hasPosttest,
                posttestScore: parsed.posttestScore,
                nGain: parsed.nGain,
                pretestStatus: parsed.pretestStatus,
                topics: parsed.topics,
              );
            }
          }
          currentModule.value = parsed;
        }
      } else if (response.statusCode == 403 && response.data is Map) {
        final rawMap = Map<String, dynamic>.from(response.data as Map);
        final embeddedPretest = GlobalPretestStatus.maybeFromDynamic(rawMap);
        if (embeddedPretest != null) {
          applyServerPretestStatus(embeddedPretest);
        }
        final summary = resolvedModules.firstWhereOrNull((m) => m.id == id);
        final reqPretest = rawMap['requires_pretest'] == true;
        final reqPrev = rawMap['requires_previous_module'] == true;
        final reqId = rawMap['required_module_id'] is int
            ? rawMap['required_module_id'] as int
            : int.tryParse('${rawMap['required_module_id']}') ??
                  summary?.requiredModuleId;
        final reqNum = rawMap['required_module_number'] is int
            ? rawMap['required_module_number'] as int
            : int.tryParse('${rawMap['required_module_number']}') ??
                  summary?.requiredModuleNumber;
        final lockReason = ModuleLockReason.fromRaw(
          rawMap['lock_reason'],
          isLocked: true,
          hasPretest: !reqPretest,
          requiresPretestFlag: reqPretest,
          requiresPreviousFlag: reqPrev,
          requiredModuleId: reqId,
          requiredModuleNumber: reqNum,
        );
        currentModule.value = ModuleDetailModel(
          id: summary?.id ?? id,
          moduleNumber: summary?.moduleNumber ?? id,
          title: summary?.title ?? 'Modul $id',
          subtitle: summary?.subtitle,
          description: summary?.subtitle,
          bannerImage: summary?.bannerImage,
          estimatedTime: summary?.estimatedTime,
          isLocked: true,
          lockReason: lockReason,
          requiredModuleId: reqId,
          requiredModuleNumber: reqNum,
          requiredModuleTitle: summary?.requiredModuleTitle,
          hasPretest: lockReason != ModuleLockReason.pretestRequired,
          hasPosttest: summary?.hasPosttest ?? false,
        );
      } else {
        errorMessage.value = response.message ?? 'Gagal memuat detail modul.';
      }
    } finally {
      if (showLoading) {
        _endLoading();
      }
    }
  }

  Future<void> fetchPretest([int? moduleId]) async {
    _beginLoading();
    errorMessage.value = '';
    isPretestAlreadyCompleted.value = false;
    answers.clear();

    try {
      final response = await ApiService.get(ApiConstants.globalPretest);
      if (response.success && response.data != null) {
        final embeddedStatus = GlobalPretestStatus.maybeFromDynamic(
          response.data,
        );
        if (embeddedStatus != null) {
          applyServerPretestStatus(embeddedStatus);
        }
        if (response.data is Map<String, dynamic> &&
            response.data['questions'] is List) {
          questions.value = (response.data['questions'] as List)
              .whereType<Map>()
              .map(
                (e) => QuestionModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        } else if (response.data is List) {
          questions.value = (response.data as List)
              .whereType<Map>()
              .map(
                (e) => QuestionModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        }
      } else {
        if ((response.statusCode == 403 || response.statusCode == 410) &&
            response.data is Map) {
          final rawMap = Map<String, dynamic>.from(response.data as Map);
          final embeddedStatus = GlobalPretestStatus.maybeFromDynamic(rawMap);
          final reason = rawMap['reason']?.toString().trim().toLowerCase() ?? '';
          if (reason == 'already_completed' ||
              (embeddedStatus?.hasCompletedPretest ?? false)) {
            isPretestAlreadyCompleted.value = true;
            applyServerPretestStatus(
              embeddedStatus ??
                  effectivePretestStatus.copyWith(
                    state: 'completed',
                    hasCompletedPretest: true,
                    hasSubmittedPretest: true,
                    isPretestUnlocked: false,
                  ),
            );
          } else if (embeddedStatus != null) {
            applyServerPretestStatus(embeddedStatus);
          }
        }
        errorMessage.value =
            response.message ?? 'Gagal memuat soal Pre-Test awal.';
      }
    } finally {
      _endLoading();
    }
  }

  Future<void> submitPretest([int? moduleId]) async {
    if (answers.length < questions.length) {
      Get.snackbar(
        'Perhatian',
        'Harap jawab seluruh pertanyaan sebelum mengumpulkan.',
        backgroundColor: AppTheme.warning,
        colorText: Colors.white,
      );
      return;
    }

    isSubmitting.value = true;

    final response = await ApiService.post(
      ApiConstants.globalPretest,
      body: {'answers': Map<String, String>.from(answers)},
    );

    isSubmitting.value = false;

    if (response.success && response.data != null) {
      final resultMap = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      testResult.value = resultMap;

      final embeddedStatus = GlobalPretestStatus.maybeFromDynamic(resultMap);
      final parsedScore = resultMap['score'] is int
          ? resultMap['score'] as int
          : int.tryParse(resultMap['score']?.toString() ?? '');
      applyServerPretestStatus(
        embeddedStatus ??
            GlobalPretestStatus(
              state: 'completed',
              hasCompletedPretest: true,
              hasSubmittedPretest: true,
              isPretestUnlocked: false,
              score: parsedScore,
              totalQuestions: questions.length,
              isFromServer: true,
            ),
      );

      final targetModuleId = (moduleId != null && moduleId > 0)
          ? moduleId
          : firstActiveModuleId;
      if (targetModuleId != null && targetModuleId > 0) {
        await fetchModuleDetail(targetModuleId);
      }
      refreshAllProgress(targetModuleId);
      Get.offNamed(
        Routes.EDUCATION_RESULT,
        arguments: {
          'isPretest': true,
          if (targetModuleId != null && targetModuleId > 0)
            'moduleId': targetModuleId,
          'data': resultMap,
        },
      );
    } else {
      if (response.statusCode == 403 && response.data is Map) {
        final rawMap = Map<String, dynamic>.from(response.data as Map);
        final embeddedStatus = GlobalPretestStatus.maybeFromDynamic(rawMap);
        final reason = rawMap['reason']?.toString().trim().toLowerCase() ?? '';
        if (reason == 'already_completed' ||
            (embeddedStatus?.hasCompletedPretest ?? false)) {
          isPretestAlreadyCompleted.value = true;
          applyServerPretestStatus(
            embeddedStatus ??
                effectivePretestStatus.copyWith(
                  state: 'completed',
                  hasCompletedPretest: true,
                  hasSubmittedPretest: true,
                  isPretestUnlocked: false,
                ),
          );
          refreshAllProgress(moduleId);
          Get.snackbar(
            'Pre-Test Sudah Tercatat',
            response.message ?? 'Pre-Test hanya dapat dikerjakan satu kali.',
            backgroundColor: AppTheme.primary700,
            colorText: Colors.white,
          );
          return;
        }
      }
      Get.snackbar(
        'Gagal Submit',
        response.message ?? 'Terjadi kesalahan saat mengumpulkan Pre-Test.',
        backgroundColor: AppTheme.error,
        colorText: Colors.white,
      );
    }
  }

  void _clearActiveTopicState() {
    currentTopic.value = null;
    currentTopicQuiz.value = null;
    unifiedTopics.clear();
    unifiedTopicQuizzes.clear();
    activeSubchapterCode.value = '';
    topicLoadWarning.value = '';
    topicLockReason.value = ModuleLockReason.none;
    topicLockMessage.value = '';
    topicRequiredModuleId.value = null;
    topicRequiredModuleNumber.value = null;
    topicQuizError.value = '';
    topicQuizAnswers.clear();
    isSubmittingTopicQuiz.value = false;
    topicQuizSubmitError.value = '';
    topicQuizResult.value = null;
    topicQuizAnswersByTopic.clear();
    topicQuizResultsByTopic.clear();
    submittingQuizTopicIds.clear();
    topicQuizSubmitErrorsByTopic.clear();
  }

  bool _captureTopicLockFromForbidden(ApiResponse<dynamic> response) {
    if (response.statusCode != 403 || response.data is! Map) return false;
    final map = Map<String, dynamic>.from(response.data as Map);
    final rawReason = map['lock_reason'];
    final reqPretest = map['requires_pretest'] == true;
    final reqPrev = map['requires_previous_module'] == true;
    if (rawReason == null && !reqPretest && !reqPrev) return false;

    final reqId = map['required_module_id'] is int
        ? map['required_module_id'] as int
        : int.tryParse(map['required_module_id']?.toString() ?? '');
    final reqNum = map['required_module_number'] is int
        ? map['required_module_number'] as int
        : int.tryParse(map['required_module_number']?.toString() ?? '');
    final reason = ModuleLockReason.fromRaw(
      rawReason,
      isLocked: true,
      hasPretest: !reqPretest,
      requiresPretestFlag: reqPretest,
      requiresPreviousFlag: reqPrev,
      requiredModuleId: reqId,
      requiredModuleNumber: reqNum,
    );

    topicLockReason.value = reason;
    topicRequiredModuleId.value = reqId;
    topicRequiredModuleNumber.value = reqNum;
    topicLockMessage.value =
        response.message ??
        (reason == ModuleLockReason.pretestRequired
            ? 'Materi terkunci. Selesaikan Pre-Test awal terlebih dahulu.'
            : 'Modul masih terkunci. Selesaikan seluruh subbab pada modul sebelumnya terlebih dahulu.');
    if (reason == ModuleLockReason.pretestRequired) {
      applyServerPretestStatus(
        effectivePretestStatus.copyWith(
          state: 'ready',
          hasCompletedPretest: false,
          hasSubmittedPretest: false,
          isPretestUnlocked: true,
        ),
      );
    }
    return true;
  }

  Future<TopicVideoModel?> fetchTopicVideo(int moduleId, int topicId) async {
    final response = await ApiService.get(
      ApiConstants.topicVideo(moduleId, topicId),
    );
    if (response.success) {
      return TopicVideoModel.maybeFromJson(response.data);
    }
    if (response.statusCode == 403) {
      _captureTopicLockFromForbidden(response);
    }
    return null;
  }

  Future<void> fetchTopic(int moduleId, int topicId) =>
      _fetchSingleTopic(moduleId, topicId);

  Future<void> _fetchSingleTopic(
    int moduleId,
    int topicId, {
    String subchapterCode = '',
  }) async {
    final generation = ++_topicLoadGeneration;
    _beginLoading();
    errorMessage.value = '';
    _clearActiveTopicState();

    try {
      final response = await ApiService.get(
        ApiConstants.topic(moduleId, topicId),
      );
      if (generation != _topicLoadGeneration) return;
      if (response.success && response.data != null) {
        if (response.data is Map<String, dynamic> &&
            response.data['topic'] is Map<String, dynamic>) {
          final parsedTopic = TopicModel.fromJson(response.data['topic']);
          currentTopic.value = parsedTopic;
          unifiedTopics.assignAll([parsedTopic]);
          activeSubchapterCode.value = subchapterCode.trim().isNotEmpty
              ? subchapterCode.trim()
              : parsedTopic.topicCode.trim();
          final resolvedTopicId = parsedTopic.id > 0 ? parsedTopic.id : topicId;
          if (parsedTopic.quiz != null &&
              parsedTopic.quiz!.questions.isNotEmpty) {
            currentTopicQuiz.value = parsedTopic.quiz;
            unifiedTopicQuizzes.assignAll([
              UnifiedTopicQuizEntry(
                topicId: resolvedTopicId,
                topicCode: parsedTopic.topicCode,
                topicTitle: parsedTopic.title,
                quiz: parsedTopic.quiz!,
              ),
            ]);
          } else {
            await fetchTopicQuiz(
              moduleId,
              resolvedTopicId,
              generation: generation,
            );
          }
        } else {
          errorMessage.value = 'Format data submateri tidak sesuai.';
        }
      } else {
        if (!_captureTopicLockFromForbidden(response)) {
          errorMessage.value = response.message ?? 'Gagal memuat submateri.';
        }
      }
    } finally {
      _endLoading();
    }
  }

  /// Loads one subchapter's topic(s) sequentially so backend unlock rules stay
  /// satisfied while keeping PDF, Video, and optional Quiz combined in one view.
  Future<void> fetchSubchapter(
    int moduleId,
    List<int> topicIds, {
    String subchapterCode = '',
  }) async {
    final uniqueIds = <int>[];
    for (final id in topicIds) {
      if (id > 0 && !uniqueIds.contains(id)) {
        uniqueIds.add(id);
      }
    }
    if (uniqueIds.isEmpty) {
      errorMessage.value = 'Data subbab tidak valid.';
      return;
    }
    if (uniqueIds.length == 1) {
      await _fetchSingleTopic(
        moduleId,
        uniqueIds.first,
        subchapterCode: subchapterCode,
      );
      return;
    }

    final generation = ++_topicLoadGeneration;
    _beginLoading();
    errorMessage.value = '';
    _clearActiveTopicState();

    try {
      final loadedTopics = <TopicModel>[];
      final loadedQuizzes = <UnifiedTopicQuizEntry>[];
      String? firstTopicError;
      String? firstQuizError;
      var failedTopicCount = 0;

      for (final id in uniqueIds) {
        if (generation != _topicLoadGeneration) return;
        final response = await ApiService.get(ApiConstants.topic(moduleId, id));
        if (generation != _topicLoadGeneration) return;
        if (response.success &&
            response.data is Map<String, dynamic> &&
            response.data['topic'] is Map<String, dynamic>) {
          final parsed = TopicModel.fromJson(
            response.data['topic'] as Map<String, dynamic>,
          );
          loadedTopics.add(parsed);
          final resolvedTopicId = parsed.id > 0 ? parsed.id : id;
          if (parsed.quiz != null && parsed.quiz!.questions.isNotEmpty) {
            loadedQuizzes.add(
              UnifiedTopicQuizEntry(
                topicId: resolvedTopicId,
                topicCode: parsed.topicCode,
                topicTitle: parsed.title,
                quiz: parsed.quiz!,
              ),
            );
          } else {
            final quizRes = await ApiService.get(
              ApiConstants.topicQuiz(moduleId, resolvedTopicId),
            );
            if (generation != _topicLoadGeneration) return;
            if (quizRes.success) {
              final parsedQuiz = TopicQuizModel.maybeFromResponse(quizRes.data);
              if (parsedQuiz != null && parsedQuiz.questions.isNotEmpty) {
                loadedQuizzes.add(
                  UnifiedTopicQuizEntry(
                    topicId: resolvedTopicId,
                    topicCode: parsed.topicCode,
                    topicTitle: parsed.title,
                    quiz: parsedQuiz,
                  ),
                );
              }
            } else if (quizRes.statusCode != 404) {
              firstQuizError ??= quizRes.message ?? 'Gagal memuat kuis materi.';
            }
          }
        } else {
          if (_captureTopicLockFromForbidden(response)) {
            return;
          }
          failedTopicCount++;
          firstTopicError ??= response.message ?? 'Gagal memuat bagian subbab.';
        }
      }

      if (generation != _topicLoadGeneration) return;
      if (loadedTopics.isEmpty) {
        errorMessage.value = firstTopicError ?? 'Gagal memuat subbab materi.';
        return;
      }

      unifiedTopics.assignAll(loadedTopics);
      currentTopic.value = loadedTopics.first;
      activeSubchapterCode.value = subchapterCode.trim().isNotEmpty
          ? subchapterCode.trim()
          : loadedTopics.first.topicCode.trim();
      unifiedTopicQuizzes.assignAll(loadedQuizzes);
      currentTopicQuiz.value = loadedQuizzes.isNotEmpty
          ? loadedQuizzes.first.quiz
          : null;
      topicLoadWarning.value = failedTopicCount > 0
          ? '$failedTopicCount bagian subbab belum dapat dimuat. ${firstTopicError ?? ''}'
                .trim()
          : '';
      topicQuizError.value = firstQuizError ?? '';
    } finally {
      _endLoading();
    }
  }

  /// Loads all topics in a module sequentially so backend topic-unlocking stays
  /// satisfied, then orders quizzes for the unified PDF -> Video -> Quiz flow.
  Future<void> fetchUnifiedModuleContent(int moduleId) async {
    final generation = ++_topicLoadGeneration;
    _beginLoading();
    errorMessage.value = '';
    _clearActiveTopicState();

    try {
      var module = currentModule.value;
      if (module == null || module.id != moduleId || module.topics.isEmpty) {
        final detailRes = await ApiService.get(
          ApiConstants.moduleDetail(moduleId),
        );
        if (generation != _topicLoadGeneration) return;
        if (detailRes.success && detailRes.data is Map<String, dynamic>) {
          module = ModuleDetailModel.fromJson(
            detailRes.data as Map<String, dynamic>,
          );
          currentModule.value = module;
        } else {
          errorMessage.value =
              detailRes.message ?? 'Gagal memuat materi modul.';
          return;
        }
      }

      if (module.isLocked || module.isLockedForPretest) return;

      if (module.topics.isEmpty) {
        return;
      }

      final loadedTopics = <TopicModel>[];
      final loadedQuizzes = <UnifiedTopicQuizEntry>[];
      String? firstTopicError;
      String? firstQuizError;
      var failedTopicCount = 0;

      for (final summary in module.topics) {
        if (generation != _topicLoadGeneration) return;
        final response = await ApiService.get(
          ApiConstants.topic(moduleId, summary.id),
        );
        if (generation != _topicLoadGeneration) return;
        if (response.success &&
            response.data is Map<String, dynamic> &&
            response.data['topic'] is Map<String, dynamic>) {
          final parsed = TopicModel.fromJson(
            response.data['topic'] as Map<String, dynamic>,
          );
          loadedTopics.add(parsed);
          final resolvedTopicId = parsed.id > 0 ? parsed.id : summary.id;
          if (parsed.quiz != null && parsed.quiz!.questions.isNotEmpty) {
            loadedQuizzes.add(
              UnifiedTopicQuizEntry(
                topicId: resolvedTopicId,
                topicCode: parsed.topicCode,
                topicTitle: parsed.title,
                quiz: parsed.quiz!,
              ),
            );
          } else {
            final quizRes = await ApiService.get(
              ApiConstants.topicQuiz(moduleId, resolvedTopicId),
            );
            if (generation != _topicLoadGeneration) return;
            if (quizRes.success) {
              final parsedQuiz = TopicQuizModel.maybeFromResponse(quizRes.data);
              if (parsedQuiz != null && parsedQuiz.questions.isNotEmpty) {
                loadedQuizzes.add(
                  UnifiedTopicQuizEntry(
                    topicId: resolvedTopicId,
                    topicCode: parsed.topicCode,
                    topicTitle: parsed.title,
                    quiz: parsedQuiz,
                  ),
                );
              }
            } else if (quizRes.statusCode != 404) {
              firstQuizError ??= quizRes.message ?? 'Gagal memuat kuis materi.';
            }
          }
        } else {
          if (_captureTopicLockFromForbidden(response)) {
            return;
          }
          failedTopicCount++;
          firstTopicError ??= response.message ?? 'Gagal memuat materi modul.';
        }
      }

      if (generation != _topicLoadGeneration) return;

      if (loadedTopics.isEmpty) {
        errorMessage.value = firstTopicError ?? 'Gagal memuat materi modul.';
        return;
      }

      unifiedTopics.assignAll(loadedTopics);
      currentTopic.value = loadedTopics.first;
      unifiedTopicQuizzes.assignAll(loadedQuizzes);
      currentTopicQuiz.value = loadedQuizzes.isNotEmpty
          ? loadedQuizzes.first.quiz
          : null;
      topicLoadWarning.value = failedTopicCount > 0
          ? '$failedTopicCount bagian materi belum dapat dimuat. ${firstTopicError ?? ''}'
                .trim()
          : '';
      topicQuizError.value = firstQuizError ?? '';
    } finally {
      _endLoading();
    }
  }

  Future<void> retryUnifiedQuizzes(int moduleId) async {
    final activeGen = _topicLoadGeneration;
    if (unifiedTopics.isEmpty) {
      final topic = currentTopic.value;
      if (topic != null && topic.id > 0) {
        await fetchTopicQuiz(moduleId, topic.id, generation: activeGen);
      }
      return;
    }

    isLoadingTopicQuiz.value = true;
    topicQuizError.value = '';
    try {
      final loadedQuizzes = <UnifiedTopicQuizEntry>[];
      String? firstQuizError;
      for (final topic in unifiedTopics) {
        if (activeGen != _topicLoadGeneration) return;
        if (topic.quiz != null && topic.quiz!.questions.isNotEmpty) {
          loadedQuizzes.add(
            UnifiedTopicQuizEntry(
              topicId: topic.id,
              topicCode: topic.topicCode,
              topicTitle: topic.title,
              quiz: topic.quiz!,
            ),
          );
          continue;
        }
        final response = await ApiService.get(
          ApiConstants.topicQuiz(moduleId, topic.id),
        );
        if (activeGen != _topicLoadGeneration) return;
        if (response.success) {
          final parsed = TopicQuizModel.maybeFromResponse(response.data);
          if (parsed != null && parsed.questions.isNotEmpty) {
            loadedQuizzes.add(
              UnifiedTopicQuizEntry(
                topicId: topic.id,
                topicCode: topic.topicCode,
                topicTitle: topic.title,
                quiz: parsed,
              ),
            );
          }
        } else if (response.statusCode != 404) {
          firstQuizError ??= response.message ?? 'Gagal memuat kuis materi.';
        }
      }
      if (activeGen != _topicLoadGeneration) return;
      unifiedTopicQuizzes.assignAll(loadedQuizzes);
      currentTopicQuiz.value = loadedQuizzes.isNotEmpty
          ? loadedQuizzes.first.quiz
          : null;
      topicQuizError.value = firstQuizError ?? '';
    } finally {
      if (activeGen == _topicLoadGeneration) {
        isLoadingTopicQuiz.value = false;
      }
    }
  }

  Future<void> fetchTopicQuiz(
    int moduleId,
    int topicId, {
    int? generation,
  }) async {
    final activeGen = generation ?? _topicLoadGeneration;
    isLoadingTopicQuiz.value = true;
    topicQuizError.value = '';

    try {
      final response = await ApiService.get(
        ApiConstants.topicQuiz(moduleId, topicId),
      );
      if (activeGen != _topicLoadGeneration) return;

      if (response.success) {
        final parsed = TopicQuizModel.maybeFromResponse(response.data);
        currentTopicQuiz.value = parsed;
        if (parsed != null && parsed.questions.isNotEmpty) {
          final topic = currentTopic.value;
          unifiedTopicQuizzes.assignAll([
            UnifiedTopicQuizEntry(
              topicId: topicId,
              topicCode: topic?.topicCode ?? '',
              topicTitle: topic?.title ?? '',
              quiz: parsed,
            ),
          ]);
        } else {
          unifiedTopicQuizzes.clear();
        }
      } else if (response.statusCode == 404) {
        currentTopicQuiz.value = null;
        unifiedTopicQuizzes.clear();
      } else {
        topicQuizError.value = response.message ?? 'Gagal memuat kuis materi.';
      }
    } finally {
      if (activeGen == _topicLoadGeneration) {
        isLoadingTopicQuiz.value = false;
      }
    }
  }

  Map<String, String> quizAnswersForTopic(int topicId) {
    final byTopic = topicQuizAnswersByTopic[topicId];
    if (byTopic != null) return Map<String, String>.from(byTopic);
    return Map<String, String>.from(topicQuizAnswers);
  }

  TopicQuizAttemptResult? quizResultForTopic(int topicId) {
    if (topicQuizResultsByTopic.containsKey(topicId)) {
      return topicQuizResultsByTopic[topicId];
    }
    if (unifiedTopicQuizzes.length <= 1) {
      return topicQuizResult.value;
    }
    return null;
  }

  bool isSubmittingQuizForTopic(int topicId) {
    return submittingQuizTopicIds.contains(topicId) ||
        (unifiedTopicQuizzes.length <= 1 && isSubmittingTopicQuiz.value);
  }

  String quizSubmitErrorForTopic(int topicId) {
    final byTopic = topicQuizSubmitErrorsByTopic[topicId];
    if (byTopic != null) return byTopic;
    if (unifiedTopicQuizzes.length <= 1) return topicQuizSubmitError.value;
    return '';
  }

  void selectTopicQuizAnswer(String questionId, String answer) {
    topicQuizAnswers[questionId] = answer;
    if (topicQuizSubmitError.value.isNotEmpty) {
      topicQuizSubmitError.value = '';
    }
  }

  void selectQuizAnswerForTopic(int topicId, String questionId, String answer) {
    final next = Map<String, String>.from(
      topicQuizAnswersByTopic[topicId] ?? const {},
    );
    next[questionId] = answer;
    topicQuizAnswersByTopic[topicId] = next;
    topicQuizAnswersByTopic.refresh();
    if ((topicQuizSubmitErrorsByTopic[topicId] ?? '').isNotEmpty) {
      topicQuizSubmitErrorsByTopic[topicId] = '';
      topicQuizSubmitErrorsByTopic.refresh();
    }
    if (unifiedTopicQuizzes.length <= 1) {
      selectTopicQuizAnswer(questionId, answer);
    }
  }

  Future<void> submitTopicQuiz(int moduleId, int topicId) async {
    final quiz =
        unifiedTopicQuizzes
            .firstWhereOrNull((entry) => entry.topicId == topicId)
            ?.quiz ??
        unifiedTopics.firstWhereOrNull((item) => item.id == topicId)?.quiz ??
        currentTopicQuiz.value ??
        currentTopic.value?.quiz;
    if (quiz == null ||
        quiz.questions.isEmpty ||
        isSubmittingQuizForTopic(topicId)) {
      return;
    }

    final currentAnswers = quizAnswersForTopic(topicId);
    final allAnswered = quiz.questions.every((q) {
      final selected = currentAnswers[q.id.toString()];
      return selected != null &&
          q.options.any((option) => option.label == selected);
    });
    if (!allAnswered) {
      const msg = 'Pilih jawaban untuk semua pertanyaan terlebih dahulu.';
      topicQuizSubmitErrorsByTopic[topicId] = msg;
      topicQuizSubmitErrorsByTopic.refresh();
      if (unifiedTopicQuizzes.length <= 1) {
        topicQuizSubmitError.value = msg;
      }
      return;
    }

    submittingQuizTopicIds.add(topicId);
    submittingQuizTopicIds.refresh();
    topicQuizSubmitErrorsByTopic[topicId] = '';
    topicQuizSubmitErrorsByTopic.refresh();
    if (unifiedTopicQuizzes.length <= 1) {
      isSubmittingTopicQuiz.value = true;
      topicQuizSubmitError.value = '';
    }

    try {
      final response = await ApiService.post(
        ApiConstants.topicQuizAttempts(moduleId, topicId),
        body: {'answers': Map<String, String>.from(currentAnswers)},
      );
      if (response.success && response.data is Map<String, dynamic>) {
        final parsed = TopicQuizAttemptResult.fromJson(
          response.data as Map<String, dynamic>,
        );
        topicQuizResultsByTopic[topicId] = parsed;
        topicQuizResultsByTopic.refresh();
        if (unifiedTopicQuizzes.length <= 1) {
          topicQuizResult.value = parsed;
        }
      } else {
        final msg =
            response.message ?? 'Gagal mengirim jawaban kuis. Silakan coba lagi.';
        topicQuizSubmitErrorsByTopic[topicId] = msg;
        topicQuizSubmitErrorsByTopic.refresh();
        if (unifiedTopicQuizzes.length <= 1) {
          topicQuizSubmitError.value = msg;
        }
      }
    } finally {
      submittingQuizTopicIds.remove(topicId);
      submittingQuizTopicIds.refresh();
      if (unifiedTopicQuizzes.length <= 1) {
        isSubmittingTopicQuiz.value = false;
      }
    }
  }

  void resetTopicQuizAttempt() {
    topicQuizAnswers.clear();
    topicQuizSubmitError.value = '';
    topicQuizResult.value = null;
  }

  void resetQuizForTopic(int topicId) {
    topicQuizAnswersByTopic.remove(topicId);
    topicQuizAnswersByTopic.refresh();
    topicQuizSubmitErrorsByTopic.remove(topicId);
    topicQuizSubmitErrorsByTopic.refresh();
    topicQuizResultsByTopic.remove(topicId);
    topicQuizResultsByTopic.refresh();
    if (unifiedTopicQuizzes.length <= 1) {
      resetTopicQuizAttempt();
    }
  }

  Future<void> fetchGlobalPosttest() async {
    _beginLoading();
    errorMessage.value = '';
    isPosttestAlreadyCompleted.value = false;
    answers.clear();

    try {
      if (posttestStatus.value == null || !posttestStatus.value!.isUnlocked) {
        await fetchGlobalPosttestStatus(forceRefresh: true);
      }

      if (posttestStatus.value == null &&
          posttestStatusError.value.isNotEmpty) {
        errorMessage.value = posttestStatusError.value;
        return;
      }

      final status = effectivePosttestStatus;
      final now = nowProvider();
      final availability = status.availabilityAt(now);
      if (availability == PosttestAvailability.completed) {
        isPosttestAlreadyCompleted.value = true;
        errorMessage.value =
            'Post-Test Akhir sudah diselesaikan dan hanya dapat dikerjakan satu kali.';
        return;
      }
      if (availability == PosttestAvailability.lockedIncompleteModules) {
        final delayLabel = status.formatDelayLabel();
        errorMessage.value = delayLabel.isNotEmpty
            ? 'Selesaikan seluruh modul terlebih dahulu. Post-Test akan terbuka $delayLabel setelah semua modul tuntas.'
            : 'Selesaikan seluruh modul terlebih dahulu sebelum mengerjakan Post-Test Akhir.';
        return;
      }
      if (availability == PosttestAvailability.waitingCooldown) {
        if (status.hasKnownSchedule) {
          final waitText = status.remainingDuration(now) > Duration.zero
              ? status.formatRemaining(now)
              : (status.remainingLabel ?? 'konfirmasi jadwal dari server');
          errorMessage.value =
              'Post-Test Akhir belum dapat dikerjakan. Tersedia dalam $waitText.';
        } else {
          errorMessage.value =
              'Post-Test Akhir belum dapat dikerjakan. Menunggu jadwal pembukaan dari server.';
        }
        return;
      }

      final response = await ApiService.get(ApiConstants.globalPosttest);

      if (response.success && response.data != null) {
        final raw = response.data;
        List? rawQuestions;
        if (raw is Map<String, dynamic> && raw['questions'] is List) {
          rawQuestions = raw['questions'] as List;
        } else if (raw is List) {
          rawQuestions = raw;
        }
        if (rawQuestions != null) {
          questions.value = rawQuestions
              .whereType<Map<String, dynamic>>()
              .map(QuestionModel.fromJson)
              .toList();
        }
        if (posttestStatus.value != null && !posttestStatus.value!.isUnlocked) {
          posttestStatus.value = posttestStatus.value!.copyWith(
            isUnlocked: true,
          );
        }
      } else {
        if (response.statusCode == 403) {
          if (response.data is Map<String, dynamic>) {
            final rawMap = response.data as Map<String, dynamic>;
            final reason =
                rawMap['reason']?.toString().trim().toLowerCase() ?? '';
            if (reason == 'already_completed') {
              isPosttestAlreadyCompleted.value = true;
              await applyServerPosttestStatus(
                effectivePosttestStatus.copyWith(hasCompletedPosttest: true),
                serverTime: response.serverTime,
              );
            } else {
              final statusMap = rawMap['data'] is Map<String, dynamic>
                  ? rawMap['data'] as Map<String, dynamic>
                  : rawMap;
              if (_looksLikePosttestStatus(statusMap)) {
                await applyServerPosttestStatus(
                  GlobalPosttestStatus.fromJson(
                    statusMap,
                    serverTime: response.serverTime,
                    syncedAt: nowProvider(),
                  ),
                  serverTime: response.serverTime,
                );
              } else {
                await fetchGlobalPosttestStatus(forceRefresh: true);
              }
            }
          } else {
            await fetchGlobalPosttestStatus(forceRefresh: true);
          }
        }
        errorMessage.value =
            response.message ?? 'Gagal memuat soal Post-Test Akhir.';
      }
    } finally {
      _endLoading();
    }
  }

  Future<void> submitGlobalPosttest() async {
    if (answers.length < questions.length) {
      Get.snackbar(
        'Perhatian',
        'Harap jawab seluruh pertanyaan sebelum mengumpulkan.',
        backgroundColor: AppTheme.warning,
        colorText: Colors.white,
      );
      return;
    }

    isSubmitting.value = true;

    final response = await ApiService.post(
      ApiConstants.globalPosttest,
      body: {'answers': answers},
    );

    isSubmitting.value = false;

    if (response.success && response.data != null) {
      final resultMap = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      testResult.value = resultMap;
      await StorageService.setGlobalPosttestCompleted(true);
      posttestStatus.value = effectivePosttestStatus.copyWith(
        hasCompletedPosttest: true,
        pretestScore: resultMap['pretest_score'] is int
            ? resultMap['pretest_score'] as int
            : int.tryParse(resultMap['pretest_score']?.toString() ?? ''),
        posttestScore: resultMap['posttest_score'] is int
            ? resultMap['posttest_score'] as int
            : int.tryParse(
                (resultMap['posttest_score'] ?? resultMap['score'])?.toString() ??
                    '',
              ),
        nGainScore: resultMap['n_gain_score'] is num
            ? (resultMap['n_gain_score'] as num).toDouble()
            : double.tryParse(resultMap['n_gain_score']?.toString() ?? ''),
        effectivenessCategory: resultMap['effectiveness_category']?.toString(),
      );
      await syncPosttestNotification();
      refreshAllProgress();
      Get.offNamed(
        Routes.EDUCATION_RESULT,
        arguments: {
          'isPretest': false,
          'isGlobalPosttest': true,
          'data': resultMap,
        },
      );
    } else {
      if (response.statusCode == 403 && response.data is Map) {
        final rawMap = Map<String, dynamic>.from(response.data as Map);
        final reason = rawMap['reason']?.toString().trim().toLowerCase() ?? '';
        if (reason == 'already_completed') {
          isPosttestAlreadyCompleted.value = true;
          await applyServerPosttestStatus(
            effectivePosttestStatus.copyWith(hasCompletedPosttest: true),
            serverTime: response.serverTime,
          );
          refreshAllProgress();
          Get.snackbar(
            'Post-Test Sudah Tercatat',
            response.message ?? 'Post-Test hanya dapat dikerjakan satu kali.',
            backgroundColor: AppTheme.primary700,
            colorText: Colors.white,
          );
          return;
        }
      }
      Get.snackbar(
        'Gagal Submit',
        response.message ?? 'Terjadi kesalahan saat mengumpulkan post-test.',
        backgroundColor: AppTheme.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> fetchPosttest(int moduleId) async {
    _beginLoading();
    errorMessage.value = '';
    answers.clear();

    try {
      final response = await ApiService.get(ApiConstants.posttest(moduleId));
      if (response.success && response.data != null) {
        if (response.data is Map<String, dynamic> &&
            response.data['questions'] is List) {
          questions.value = (response.data['questions'] as List)
              .map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } else {
        errorMessage.value =
            response.message ?? 'Gagal memuat soal post-test.';
      }
    } finally {
      _endLoading();
    }
  }

  Future<void> submitPosttest(int moduleId) async {
    if (answers.length < questions.length) {
      Get.snackbar(
        'Perhatian',
        'Harap jawab seluruh pertanyaan sebelum mengumpulkan.',
        backgroundColor: AppTheme.warning,
        colorText: Colors.white,
      );
      return;
    }

    isSubmitting.value = true;

    final response = await ApiService.post(
      ApiConstants.posttest(moduleId),
      body: {'answers': answers},
    );

    isSubmitting.value = false;

    if (response.success && response.data != null) {
      testResult.value = response.data is Map<String, dynamic> ? response.data : {};
      refreshAllProgress(moduleId);
      Get.offNamed(Routes.EDUCATION_RESULT, arguments: {
        'isPretest': false,
        'moduleId': moduleId,
        'data': response.data,
      });
    } else {
      if (response.statusCode == 403 && response.data is Map) {
        final rawMap = Map<String, dynamic>.from(response.data as Map);
        final reason = rawMap['reason']?.toString().trim().toLowerCase() ?? '';
        if (reason == 'already_completed') {
          isPosttestAlreadyCompleted.value = true;
          await applyServerPosttestStatus(
            effectivePosttestStatus.copyWith(hasCompletedPosttest: true),
            serverTime: response.serverTime,
          );
          refreshAllProgress();
          Get.snackbar(
            'Post-Test Sudah Tercatat',
            response.message ?? 'Post-Test hanya dapat dikerjakan satu kali.',
            backgroundColor: AppTheme.primary700,
            colorText: Colors.white,
          );
          return;
        }
      }
      Get.snackbar(
        'Gagal Submit',
        response.message ?? 'Terjadi kesalahan saat mengumpulkan post-test.',
        backgroundColor: AppTheme.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> refreshAllProgress([int? moduleId]) async {
    final inFlight = _refreshInFlight;
    if (inFlight != null) {
      if (moduleId != null) {
        await fetchModuleDetail(moduleId);
      }
      await inFlight;
      return;
    }
    final future = () async {
      if (moduleId != null) {
        await fetchModuleDetail(moduleId);
      }
      await fetchModules(forceRefresh: true);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchDashboard(forceRefresh: true);
      }
      if (Get.isRegistered<ProfileController>()) {
        Get.find<ProfileController>().fetchProfile(forceRefresh: true);
      }
    }();
    _refreshInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    }
  }
}
