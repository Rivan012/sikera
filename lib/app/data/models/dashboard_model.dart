import 'module_model.dart';
import 'user_model.dart';

class DashboardModuleModel {
  final int id;
  final int moduleNumber;
  final String title;
  final String? subtitle;
  final String? bannerImage;
  final String? estimatedTime;
  final int totalTopics;
  final int completedTopics;
  final int progressPercentage;
  final bool isLocked;
  final ModuleLockReason lockReason;
  final int? requiredModuleId;
  final int? requiredModuleNumber;
  final String? requiredModuleTitle;
  final bool hasPretest;
  final int? pretestScore;
  final bool allTopicsDone;
  final bool hasPosttest;
  final DateTime? completedAt;
  final bool hasExplicitLock;

  DashboardModuleModel({
    required this.id,
    required this.moduleNumber,
    required this.title,
    this.subtitle,
    this.bannerImage,
    this.estimatedTime,
    required this.totalTopics,
    required this.completedTopics,
    required this.progressPercentage,
    this.isLocked = false,
    ModuleLockReason? lockReason,
    this.requiredModuleId,
    this.requiredModuleNumber,
    this.requiredModuleTitle,
    required this.hasPretest,
    this.pretestScore,
    this.allTopicsDone = false,
    required this.hasPosttest,
    this.completedAt,
    this.hasExplicitLock = false,
  }) : lockReason =
           lockReason ??
           ModuleLockReason.fromRaw(
             null,
             isLocked: isLocked,
             hasPretest: hasPretest,
             requiredModuleId: requiredModuleId,
             requiredModuleNumber: requiredModuleNumber,
           );

  bool get isEmptyModule => totalTopics <= 0;

  bool get isTopicsCompleted =>
      allTopicsDone ||
      (totalTopics > 0
          ? completedTopics >= totalTopics
          : progressPercentage >= 100);

  bool get isLockedForPretest =>
      isLocked && lockReason == ModuleLockReason.pretestRequired;

  bool get isLockedForPreviousModule =>
      isLocked && lockReason == ModuleLockReason.previousModuleIncomplete;

  int get effectiveRequiredModuleNumber =>
      requiredModuleNumber ?? (moduleNumber > 1 ? moduleNumber - 1 : 1);

  DashboardModuleModel copyWith({
    int? id,
    int? moduleNumber,
    String? title,
    String? subtitle,
    String? bannerImage,
    String? estimatedTime,
    int? totalTopics,
    int? completedTopics,
    int? progressPercentage,
    bool? isLocked,
    ModuleLockReason? lockReason,
    int? requiredModuleId,
    int? requiredModuleNumber,
    String? requiredModuleTitle,
    bool? hasPretest,
    int? pretestScore,
    bool? allTopicsDone,
    bool? hasPosttest,
    DateTime? completedAt,
    bool? hasExplicitLock,
  }) {
    return DashboardModuleModel(
      id: id ?? this.id,
      moduleNumber: moduleNumber ?? this.moduleNumber,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      bannerImage: bannerImage ?? this.bannerImage,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      totalTopics: totalTopics ?? this.totalTopics,
      completedTopics: completedTopics ?? this.completedTopics,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      isLocked: isLocked ?? this.isLocked,
      lockReason: lockReason ?? this.lockReason,
      requiredModuleId: requiredModuleId ?? this.requiredModuleId,
      requiredModuleNumber: requiredModuleNumber ?? this.requiredModuleNumber,
      requiredModuleTitle: requiredModuleTitle ?? this.requiredModuleTitle,
      hasPretest: hasPretest ?? this.hasPretest,
      pretestScore: pretestScore ?? this.pretestScore,
      allTopicsDone: allTopicsDone ?? this.allTopicsDone,
      hasPosttest: hasPosttest ?? this.hasPosttest,
      completedAt: completedAt ?? this.completedAt,
      hasExplicitLock: hasExplicitLock ?? this.hasExplicitLock,
    );
  }

