import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_evaluation_model.dart';
import '../../routes/app_pages.dart';
import 'controllers/admin_evaluations_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminEvaluationsPage extends StatefulWidget {
  const AdminEvaluationsPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminEvaluationsPage> createState() => _AdminEvaluationsPageState();
}

class _AdminEvaluationsPageState extends State<AdminEvaluationsPage> {
  late final AdminEvaluationsController controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminEvaluationsController>()
        ? Get.find<AdminEvaluationsController>()
        : Get.put(AdminEvaluationsController());
    _searchController.text = controller.searchQuery.value;
    if (controller.evaluations.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchEvaluations();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        title: const Text('Analisis Evaluasi & N-Gain'),
        automaticallyImplyLeading: widget.standalone,
        leading: widget.standalone
            ? null
            : (widget.onOpenDrawer != null
                  ? AdminShellMenuButton(onPressed: widget.onOpenDrawer)
                  : null),
        leadingWidth: widget.standalone || widget.onOpenDrawer == null
            ? null
            : 100,
      ),
      body: Obx(() {
        final items = controller.evaluations;
        final summary = controller.summary.value;
        final pageInfo = controller.pagination.value;
        final exporting = controller.isExporting.value;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchEvaluations(forceRefresh: true),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _buildSummaryHeader(
                    context,
                    summary,
                    exporting,
                    isDark,
                    headingColor,
                    secondaryColor,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('admin-eval-search-input'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: controller.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: 'Cari mahasiswa',
                      hintText: 'Nama, NIM, inisial, atau prodi',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (controller.searchQuery.value.isNotEmpty)
                            IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _searchController.clear();
                                controller.setSearchQuery('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                          IconButton(
                            tooltip: 'Cari evaluasi',
                            onPressed: () =>
                                controller.setSearchQuery(_searchController.text),
                            icon: const Icon(Icons.arrow_forward_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final opt in const [
                        ('all', 'Semua Jenis'),
                        ('pre_test', 'Pre-Test'),
                        ('post_test', 'Post-Test'),
                      ])
                        ChoiceChip(
                          key: ValueKey('admin-eval-type-${opt.$1}'),
                          label: Text(opt.$2),
                          selected: controller.typeFilter.value == opt.$1,
                          onSelected: (_) => controller.setTypeFilter(opt.$1),
                        ),
                      SizedBox(
                        width: 176,
                        child: DropdownButtonFormField<String>(
                          key: const ValueKey('admin-eval-module-filter'),
                          initialValue: controller.moduleFilter.value,
                          decoration: const InputDecoration(
                            labelText: 'Lingkup Modul',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'all',
                              child: Text('Semua Modul'),
                            ),
                            DropdownMenuItem(
                              value: 'general',
                              child: Text('Evaluasi Umum'),
                            ),
                            DropdownMenuItem(value: '1', child: Text('Modul 1')),
                            DropdownMenuItem(value: '2', child: Text('Modul 2')),
                            DropdownMenuItem(value: '3', child: Text('Modul 3')),
                            DropdownMenuItem(value: '4', child: Text('Modul 4')),
                            DropdownMenuItem(value: '5', child: Text('Modul 5')),
                          ],
                          onChanged: (v) {
                            if (v != null) controller.setModuleFilter(v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && items.isEmpty,
                    loadingMessage: 'Memuat daftar hasil evaluasi...',
                    errorMessage:
                        items.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: items.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.fact_check_outlined,
                    emptyMessage:
                        'Belum ada hasil evaluasi yang cocok dengan filter saat ini.',
                    onRetry: () =>
                        controller.fetchEvaluations(forceRefresh: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildEvaluationCard(
                            context,
                            items[i],
                            headingColor,
                            secondaryColor,
                          ),
                        ],
                        if (pageInfo.total > 0) ...[
                          const SizedBox(height: 16),
                          AdminPaginationBar(
                            currentPage: pageInfo.currentPage,
                            lastPage: pageInfo.lastPage,
                            totalItems: pageInfo.total,
                            onPageSelected: (p) =>
                                controller.fetchEvaluations(page: p),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSummaryHeader(
    BuildContext context,
    AdminEvaluationSummary summary,
    bool exporting,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.softAccentSurfaceDark : AppTheme.primary50,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: isDark ? AppTheme.borderDark : AppTheme.strongBorderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rata-rata N-Gain: ${summary.avgNGain.toStringAsFixed(3)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: headingColor,
                      fontFeatures: AdminColors.tabularFigures,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total ${summary.totalEvaluations} evaluasi · Pre-Test ${summary.totalPretests} (rata-rata ${summary.avgPreScore.toStringAsFixed(1)}) · Post-Test ${summary.totalPosttests} (rata-rata ${summary.avgPostScore.toStringAsFixed(1)})',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: secondaryColor,
                      fontFeatures: AdminColors.tabularFigures,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                key: const ValueKey('admin-eval-export-btn'),
                onPressed: exporting ? null : controller.exportPostTestExcel,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(192, 46),
                ),
                icon: exporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_outlined, size: 19),
                label: Text(
                  exporting ? 'Mengekspor...' : 'Ekspor Excel Post-Test',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AdminStatusTag(
                label: 'Gain Tinggi: ${summary.highGainCount}',
                tone: AdminTone.success,
                icon: Icons.arrow_upward_rounded,
              ),
              AdminStatusTag(
                label: 'Gain Sedang: ${summary.mediumGainCount}',
                tone: AdminTone.info,
                icon: Icons.remove_rounded,
              ),
              AdminStatusTag(
                label: 'Gain Rendah: ${summary.lowGainCount}',
                tone: AdminTone.warning,
                icon: Icons.arrow_downward_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEvaluationCard(
    BuildContext context,
    AdminEvaluationItem item,
    Color headingColor,
    Color secondaryColor,
  ) {
    final nGain = item.effectiveNGain;
    return Card(
      key: ValueKey('admin-eval-card-${item.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(
          Routes.ADMIN_EVALUATION_DETAIL,
          arguments: {'evaluationId': item.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    item.userName,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: headingColor,
                    ),
                  ),
                  AdminStatusTag(
                    label: '${item.typeLabel} · ${item.moduleLabel}',
                    tone: item.isPostTest ? AdminTone.success : AdminTone.info,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (item.userNim != null) 'NIM ${item.userNim}',
                  if (item.userProdi != null) item.userProdi!,
                  if (item.submittedAtLabel != null) item.submittedAtLabel!,
                ].join(' · '),
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminStatusTag(
                    label: 'Skor ${item.totalScore.toStringAsFixed(0)}',
                    tone: AdminTone.neutral,
                  ),
                  if (item.preScore != null)
                    AdminStatusTag(
                      label: 'Pre ${item.preScore!.toStringAsFixed(1)}',
                      tone: AdminTone.neutral,
                    ),
                  if (item.postScore != null)
                    AdminStatusTag(
                      label: 'Post ${item.postScore!.toStringAsFixed(1)}',
                      tone: AdminTone.neutral,
                    ),
                  if (nGain != null)
                    AdminStatusTag(
                      label:
                          'N-Gain ${nGain.toStringAsFixed(2)} (${item.resolvedNGainCategory})',
                      tone: AdminColors.nGainTone(item.resolvedNGainCategory),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Get.toNamed(
                    Routes.ADMIN_EVALUATION_DETAIL,
                    arguments: {'evaluationId': item.id},
                  ),
                  style: TextButton.styleFrom(minimumSize: const Size(140, 44)),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text('Lihat Lembar Jawaban'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
