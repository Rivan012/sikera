import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import 'education_controller.dart';
import 'widgets/global_posttest_card.dart';
import 'widgets/module_banner.dart';

class ModuleDetailPage extends StatefulWidget {
  const ModuleDetailPage({super.key});

  @override
  State<ModuleDetailPage> createState() => _ModuleDetailPageState();
}

class _ModuleDetailPageState extends State<ModuleDetailPage> {
  final EducationController controller = Get.find<EducationController>();
  late int moduleId;

  @override
  void initState() {
    super.initState();
    moduleId = (Get.arguments is int)
        ? Get.arguments as int
        : (Get.arguments is Map ? (Get.arguments['moduleId'] ?? 1) : 1);
    controller.fetchModuleDetail(moduleId);
    if (controller.posttestStatus.value == null ||
        !controller.posttestStatus.value!.hasCompletedPosttest) {
      controller.fetchGlobalPosttestStatus();
    }
  }

  void _startPretest(int id) {
    controller.fetchPretest(id);
    Get.toNamed(Routes.EDUCATION_PRETEST, arguments: id)?.then((_) {
      controller.refreshAllProgress(id);
    });
  }

  void _openRequiredModule(int targetId) {
    setState(() {
      moduleId = targetId;
    });
    controller.fetchModuleDetail(targetId);
  }

