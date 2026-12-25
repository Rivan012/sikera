import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import 'education_controller.dart';
import 'widgets/global_posttest_card.dart';
import 'widgets/module_banner.dart';

class EducationTab extends StatefulWidget {
  const EducationTab({super.key, this.standalone = false});

  final bool standalone;

  @override
  State<EducationTab> createState() => _EducationTabState();
}

class _EducationTabState extends State<EducationTab> {
  bool _pretestExpanded = true;
  bool _materiExpanded = true;
  bool _posttestExpanded = true;

  EducationController get controller => Get.find<EducationController>();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Materi'),
        automaticallyImplyLeading: widget.standalone,
      ),
      body: Obx(() {
        final modules = controller.resolvedModules;
        final pretestStatus = controller.effectivePretestStatus;
        final completed = modules
            .where((m) => !m.isEmptyModule && m.isTopicsCompleted)
            .length;
        final activeModules = modules.any((m) => !m.isEmptyModule)
            ? modules.where((m) => !m.isEmptyModule).toList()
            : modules;
        final progress = activeModules.isEmpty
            ? 0
            : (activeModules.fold<int>(
                        0,
                        (sum, m) => sum + m.progressPercentage,
                      ) /
                      activeModules.length)
                  .round();
        final posttestStatus = controller.effectivePosttestStatus;
        final now = controller.nowProvider();

        return StateView(
          isLoading: controller.isLoading.value,
          loadingMessage: 'Memuat materi edukasi...',
          errorMessage: controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: modules.isEmpty,
          emptyMessage: 'Belum ada materi yang tersedia.',
          emptyIcon: Icons.menu_book_outlined,
          onRetry: controller.fetchModules,
          child: RefreshIndicator(
            color: AppTheme.primary700,
            onRefresh: () => controller.fetchModules(forceRefresh: true),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    _progressSummary(
                      context,
                      modules: modules,
                      activeTotal: activeModules.length,
                      completed: completed,
                      progress: progress,
                      pretestCompleted: pretestStatus.hasCompletedPretest,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),
                    _buildAccordionSection(
                      sectionKey: const ValueKey('education-section-pretest'),
                      title: '1. Pre Test',
                      expanded: _pretestExpanded,
                      onToggle: () => setState(
                        () => _pretestExpanded = !_pretestExpanded,
                      ),
                      isDark: isDark,
                      child: _globalPretestCard(
                        pretestStatus: pretestStatus,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildAccordionSection(
                      sectionKey: const ValueKey('education-section-materi'),
                      title: '2. Materi',
                      expanded: _materiExpanded,
                      onToggle: () => setState(
                        () => _materiExpanded = !_materiExpanded,
                      ),
                      isDark: isDark,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var index = 0;
                            index < modules.length;
                            index++
                          ) ...[
                            if (index > 0) const SizedBox(height: 12),
                            _moduleCard(modules[index], isDark),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildAccordionSection(
                      sectionKey: const ValueKey('education-section-posttest'),
                      title: '3. Post Test',
                      expanded: _posttestExpanded,
                      onToggle: () => setState(
                        () => _posttestExpanded = !_posttestExpanded,
                      ),
                      isDark: isDark,
                      child: GlobalPosttestCard(
                        status: posttestStatus,
                        now: now,
                        nowProvider: () => controller.nowProvider(),
                        onStartPosttest: _openGlobalPosttest,
                        onRefreshStatus: () =>
                            controller.fetchGlobalPosttestStatus(
                              forceRefresh: true,
                            ),
                        isSyncing: controller.isLoadingPosttestStatus.value,
                        syncError: controller.posttestStatusError.value,
                        onRetrySync: () => controller.fetchGlobalPosttestStatus(
                          forceRefresh: true,
                        ),
                        isReminderEnabled:
                            controller.isPosttestReminderEnabled.value,
                        isReminderScheduled:
                            controller.isPosttestReminderScheduled.value,
                        scheduledReminderAt:
                            controller.scheduledPosttestReminderAt.value,
                        isTogglingReminder:
                            controller.isTogglingPosttestReminder.value,
                        onToggleReminder: controller.togglePosttestReminder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  void _openModule(int moduleId) {
    controller.fetchModuleDetail(moduleId);
    Get.toNamed(
      Routes.EDUCATION_MODULE_DETAIL,
      arguments: moduleId,
    )?.then((_) {
      controller.fetchModules(forceRefresh: true);
    });
  }

  void _openGlobalPretest([int? targetModuleId]) {
    final resolvedId = targetModuleId ?? controller.firstActiveModuleId;
    controller.fetchPretest(resolvedId);
    Get.toNamed(
      Routes.EDUCATION_PRETEST,
      arguments: resolvedId,
    )?.then((_) {
      controller.fetchModules(forceRefresh: true);
    });
  }

  void _onModuleTap(DashboardModuleModel module) {
    if (!module.isTopicsCompleted && module.isLockedForPretest) {
      _openGlobalPretest(module.id);
      return;
    }
    _openModule(module.id);
  }

  void _openGlobalPosttest() {
    controller.fetchGlobalPosttest();
    Get.toNamed(
      Routes.EDUCATION_POSTTEST,
      arguments: const {'global': true},
    )?.then((_) {
      controller.fetchModules(forceRefresh: true);
    });
  }

  Widget _progressSummary(
    BuildContext context, {
    required List<DashboardModuleModel> modules,
    required int activeTotal,
    required int completed,
    required int progress,
    required bool pretestCompleted,
    required bool isDark,
  }) {
    final total = activeTotal > 0 ? activeTotal : modules.length;
    final completedTopics = modules.fold<int>(
      0,
      (sum, m) => sum + m.completedTopics,
    );
    final totalTopics = modules.fold<int>(0, (sum, m) => sum + m.totalTopics);
    final firstActive =
        modules.firstWhereOrNull((m) => !m.isEmptyModule) ??
        modules.firstOrNull;
    final nextModule = pretestCompleted
        ? (modules.firstWhereOrNull(
                (m) =>
                    !m.isLocked &&
                    !m.isEmptyModule &&
                    m.progressPercentage > 0 &&
                    !m.isTopicsCompleted,
              ) ??
              modules.firstWhereOrNull(
                (m) => !m.isLocked && !m.isEmptyModule && !m.isTopicsCompleted,
              ))
        : null;
    final allDone = total > 0 && completed >= total;
    final headline = !pretestCompleted
        ? 'Mulai dari Pre-Test Awal'
        : allDone
        ? 'Semua materi tuntas'
        : progress > 0
        ? 'Lanjutkan progres belajarmu'
        : 'Mulai perjalanan belajarmu';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scaledBody = MediaQuery.textScalerOf(context).scale(14);

    const navyColor = Color(0xFF163352);
    final pillBg = Colors.white.withValues(alpha: 0.86);
    const ringTrackColor = Color(0xFFD0DCE8);
    const ringFillColor = navyColor;
    const skyColor = Color(0xFFC6F2F6);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 290 || scaledBody > 18;
        final pad = constraints.maxWidth < 340 ? 16.0 : 20.0;
        final topPad = (constraints.maxWidth * 0.14).clamp(48.0, 68.0);
        final targetFraction = (progress / 100).clamp(0.0, 1.0);

        final summaryTexts = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: navyColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  ),
                  child: const Text(
                    'Kemajuan belajar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (compact)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: Text(
                      '$progress%',
                      style: const TextStyle(
                        color: navyColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              headline,
              style: const TextStyle(
                color: navyColor,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.22,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              ),
              child: Text(
                '$completed dari $total modul selesai',
                style: const TextStyle(
                  color: navyColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        );

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            boxShadow: isDark ? null : AppTheme.elevatedCardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          skyColor,
                          Color(0xFFE7F9FD),
                          Color(0xFFF6FDFF),
                        ],
                        stops: [0.0, 0.62, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Stack(
                      children: [
                        Image.asset(
                          'assets/banner/education_progress_banner.png',
                          width: double.infinity,
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                        ),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 28,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x00E7F9FD),
                                  Color(0xFFE7F9FD),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, topPad, pad, pad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (compact)
                        summaryTexts
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: summaryTexts),
                            const SizedBox(width: 14),
                            Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: _ProgressRing(
                                progress: targetFraction,
                                label: '$progress%',
                                size: constraints.maxWidth >= 480 ? 80 : 72,
                                trackColor: ringTrackColor,
                                fillColor: ringFillColor,
                                textColor: navyColor,
                                reduceMotion: reduceMotion,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 14),
                      Semantics(
                        label: 'Rata-rata kemajuan belajar',
                        value: '$progress%',
                        child: ExcludeSemantics(
                          child: LayoutBuilder(
                            builder: (context, barConstraints) {
                              const thumbSize = 28.0;
                              const barHeight = 14.0;
                              final trackWidth = barConstraints.maxWidth;
                              final maxThumbX = math.max(
                                0.0,
                                trackWidth - thumbSize,
                              );
                              return TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: reduceMotion ? targetFraction : 0.0,
                                  end: targetFraction,
                                ),
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) {
                                  final clamped = value.clamp(0.0, 1.0);
                                  final thumbLeft = maxThumbX * clamped;
                                  final fillWidth = clamped <= 0.001
                                      ? 0.0
                                      : clamped >= 0.999
                                      ? trackWidth
                                      : (thumbLeft + thumbSize / 2).clamp(
                                          0.0,
                                          trackWidth,
                                        );
                                  return SizedBox(
                                    height: thumbSize,
                                    child: Stack(
                                      alignment: Alignment.centerLeft,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            AppTheme.radiusPill,
                                          ),
                                          child: SizedBox(
                                            height: barHeight,
                                            width: trackWidth,
                                            child: Stack(
                                              alignment: Alignment.centerLeft,
                                              children: [
                                                const Positioned.fill(
                                                  child: ColoredBox(
                                                    color: ringTrackColor,
                                                  ),
                                                ),
                                                if (fillWidth > 0)
                                                  Container(
                                                    width: fillWidth,
                                                    height: barHeight,
                                                    decoration: BoxDecoration(
                                                      color: navyColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppTheme.radiusPill,
                                                          ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: thumbLeft,
                                          child: Image.asset(
                                            'assets/banner/education_progress_thumb.png',
                                            width: thumbSize,
                                            height: thumbSize,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pillBg,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: Color(0xFF2E7D32),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '$completedTopics/$totalTopics submateri tuntas',
                                    style: const TextStyle(
                                      color: navyColor,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!pretestCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.assignment_outlined,
                                    size: 16,
                                    color: navyColor,
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Tahap 1: Pre-Test Awal (1x)',
                                      style: TextStyle(
                                        color: navyColor,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (nextModule != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.menu_book_outlined,
                                    size: 16,
                                    color: navyColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Aktif: Modul ${nextModule.moduleNumber}',
                                      style: const TextStyle(
                                        color: navyColor,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (!pretestCompleted) ...[
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const ValueKey('education-continue-cta'),
                          onPressed: () => _openGlobalPretest(firstActive?.id),
                          style: FilledButton.styleFrom(
                            backgroundColor: navyColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.assignment_outlined, size: 20),
                          label: const Text(
                            'Mulai Pre-Test Awal',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ] else if (nextModule != null) ...[
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const ValueKey('education-continue-cta'),
                          onPressed: () => _openModule(nextModule.id),
                          style: FilledButton.styleFrom(
                            backgroundColor: navyColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: Text(
                            nextModule.progressPercentage > 0
                                ? 'Lanjutkan Modul ${nextModule.moduleNumber}'
                                : 'Mulai Modul ${nextModule.moduleNumber}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccordionSection({
    required Key sectionKey,
    required String title,
    required bool expanded,
    required VoidCallback onToggle,
    required bool isDark,
    required Widget child,
  }) {
    final containerBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final headerBg = isDark
        ? AppTheme.softAccentSurfaceDark
        : AppTheme.primary50.withValues(alpha: 0.65);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final iconColor = isDark ? AppTheme.primary200 : AppTheme.primary700;

    return Container(
      key: sectionKey,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: headerBg,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: iconColor,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded) ...[const SizedBox(height: 12), child],
        ],
      ),
    );
  }

  Widget _globalPretestCard({
    required GlobalPretestStatus pretestStatus,
    required bool isDark,
  }) {
    final done = pretestStatus.hasCompletedPretest;
    final score = pretestStatus.score;
    final submittedLabel = pretestStatus.submittedAtLabel;
    final totalQuestions = pretestStatus.totalQuestions;

    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final accentColor = done
        ? (isDark ? const Color(0xFF4ADE80) : AppTheme.success)
        : (isDark ? AppTheme.primary200 : AppTheme.primary700);
    final surfaceColor = done
        ? (isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight)
        : (isDark ? AppTheme.softAccentSurfaceDark : AppTheme.primary50);
    final borderColor = done
        ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
        : (isDark ? AppTheme.primary500 : AppTheme.strongBorderLight);

    final String description;
    if (done) {
      if (score != null) {
        final dateSuffix =
            submittedLabel != null && submittedLabel.trim().isNotEmpty
            ? ' · ${submittedLabel.trim()}'
            : '';
        description = 'Skor Pre-Test: $score/100$dateSuffix';
      } else {
        description =
            'Pre-Test awal telah diselesaikan. Modul belajar terbuka secara berurutan.';
      }
    } else {
      description = totalQuestions > 0
          ? 'Kerjakan Pre-Test awal satu kali ($totalQuestions soal) untuk membuka akses Modul 1.'
          : 'Kerjakan Pre-Test awal satu kali sebelum mempelajari Modul 1.';
    }

    return Container(
      key: const ValueKey('global-pretest-card'),
      padding: const EdgeInsets.all(16),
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  done ? Icons.verified_rounded : Icons.assignment_outlined,
                  color: accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Pre-Test Awal',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSm,
                            ),
                          ),
                          child: Text(
                            done ? 'Selesai' : 'Wajib 1x',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!done) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: const ValueKey('start-global-pretest-btn'),
              onPressed: () => _openGlobalPretest(),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text(
                'Mulai Pre-Test Awal',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _moduleCard(DashboardModuleModel module, bool isDark) {
    return Material(
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
          ),
        ),
        child: _moduleRow(module, isDark),
      ),
    );
  }

  Widget _moduleRow(DashboardModuleModel module, bool isDark) {
    final progress = module.progressPercentage.clamp(0, 100);
    final completed = !module.isEmptyModule && module.isTopicsCompleted;
    final lockedPretest = !completed && module.isLockedForPretest;
    final lockedPrevious = !completed && module.isLockedForPreviousModule;
    final isLocked = lockedPretest || lockedPrevious;
    final started = !completed && !isLocked && progress > 0;
    final reqNum = module.effectiveRequiredModuleNumber;

    final status = completed
        ? 'Selesai'
        : lockedPretest
        ? 'Terkunci · Selesaikan Pre-Test Awal'
        : lockedPrevious
        ? 'Terkunci · Selesaikan Modul $reqNum'
        : started
        ? 'Sedang dipelajari'
        : 'Belum dimulai';
    final action = completed
        ? 'Baca lagi'
        : lockedPretest
        ? 'Mulai Pre-Test'
        : lockedPrevious
        ? 'Terkunci'
        : started
        ? 'Lanjutkan'
        : 'Buka materi';
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final mutedColor = isDark
        ? AppTheme.textMutedDark
        : AppTheme.textMutedLight;
    final statusColor = completed
        ? (isDark ? const Color(0xFF4ADE80) : AppTheme.success)
        : lockedPretest
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E))
        : lockedPrevious
        ? mutedColor
        : secondaryColor;
    final actionColor = lockedPrevious
        ? mutedColor
        : (isDark ? AppTheme.primary200 : AppTheme.primary700);

    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('education-module-${module.id}'),
        focusColor: (isDark ? AppTheme.primary200 : AppTheme.primary700)
            .withValues(alpha: 0.16),
        onTap: () => _onModuleTap(module),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hasBannerSource =
                module.id > 0 || module.bannerImage?.trim().isNotEmpty == true;
            final showBanner =
                constraints.maxWidth >= 280 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18 &&
                hasBannerSource;
            final bannerWidth = showBanner
                ? (constraints.maxWidth * 0.56).clamp(164.0, 300.0)
                : 0.0;
            final textRightPadding = showBanner
                ? (constraints.maxWidth * 0.40).clamp(130.0, 210.0)
                : 16.0;

            final content = Padding(
              padding: EdgeInsets.fromLTRB(16, 16, textRightPadding, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Modul ${module.moduleNumber}',
                    style: TextStyle(
                      color: secondaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    module.title,
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.textPrimaryDark
                          : AppTheme.primary900,
                      fontSize: 17.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${module.completedTopics} dari ${module.totalTopics} submateri',
                    style: TextStyle(
                      color: secondaryColor,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (started) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress / 100,
                        minHeight: 4,
                        backgroundColor: isDark
                            ? AppTheme.borderDark
                            : AppTheme.borderLight,
                        valueColor: AlwaysStoppedAnimation(
                          isDark ? AppTheme.primary500 : AppTheme.primary700,
                        ),
                        semanticsLabel: 'Kemajuan ${module.title}',
                        semanticsValue: '$progress%',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLocked) ...[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: statusColor,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(
                              status,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: isLocked
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        action,
                        style: TextStyle(
                          color: actionColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );

            if (!showBanner) return content;

            return Stack(
              children: [
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: bannerWidth,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: isDark
                              ? const [
                                  Colors.transparent,
                                  Color(0x0D000000),
                                  Color(0x8A000000),
                                  Color(0xC8000000),
                                ]
                              : const [
                                  Colors.transparent,
                                  Color(0x14000000),
                                  Color(0xCC000000),
                                  Colors.black,
                                ],
                          stops: const [0.0, 0.30, 0.68, 1.0],
                        ).createShader(bounds),
                        child: ModuleBanner(
                          moduleId: module.id,
                          bannerImage: module.bannerImage,
                          moduleNumber: module.moduleNumber,
                          title: module.title,
                          width: bannerWidth,
                          fit: BoxFit.cover,
                          alignment: Alignment.centerRight,
                          useModuleFallback: true,
                          backgroundColor: Colors.transparent,
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                    ),
                  ),
                ),
                content,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.label,
    required this.size,
    required this.trackColor,
    required this.fillColor,
    required this.reduceMotion,
    this.textColor = Colors.white,
  });

  final double progress;
  final String label;
  final double size;
  final Color trackColor;
  final Color fillColor;
  final bool reduceMotion;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: reduceMotion ? target : 0, end: target),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => CustomPaint(
          painter: _ProgressRingPainter(
            value: value,
            trackColor: trackColor,
            fillColor: fillColor,
          ),
          child: child,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.value,
    required this.trackColor,
    required this.fillColor,
  });

  final double value;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 7.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * value,
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fillColor != fillColor;
}
