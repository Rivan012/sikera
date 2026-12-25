import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_dashboard_model.dart';
import '../../routes/app_pages.dart';
import '../main_nav/main_nav_controller.dart';
import 'controllers/admin_dashboard_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  late final AdminDashboardController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminDashboardController>()
        ? Get.find<AdminDashboardController>()
        : Get.put(AdminDashboardController());
    if (controller.dashboard.value == null &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchDashboard();
    }
  }

  void _openAdminDestination(int shellIndex, String fallbackRoute) {
    if (!widget.standalone && Get.isRegistered<MainNavController>()) {
      final nav = Get.find<MainNavController>();
      if (nav.isAdmin.value) {
        nav.changeTab(shellIndex);
        return;
      }
    }
    Get.toNamed(fallbackRoute);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        automaticallyImplyLeading: widget.standalone,
        leading: widget.standalone
            ? null
            : (widget.onOpenDrawer != null
                  ? AdminShellMenuButton(onPressed: widget.onOpenDrawer)
                  : null),
        leadingWidth: widget.standalone || widget.onOpenDrawer == null
            ? null
            : 100,
        actions: [
          IconButton(
            tooltip: 'Muat ulang ringkasan',
            onPressed: () => controller.fetchDashboard(forceRefresh: true),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Obx(() {
        final data = controller.dashboard.value;
        return StateView(
          isLoading: controller.isLoading.value && data == null,
          loadingMessage: 'Memuat ringkasan riset admin...',
          errorMessage: data == null && controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: data == null && !controller.isLoading.value,
          emptyIcon: Icons.analytics_outlined,
          emptyMessage:
              'Ringkasan dashboard belum tersedia. Muat ulang untuk mengambil data terbaru dari server.',
          onRetry: () => controller.fetchDashboard(forceRefresh: true),
          child: data == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  color: AppTheme.primary700,
                  onRefresh: () => controller.fetchDashboard(forceRefresh: true),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: [
                          _buildResearchFocusHero(context, data, isDark),
                          const SizedBox(height: 20),
                          _buildOperationalStrip(
                            context,
                            data,
                            isDark,
                            headingColor,
                            secondaryColor,
                          ),
                          const SizedBox(height: 24),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide =
                                  constraints.maxWidth >= 820 &&
                                  MediaQuery.textScalerOf(context).scale(14) <=
                                      18;
                              if (wide) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _buildModuleScoresCard(
                                        context,
                                        data,
                                        isDark,
                                        headingColor,
                                        secondaryColor,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      flex: 2,
                                      child: _buildFakultasCard(
                                        context,
                                        data,
                                        isDark,
                                        headingColor,
                                        secondaryColor,
                                      ),
                                    ),
                                  ],
                                );
                              }
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildModuleScoresCard(
                                    context,
                                    data,
                                    isDark,
                                    headingColor,
                                    secondaryColor,
                                  ),
                                  const SizedBox(height: 16),
                                  _buildFakultasCard(
                                    context,
                                    data,
                                    isDark,
                                    headingColor,
                                    secondaryColor,
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          _buildRecentEvaluationsSection(
                            context,
                            data,
                            isDark,
                            headingColor,
                            secondaryColor,
                          ),
                          const SizedBox(height: 24),
                          _buildWorkspaceShortcuts(
                            context,
                            isDark,
                            headingColor,
                            secondaryColor,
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

  Widget _buildResearchFocusHero(
    BuildContext context,
    AdminDashboardModel data,
    bool isDark,
  ) {
    final scoreDelta = data.avgPostScore - data.avgPreScore;
    final deltaPrefix = scoreDelta >= 0 ? '+' : '';
    final nGainTone = AdminColors.nGainTone(data.nGainCategory);

    return Container(
      key: const ValueKey('admin-dashboard-hero'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.surfaceDark, AppTheme.softAccentSurfaceDark],
              )
            : AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: isDark ? Border.all(color: AppTheme.borderDark) : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 640 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18;

          final leftBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Efektivitas Pembelajaran (N-Gain)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    data.avgNGain.toStringAsFixed(3),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                      fontFeatures: AdminColors.tabularFigures,
                    ),
                  ),
                  AdminStatusTag(
                    label: 'Kategori ${data.nGainCategory}',
                    tone: nGainTone,
                    icon: Icons.trending_up_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Rata-rata Pre-Test ${data.avgPreScore.toStringAsFixed(1)} ke Post-Test ${data.avgPostScore.toStringAsFixed(1)} ($deltaPrefix${scoreDelta.toStringAsFixed(1)} poin).',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ],
          );

          final rightBlock = Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Partisipasi Riset',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${data.participationRate.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontFeatures: AdminColors.tabularFigures,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${data.totalMahasiswa} mahasiswa · Pre-Test ${data.pretestDone} · Post-Test ${data.posttestDone}',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 3, child: leftBlock),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: rightBlock),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [leftBlock, const SizedBox(height: 16), rightBlock],
          );
        },
      ),
    );
  }

  Widget _buildOperationalStrip(
    BuildContext context,
    AdminDashboardModel data,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final items = [
      (
        label: 'Bank Soal Pre-Test',
        value: '${data.totalPretestQuestions} soal',
        icon: Icons.assignment_outlined,
        onTap: () => _openAdminDestination(1, Routes.ADMIN_PRETEST),
      ),
      (
        label: 'Bank Soal Post-Test',
        value: '${data.totalPosttestQuestions} soal',
        icon: Icons.quiz_outlined,
        onTap: () => _openAdminDestination(2, Routes.ADMIN_POSTTEST),
      ),
      (
        label: 'Catatan Siklus Haid',
        value: '${data.totalPeriodLogs} log',
        icon: Icons.calendar_month_outlined,
        onTap: null,
      ),
      (
        label: 'Aktivitas Harian',
        value: '${data.totalDailyActivities} catatan',
        icon: Icons.fact_check_outlined,
        onTap: null,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaled = MediaQuery.textScalerOf(context).scale(14);
        final columns = constraints.maxWidth >= 820 && scaled <= 18
            ? 4
            : constraints.maxWidth >= 460 && scaled <= 20
            ? 2
            : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.softAccentSurfaceDark
                                  : AppTheme.primary50,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                            ),
                            child: Icon(
                              item.icon,
                              size: 20,
                              color: isDark
                                  ? AppTheme.primary200
                                  : AppTheme.primary700,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.value,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: headingColor,
                                    fontFeatures: AdminColors.tabularFigures,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: secondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildModuleScoresCard(
    BuildContext context,
    AdminDashboardModel data,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Perbandingan skor Pre-Test dan Post-Test per modul',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: headingColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Menunjukkan selisih pemahaman mahasiswa setelah menyelesaikan materi.',
              style: TextStyle(fontSize: 13, color: secondaryColor),
            ),
            const SizedBox(height: 16),
            if (data.scoresByModule.isEmpty)
              Text(
                'Belum ada data skor per modul yang tercatat.',
                style: TextStyle(fontSize: 13.5, color: secondaryColor),
              )
            else
              for (var i = 0; i < data.scoresByModule.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                Text(
                  data.scoresByModule[i].modul,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 6),
                AdminScoreBar(
                  label: 'Pre-Test',
                  value: data.scoresByModule[i].pre,
                  maxValue: 100,
                  valueText: data.scoresByModule[i].pre.toStringAsFixed(1),
                  color: isDark ? AppTheme.primary200 : AppTheme.primary500,
                ),
                const SizedBox(height: 6),
                AdminScoreBar(
                  label: 'Post-Test',
                  value: data.scoresByModule[i].post,
                  maxValue: 100,
                  valueText: data.scoresByModule[i].post.toStringAsFixed(1),
                  color: isDark ? AppTheme.primary500 : AppTheme.primary700,
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildFakultasCard(
    BuildContext context,
    AdminDashboardModel data,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final maxCount = data.fakultasStats.fold<int>(
      0,
      (prev, item) => item.total > prev ? item.total : prev,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sebaran responden menurut fakultas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: headingColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jumlah akun mahasiswa aktif per fakultas.',
              style: TextStyle(fontSize: 13, color: secondaryColor),
            ),
            const SizedBox(height: 16),
            if (data.fakultasStats.isEmpty)
              Text(
                'Belum ada data sebaran fakultas.',
                style: TextStyle(fontSize: 13.5, color: secondaryColor),
              )
            else
              for (var i = 0; i < data.fakultasStats.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                AdminScoreBar(
                  label: data.fakultasStats[i].fakultas,
                  value: data.fakultasStats[i].total.toDouble(),
                  maxValue: maxCount <= 0 ? 1 : maxCount.toDouble(),
                  valueText: '${data.fakultasStats[i].total} mhs',
                  color: isDark ? AppTheme.primary500 : AppTheme.primary700,
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentEvaluationsSection(
    BuildContext context,
    AdminDashboardModel data,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text(
              'Evaluasi Terbaru',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: headingColor,
              ),
            ),
            TextButton(
              onPressed: () =>
                  _openAdminDestination(6, Routes.ADMIN_EVALUATIONS),
              child: const Text('Lihat semua evaluasi'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (data.recentEvaluations.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Belum ada lembar evaluasi yang dikirim mahasiswa.',
                style: TextStyle(fontSize: 13.5, color: secondaryColor),
              ),
            ),
          )
        else
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < data.recentEvaluations.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: border),
                  _buildRecentEvaluationRow(
                    context,
                    data.recentEvaluations[i],
                    headingColor,
                    secondaryColor,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildRecentEvaluationRow(
    BuildContext context,
    AdminRecentEvaluation item,
    Color headingColor,
    Color secondaryColor,
  ) {
    final nGain = item.effectiveNGain;
    return InkWell(
      onTap: () => Get.toNamed(
        Routes.ADMIN_EVALUATION_DETAIL,
        arguments: {'evaluationId': item.id},
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.userName,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (item.userNim != null && item.userNim!.isNotEmpty)
                        item.userNim!,
                      item.moduleNumber == null
                          ? 'Evaluasi Umum'
                          : 'Modul ${item.moduleNumber}',
                      if (item.submittedAtLabel != null &&
                          item.submittedAtLabel!.isNotEmpty)
                        item.submittedAtLabel!,
                    ].join(' · '),
                    style: TextStyle(fontSize: 12.5, color: secondaryColor),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AdminStatusTag(
                  label: item.typeLabel,
                  tone: item.isPostTest ? AdminTone.success : AdminTone.info,
                ),
                Text(
                  'Skor ${item.totalScore.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: headingColor,
                    fontFeatures: AdminColors.tabularFigures,
                  ),
                ),
                if (nGain != null)
                  AdminStatusTag(
                    label: 'N-Gain ${nGain.toStringAsFixed(2)}',
                    tone: AdminTone.neutral,
                  ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: secondaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkspaceShortcuts(
    BuildContext context,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final shortcuts = [
      (
        title: 'Modul & Subbab PDF',
        subtitle: 'Unggah PDF, banner SVG, video YouTube, dan kuis materi',
        icon: Icons.library_books_outlined,
        onTap: () => _openAdminDestination(4, Routes.ADMIN_MODULES),
      ),
      (
        title: 'Manajemen Pengguna',
        subtitle: 'Kelola akun mahasiswa dan admin aktif beserta nilai evaluasi',
        icon: Icons.people_outline_rounded,
        onTap: () => _openAdminDestination(5, Routes.ADMIN_USERS),
      ),
      (
        title: 'Rating Aplikasi',
        subtitle: 'Tinjau sebaran skor bintang yang tampil di landing page',
        icon: Icons.star_outline_rounded,
        onTap: () => _openAdminDestination(7, Routes.ADMIN_RATINGS),
      ),
      (
        title: 'Direktori Layanan',
        subtitle: 'Kelola rujukan PPKS, konseling, dan faskes terverifikasi',
        icon: Icons.local_hospital_outlined,
        onTap: () => _openAdminDestination(8, Routes.ADMIN_HOTLINES),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ruang Kerja Admin',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: headingColor,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(14);
            final columns = constraints.maxWidth >= 880 && scaled <= 18
                ? 3
                : constraints.maxWidth >= 520 && scaled <= 20
                ? 2
                : 1;
            const gap = 12.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final item in shortcuts)
                  SizedBox(
                    width: width,
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: item.onTap,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.softAccentSurfaceDark
                                      : AppTheme.primary50,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusMd,
                                  ),
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 21,
                                  color: isDark
                                      ? AppTheme.primary200
                                      : AppTheme.primary700,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: headingColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.subtitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.4,
                                        color: secondaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