  /// Normalizes global Pre-Test and sequential module locks across a module list.
  /// Empty modules (`totalTopics == 0`) do not block subsequent modules.
  static List<DashboardModuleModel> resolveSequentialLocks(
    List<DashboardModuleModel> items, {
    GlobalPretestStatus? pretestStatus,
  }) {
    if (items.isEmpty) return const <DashboardModuleModel>[];

    final bool globalPretestDone;
    if (pretestStatus != null) {
      globalPretestDone = pretestStatus.hasCompletedPretest;
    } else if (items.any(
      (m) => m.lockReason == ModuleLockReason.pretestRequired,
    )) {
      globalPretestDone = false;
    } else if (items.any(
      (m) =>
          m.hasPretest ||
          m.pretestScore != null ||
          m.completedTopics > 0 ||
          m.progressPercentage > 0,
    )) {
      globalPretestDone = true;
    } else {
      globalPretestDone = false;
    }

    if (!globalPretestDone) {
      return [
        for (final m in items)
          (m.hasExplicitLock && !m.isLocked)
              ? m
              : m.copyWith(
                  isLocked: true,
                  lockReason: ModuleLockReason.pretestRequired,
                  hasPretest: false,
                ),
      ];
    }

    final resolved = <DashboardModuleModel>[];
    DashboardModuleModel? blockingModule;
    for (final m in items) {
      bool locked;
      ModuleLockReason reason;
      int? reqId = m.requiredModuleId;
      int? reqNum = m.requiredModuleNumber;
      String? reqTitle = m.requiredModuleTitle;

      if (m.hasExplicitLock) {
        locked = m.isLocked;
        reason = locked
            ? (m.lockReason == ModuleLockReason.none ||
                      m.lockReason == ModuleLockReason.pretestRequired
                  ? ModuleLockReason.previousModuleIncomplete
                  : m.lockReason)
            : ModuleLockReason.none;
        if (locked &&
            reason == ModuleLockReason.previousModuleIncomplete &&
            blockingModule != null) {
          reqId ??= blockingModule.id;
          reqNum ??= blockingModule.moduleNumber;
          reqTitle ??= blockingModule.title;
        }
      } else if (m.isLocked) {
        locked = true;
        reason =
            m.lockReason == ModuleLockReason.none ||
                m.lockReason == ModuleLockReason.pretestRequired
            ? ModuleLockReason.previousModuleIncomplete
            : m.lockReason;
        if (reason == ModuleLockReason.previousModuleIncomplete &&
            blockingModule != null) {
          reqId ??= blockingModule.id;
          reqNum ??= blockingModule.moduleNumber;
          reqTitle ??= blockingModule.title;
        }
      } else if (blockingModule != null &&
          !m.isTopicsCompleted &&
          m.completedTopics == 0 &&
          m.progressPercentage == 0) {
        locked = true;
        reason = ModuleLockReason.previousModuleIncomplete;
        reqId = blockingModule.id;
        reqNum = blockingModule.moduleNumber;
        reqTitle = blockingModule.title;
      } else {
        locked = false;
        reason = ModuleLockReason.none;
      }

      final next = m.copyWith(
        hasPretest: true,
        isLocked: locked,
        lockReason: reason,
        requiredModuleId: reqId,
        requiredModuleNumber: reqNum,
        requiredModuleTitle: reqTitle,
      );
      resolved.add(next);

      if (blockingModule == null && !m.isEmptyModule && !m.isTopicsCompleted) {
        blockingModule = next;
      }
    }
    return resolved;
  }