  void _startGlobalPosttest() {
    controller.fetchGlobalPosttest();
    Get.toNamed(
      Routes.EDUCATION_POSTTEST,
      arguments: const {'global': true},
    )?.then((_) {
      controller.refreshAllProgress(moduleId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Modul'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            controller.refreshAllProgress(moduleId);
            Get.back();
          },
        ),
      ),
      body: Obx(() {
        final module = controller.currentModule.value;

        return StateView(
          isLoading: controller.isLoading.value,
          errorMessage: controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: module == null,
          emptyMessage: 'Detail modul tidak ditemukan.',
          emptyIcon: Icons.menu_book_outlined,
          onRetry: () => controller.fetchModuleDetail(moduleId),
          child: module == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  color: AppTheme.primary,
                  onRefresh: () => controller.refreshAllProgress(moduleId),
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 16.0,
                          ),
                          child: (module.isLockedForPretest ||
                                  (!module.isLocked &&
                                      !module.hasPretest &&
                                      !controller
                                          .effectivePretestStatus
                                          .hasCompletedPretest))
                              ? _buildPretestGate(context, module, isDark)
                              : module.isLocked
                              ? _buildSequentialLockGate(
                                  context,
                                  module,
                                  isDark,
                                )
                              : _buildUnlockedModuleContent(
                                  context,
                                  module,
                                  isDark,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildPretestGate(
    BuildContext context,
    ModuleDetailModel module,
    bool isDark,
  ) {
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final topicCount = module.topics.length;

    return Column(
      key: const ValueKey('pretest-gate-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Modul ${module.moduleNumber}: ${module.title}',
          image: true,
          excludeSemantics: true,
          child: ModuleBanner(
            moduleId: module.id,
            bannerImage: module.bannerImage,
            moduleNumber: module.moduleNumber,
            title: module.title,
            useModuleFallback: true,
            height: 165,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Modul ${module.moduleNumber}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          module.title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: headingColor,
          ),
        ),
        if (module.description != null && module.description!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            module.description!,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: secondaryColor,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: isDark ? null : AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.softAccentSurfaceDark
                          : AppTheme.primary50,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(
                      Icons.assignment_outlined,
                      color: accentColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pre-Test Awal Sebelum Belajar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          topicCount > 0
                              ? 'Kerjakan Pre-Test awal satu kali terlebih dahulu untuk membuka Modul 1 ($topicCount submateri). Modul berikutnya terbuka berurutan setelah modul sebelumnya selesai.'
                              : 'Kerjakan Pre-Test awal satu kali terlebih dahulu sebelum mengakses materi pembelajaran.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.elevatedSurfaceDark
                      : AppTheme.pocketSurfaceLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: accentColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pre-Test hanya dikerjakan satu kali di awal sebelum Modul 1 dibuka.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: secondaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                key: const ValueKey('pretest-gate-start-btn'),
                onPressed: () => _startPretest(module.id),
                icon: const Icon(Icons.play_arrow_rounded, size: 22),
                label: const Text(
                  'Mulai Pre-Test Awal',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const ValueKey('pretest-gate-back-btn'),
                onPressed: () => Get.back(),
                child: const Text(
                  'Kembali ke Daftar Modul',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSequentialLockGate(
    BuildContext context,
    ModuleDetailModel module,
    bool isDark,
  ) {
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final reqNum = module.effectiveRequiredModuleNumber;
    final reqTitle = module.requiredModuleTitle?.trim() ?? '';
    final resolvedReqId =
        module.requiredModuleId ??
        controller.resolvedModules
            .firstWhereOrNull((m) => m.moduleNumber == reqNum)
            ?.id;

    return Column(
      key: const ValueKey('module-locked-gate-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Modul ${module.moduleNumber}: ${module.title}',
          image: true,
          excludeSemantics: true,
          child: ModuleBanner(
            moduleId: module.id,
            bannerImage: module.bannerImage,
            moduleNumber: module.moduleNumber,
            title: module.title,
            useModuleFallback: true,
            height: 165,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Modul ${module.moduleNumber}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          module.title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: headingColor,
          ),
        ),
        if (module.description != null && module.description!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            module.description!,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: secondaryColor,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: isDark ? null : AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.softAccentSurfaceDark
                          : AppTheme.primary50,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      color: accentColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modul ${module.moduleNumber} Masih Terkunci',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          reqTitle.isNotEmpty
                              ? 'Selesaikan seluruh subbab pada Modul $reqNum ($reqTitle) terlebih dahulu untuk membuka modul ini.'
                              : 'Selesaikan seluruh subbab pada Modul $reqNum terlebih dahulu untuk membuka modul ini.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.elevatedSurfaceDark
                      : AppTheme.pocketSurfaceLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: accentColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Modul dibuka berurutan agar materi dipelajari secara bertahap.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: secondaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (resolvedReqId != null && resolvedReqId > 0) ...[
                ElevatedButton.icon(
                  key: const ValueKey('module-locked-open-prev-btn'),
                  onPressed: () => _openRequiredModule(resolvedReqId),
                  icon: const Icon(Icons.menu_book_rounded, size: 20),
                  label: Text(
                    'Buka Modul $reqNum',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  key: const ValueKey('module-locked-back-btn'),
                  onPressed: () => Get.back(),
                  child: const Text(
                    'Kembali ke Daftar Modul',
                    textAlign: TextAlign.center,
                  ),
                ),
              ] else
                ElevatedButton(
                  key: const ValueKey('module-locked-back-btn'),
                  onPressed: () => Get.back(),
                  child: const Text(
                    'Kembali ke Daftar Modul',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _openSubchapter(
    ModuleDetailModel module,
    SubchapterGroup group, {
    LessonSection? initialSection,
  }) {
    if (group.isLocked) {
      Get.snackbar(
        'Subbab Terkunci',
        'Selesaikan subbab sebelumnya terlebih dahulu untuk membuka materi ini.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }
    final topicIds = group.topicIds;
    if (topicIds.isEmpty) return;

    controller.fetchSubchapter(
      module.id,
      topicIds,
      subchapterCode: group.code,
    );
    Get.toNamed(
      Routes.EDUCATION_TOPIC,
      arguments: {
        'moduleId': module.id,
        'topicId': topicIds.first,
        'topicIds': topicIds,
        if (group.code.isNotEmpty) 'subchapterCode': group.code,
        'initialSection': ?initialSection,
      },
    )?.then((_) {
      controller.refreshAllProgress(module.id);
    });
  }

  Widget _buildUnlockedModuleContent(
    BuildContext context,
    ModuleDetailModel module,
    bool isDark,
  ) {
    final subchapters = module.subchapters;
    final completedSubchapters = subchapters.where((g) => g.isCompleted).length;
    final posttestStatus = controller.effectivePosttestStatus;
    final now = controller.nowProvider();
    final delayLabel = posttestStatus.formatDelayLabel(titleCase: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildModuleHeader(module, isDark),
        const SizedBox(height: 20),
        _buildStepLabel(
          'Daftar Subbab',
          '$completedSubchapters/${subchapters.length} Selesai',
          isDark,
        ),
        const SizedBox(height: 10),
        _buildSubchaptersList(context, module, subchapters, isDark),
        const SizedBox(height: 20),
        _buildStepLabel(
          'Evaluasi Akhir',
          delayLabel.isNotEmpty
              ? 'Post-Test ($delayLabel Setelah Semua Modul)'
              : 'Post-Test (Setelah Semua Modul)',
          isDark,
        ),
        const SizedBox(height: 10),
        GlobalPosttestCard(
          status: posttestStatus,
          now: now,
          nowProvider: () => controller.nowProvider(),
          onStartPosttest: _startGlobalPosttest,
          onViewModules: () => Get.back(),
          onRefreshStatus: () =>
              controller.fetchGlobalPosttestStatus(forceRefresh: true),
          isSyncing: controller.isLoadingPosttestStatus.value,
          syncError: controller.posttestStatusError.value,
          onRetrySync: () =>
              controller.fetchGlobalPosttestStatus(forceRefresh: true),
          isReminderEnabled: controller.isPosttestReminderEnabled.value,
          isReminderScheduled: controller.isPosttestReminderScheduled.value,
          scheduledReminderAt: controller.scheduledPosttestReminderAt.value,
          isTogglingReminder: controller.isTogglingPosttestReminder.value,
          onToggleReminder: controller.togglePosttestReminder,
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildStepLabel(String stepNumber, String title, bool isDark) {
    return Text(
      '$stepNumber · $title',
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: isDark ? AppTheme.textPrimaryDark : AppTheme.primary900,
      ),
    );
  }

  Widget _buildModuleHeader(ModuleDetailModel module, bool isDark) {
    final completedCount = module.topics
        .where((TopicModel t) => t.isCompleted == true)
        .length;
    final totalCount = module.topics.length;
    final bool isModuleTopicsDone =
        totalCount > 0 && completedCount >= totalCount;
    final statusColor = isDark ? const Color(0xFF4ADE80) : AppTheme.success;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Modul ${module.moduleNumber}: ${module.title}',
          image: true,
          excludeSemantics: true,
          child: ModuleBanner(
            moduleId: module.id,
            bannerImage: module.bannerImage,
            moduleNumber: module.moduleNumber,
            title: module.title,
            useModuleFallback: true,
            height: 165,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (module.description != null &&
                  module.description!.isNotEmpty) ...[
                Text(
                  module.description!,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: isDark
                        ? AppTheme.textSecondaryDark
                        : AppTheme.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: statusColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pre-Test awal selesai, akses modul terbuka',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.assignment_turned_in_rounded,
                    size: 18,
                    color: isDark ? AppTheme.primary500 : AppTheme.primary700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$completedCount dari $totalCount submateri tuntas',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.primary900,
                      ),
                    ),
                  ),
                ],
              ),
              if (isModuleTopicsDone) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Semua submateri modul ini selesai',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubchaptersList(
    BuildContext context,
    ModuleDetailModel module,
    List<SubchapterGroup> subchapters,
    bool isDark,
  ) {
    if (subchapters.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
          ),
          boxShadow: isDark ? null : AppTheme.cardShadow,
        ),
        child: Center(
          child: Text(
            'Belum ada submateri yang tersedia pada modul ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppTheme.textSecondaryDark
                  : AppTheme.textSecondaryLight,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < subchapters.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildSubchapterCard(context, module, subchapters[i], i, isDark),
        ],
      ],
    );
  }

  Widget _buildSubchapterCard(
    BuildContext context,
    ModuleDetailModel module,
    SubchapterGroup group,
    int index,
    bool isDark,
  ) {
    final isDone = group.isCompleted;
    final isLocked = group.isLocked;
    final isInProgress = group.isInProgress;

    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final mutedColor = isDark
        ? AppTheme.textMutedDark
        : AppTheme.textMutedLight;
    final accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final successColor = isDark ? const Color(0xFF4ADE80) : AppTheme.success;
    final badgeText = group.code.isNotEmpty ? group.code : '${index + 1}';

    final statusText = isDone
        ? 'Selesai dipelajari'
        : isLocked
        ? 'Terkunci. Selesaikan subbab sebelumnya.'
        : isInProgress
        ? 'Sedang dipelajari'
        : 'Siap dipelajari';
    final statusColor = isDone
        ? successColor
        : isLocked
        ? mutedColor
        : accentColor;

    final sections = group.availableSections;
    final chipItems =
        <({LessonSection section, IconData icon, String label})>[
          for (final sec in sections)
            switch (sec) {
              LessonSection.pdf => (
                section: sec,
                icon: group.hasPdf
                    ? Icons.picture_as_pdf_outlined
                    : Icons.menu_book_outlined,
                label: group.hasPdf ? 'PDF' : 'Bacaan',
              ),
              LessonSection.video => (
                section: sec,
                icon: Icons.play_circle_outline_rounded,
                label: 'Video',
              ),
              LessonSection.quiz => (
                section: sec,
                icon: Icons.quiz_outlined,
                label: group.totalQuizQuestions > 0
                    ? 'Kuis (${group.totalQuizQuestions})'
                    : 'Kuis',
              ),
            },
        ];

    return Container(
      key: ValueKey('subchapter-card-${group.key}'),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: isDone
              ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
              : borderColor,
          width: 1.2,
        ),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('subchapter-open-${group.key}'),
          onTap: () => _openSubchapter(module, group),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDone
                            ? (isDark
                                  ? AppTheme.primary500
                                  : AppTheme.primary900)
                            : isLocked
                            ? (isDark
                                  ? AppTheme.elevatedSurfaceDark
                                  : AppTheme.backgroundLight)
                            : (isDark
                                  ? AppTheme.softAccentSurfaceDark
                                  : AppTheme.primary50),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Center(
                        child: Text(
                          badgeText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: isDone
                                ? (isDark ? AppTheme.primary900 : Colors.white)
                                : isLocked
                                ? mutedColor
                                : (isDark
                                      ? AppTheme.primary200
                                      : AppTheme.primary900),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.title,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: isLocked ? secondaryColor : headingColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isDone
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Icon(
                        isDone
                            ? Icons.check_circle_rounded
                            : isLocked
                            ? Icons.lock_rounded
                            : Icons.chevron_right_rounded,
                        size: isDone ? 24 : 22,
                        color: isDone
                            ? successColor
                            : isLocked
                            ? mutedColor
                            : accentColor,
                      ),
                    ),
                  ],
                ),
                if (chipItems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in chipItems)
                        Semantics(
                          button: !isLocked,
                          label: 'Buka ${item.label} pada ${group.title}',
                          child: Material(
                            color: isLocked
                                ? (isDark
                                      ? AppTheme.elevatedSurfaceDark
                                      : AppTheme.backgroundLight)
                                : (isDark
                                      ? AppTheme.softAccentSurfaceDark
                                      : AppTheme.pocketSurfaceLight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                              side: BorderSide(
                                color: isLocked
                                    ? borderColor
                                    : (isDark
                                          ? AppTheme.primary500.withValues(
                                              alpha: 0.45,
                                            )
                                          : AppTheme.strongBorderLight),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: ValueKey(
                                'subchapter-${group.key}-${item.section.name}',
                              ),
                              onTap: isLocked
                                  ? null
                                  : () => _openSubchapter(
                                      module,
                                      group,
                                      initialSection: item.section,
                                    ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                  minWidth: 44,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        item.icon,
                                        size: 17,
                                        color: isLocked
                                            ? mutedColor
                                            : accentColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          item.label,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: isLocked
                                                ? mutedColor
                                                : headingColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
