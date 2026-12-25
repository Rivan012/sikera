import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_sheets_model.dart';
import 'controllers/admin_sheets_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminSheetsPage extends StatefulWidget {
  const AdminSheetsPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminSheetsPage> createState() => _AdminSheetsPageState();
}

class _AdminSheetsPageState extends State<AdminSheetsPage> {
  late final AdminSheetsController controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminSheetsController>()
        ? Get.find<AdminSheetsController>()
        : Get.put(AdminSheetsController());
    _searchController.text = controller.searchQuery.value;
    if (controller.sheetsData.value == null &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchSheets();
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
        title: const Text('Google Sheets & Sinkronisasi'),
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
            tooltip: 'Muat ulang log sinkronisasi',
            onPressed: () => controller.fetchSheets(forceRefresh: true),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Obx(() {
        final data = controller.sheetsData.value;
        final activeTab = controller.activeViewIndex.value;

        return StateView(
          isLoading: controller.isLoading.value && data == null,
          loadingMessage: 'Memuat data sinkronisasi Google Sheets...',
          errorMessage: data == null && controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: data == null && !controller.isLoading.value,
          emptyIcon: Icons.table_chart_outlined,
          emptyMessage: 'Data sinkronisasi Google Sheets belum tersedia.',
          onRetry: () => controller.fetchSheets(forceRefresh: true),
          child: data == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  color: AppTheme.primary700,
                  onRefresh: () => controller.fetchSheets(forceRefresh: true),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.softAccentSurfaceDark
                                  : AppTheme.primary50,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusLg,
                              ),
                              border: Border.all(
                                color: isDark
                                    ? AppTheme.borderDark
                                    : AppTheme.strongBorderLight,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ringkasan Sinkronisasi Spreadsheet',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: headingColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    AdminStatusTag(
                                      label:
                                          'Total Sinkronisasi: ${data.summary.totalSyncCount}',
                                      tone: AdminTone.info,
                                      icon: Icons.sync_rounded,
                                    ),
                                    AdminStatusTag(
                                      label:
                                          'Berhasil: ${data.summary.successSyncCount}',
                                      tone: AdminTone.success,
                                      icon: Icons.check_circle_outline_rounded,
                                    ),
                                    if (data.summary.failedSyncCount > 0)
                                      AdminStatusTag(
                                        label:
                                            'Perlu Cek: ${data.summary.failedSyncCount}',
                                        tone: AdminTone.warning,
                                        icon: Icons.warning_amber_rounded,
                                      ),
                                    AdminStatusTag(
                                      label:
                                          'Responden: ${data.respondenData.length}',
                                      tone: AdminTone.neutral,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                key: const ValueKey('sheets-tab-responden'),
                                label: Text(
                                  'Tabulasi Responden (${data.respondenData.length})',
                                ),
                                selected: activeTab == 0,
                                onSelected: (_) =>
                                    controller.activeViewIndex.value = 0,
                              ),
                              ChoiceChip(
                                key: const ValueKey('sheets-tab-logs'),
                                label: Text(
                                  'Log Sinkronisasi (${data.syncLogs.length})',
                                ),
                                selected: activeTab == 1,
                                onSelected: (_) =>
                                    controller.activeViewIndex.value = 1,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (activeTab == 0)
                            _buildRespondenSection(
                              context,
                              headingColor,
                              secondaryColor,
                            )
                          else
                            _buildLogsSection(
                              context,
                              data.syncLogs,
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

  Widget _buildRespondenSection(
    BuildContext context,
    Color headingColor,
    Color secondaryColor,
  ) {
    final filtered = controller.filteredResponden;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (v) => controller.searchQuery.value = v,
          decoration: InputDecoration(
            labelText: 'Filter responden',
            hintText: 'Cari NIM, inisial, prodi, atau fakultas',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: controller.searchQuery.value.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus filter',
                    onPressed: () {
                      _searchController.clear();
                      controller.searchQuery.value = '';
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in const [
              ('all', 'Semua Status'),
              ('Lengkap', 'Lengkap'),
              ('Pre-Test Selesai', 'Pre-Test Selesai'),
              ('Belum Mulai', 'Belum Mulai'),
            ])
              ChoiceChip(
                label: Text(status.$2),
                selected: controller.statusFilter.value == status.$1,
                onSelected: (_) => controller.statusFilter.value = status.$1,
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Tidak ada responden yang cocok dengan filter ini.',
                style: TextStyle(color: secondaryColor),
              ),
            ),
          )
        else
          for (var i = 0; i < filtered.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildRespondenCard(filtered[i], headingColor, secondaryColor),
          ],
      ],
    );
  }

  Widget _buildRespondenCard(
    AdminRespondenItem item,
    Color headingColor,
    Color secondaryColor,
  ) {
    final statusTone = switch (item.status) {
      'Lengkap' => AdminTone.success,
      'Pre-Test Selesai' => AdminTone.info,
      _ => AdminTone.neutral,
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  '${item.namaInisial}${item.nim != null ? ' · ${item.nim}' : ''}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                AdminStatusTag(label: item.status, tone: statusTone),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (item.prodi != null) item.prodi!,
                if (item.fakultas != null) item.fakultas!,
                if (item.gender != null) item.gender!,
                if (item.usia != null) '${item.usia} th',
                if (item.agama != null) item.agama!,
              ].join(' · '),
              style: TextStyle(fontSize: 13, color: secondaryColor),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AdminStatusTag(
                  label:
                      'Pre-Test: ${item.skorPretest?.toStringAsFixed(1) ?? '-'}',
                  tone: AdminTone.neutral,
                ),
                AdminStatusTag(
                  label:
                      'Post-Test: ${item.skorPosttest?.toStringAsFixed(0) ?? '-'}',
                  tone: AdminTone.neutral,
                ),
                AdminStatusTag(
                  label: 'N-Gain: ${item.nGain?.toStringAsFixed(2) ?? '-'}',
                  tone: item.nGain != null ? AdminTone.info : AdminTone.neutral,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsSection(
    BuildContext context,
    List<AdminSyncLog> logs,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    if (logs.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Belum ada log sinkronisasi Google Sheets yang tercatat.',
            style: TextStyle(color: secondaryColor),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < logs.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        logs[i].user?.name ??
                            logs[i].studentIdentifier ??
                            'Log #${logs[i].id}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: headingColor,
                        ),
                      ),
                      AdminStatusTag(
                        label: logs[i].isSuccess ? 'Berhasil' : logs[i].syncStatus,
                        tone: logs[i].isSuccess
                            ? AdminTone.success
                            : AdminTone.error,
                        icon: logs[i].isSuccess
                            ? Icons.check_circle_outline_rounded
                            : Icons.error_outline_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      'Event: ${logs[i].eventType}',
                      if (logs[i].sheetRange != null) logs[i].sheetRange!,
                      if (logs[i].fakultasProdi != null) logs[i].fakultasProdi!,
                    ].join(' · '),
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  ),
                  if (logs[i].syncedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Waktu sinkronisasi: ${logs[i].syncedAt}',
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                  ],
                  if (logs[i].payloadData.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.elevatedSurfaceDark
                            : AppTheme.pocketSurfaceLight,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        jsonEncode(logs[i].payloadData),
                        style: TextStyle(fontSize: 12.5, color: secondaryColor),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