  static int? _parseOptionalInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString().trim());
  }

  factory DashboardModuleModel.fromJson(Map<String, dynamic> json) {
    final rawCompletedAt = json['completed_at']?.toString().trim();
    final hasExplicitLock = json.containsKey('is_locked');
    final isLocked = json['is_locked'] == true;
    final hasPretest = json['has_pretest'] == true;
    final reqId = _parseOptionalInt(json['required_module_id']);
    final reqNum = _parseOptionalInt(json['required_module_number']);
    final rawReqTitle = json['required_module_title']?.toString().trim();

    return DashboardModuleModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      moduleNumber: json['module_number'] is int
          ? json['module_number']
          : int.tryParse(json['module_number']?.toString() ?? '1') ?? 1,
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString(),
      bannerImage: json['banner_image']?.toString(),
      estimatedTime: json['estimated_time']?.toString(),
      totalTopics: json['total_topics'] is int
          ? json['total_topics']
          : int.tryParse(json['total_topics']?.toString() ?? '0') ?? 0,
      completedTopics: json['completed_topics'] is int
          ? json['completed_topics']
          : int.tryParse(json['completed_topics']?.toString() ?? '0') ?? 0,
      progressPercentage: json['progress_percentage'] is int
          ? json['progress_percentage']
          : int.tryParse(json['progress_percentage']?.toString() ?? '0') ?? 0,
      isLocked: isLocked,
      lockReason: ModuleLockReason.fromRaw(
        json['lock_reason'],
        isLocked: isLocked,
        hasPretest: hasPretest,
        requiredModuleId: reqId,
        requiredModuleNumber: reqNum,
      ),
      requiredModuleId: reqId,
      requiredModuleNumber: reqNum,
      requiredModuleTitle:
          rawReqTitle != null && rawReqTitle.isNotEmpty ? rawReqTitle : null,
      hasPretest: hasPretest,
      pretestScore: _parseOptionalInt(json['pretest_score']),
      allTopicsDone: json['all_topics_done'] == true,
      hasPosttest: json['has_posttest'] == true,
      completedAt: (rawCompletedAt == null || rawCompletedAt.isEmpty)
          ? null
          : DateTime.tryParse(rawCompletedAt)?.toLocal(),
      hasExplicitLock: hasExplicitLock,
    );
  }
}

class DashboardDataModel {
  final UserModel? user;
  final List<DashboardModuleModel> modules;
  final List<dynamic> posters;
  final Map<String, dynamic>? selfcare;
  final GlobalPretestStatus? pretestStatus;
  final GlobalPosttestStatus? posttestStatus;

  DashboardDataModel({
    this.user,
    List<DashboardModuleModel> modules = const [],
    this.posters = const [],
    this.selfcare,
    this.pretestStatus,
    this.posttestStatus,
  }) : modules = DashboardModuleModel.resolveSequentialLocks(
         modules,
         pretestStatus: pretestStatus,
       );

  factory DashboardDataModel.fromJson(
    Map<String, dynamic> json, {
    DateTime? serverTime,
    DateTime? syncedAt,
  }) {
    UserModel? parsedUser;
    if (json['user'] is Map<String, dynamic>) {
      parsedUser = UserModel.fromJson(json['user']);
    }

    final parsedPretest = GlobalPretestStatus.maybeFromDynamic(
      json['pretest_status'],
    );

    List<DashboardModuleModel> parsedModules = [];
    if (json['modules'] is List) {
      parsedModules = (json['modules'] as List)
          .map((e) => DashboardModuleModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    GlobalPosttestStatus? parsedPosttest;
    final rawPosttest =
        json['posttest_gate'] ?? json['posttest'] ?? json['posttest_status'];
    if (rawPosttest is Map<String, dynamic>) {
      parsedPosttest = GlobalPosttestStatus.fromJson(
        rawPosttest,
        serverTime: serverTime,
        syncedAt: syncedAt,
      );
    }

    return DashboardDataModel(
      user: parsedUser,
      modules: parsedModules,
      posters: json['posters'] is List ? json['posters'] : [],
      selfcare: json['selfcare'] is Map<String, dynamic>
          ? json['selfcare']
          : null,
      pretestStatus: parsedPretest,
      posttestStatus: parsedPosttest,
    );
  }
}
