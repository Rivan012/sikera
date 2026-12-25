import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_module_model.dart';
import '../../routes/app_pages.dart';
import '../education/widgets/module_banner.dart';
import 'controllers/admin_modules_controller.dart';
import 'services/admin_file_helper.dart';
import 'widgets/admin_ui_components.dart';

class AdminModulesPage extends StatefulWidget {
  const AdminModulesPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminModulesPage> createState() => _AdminModulesPageState();
}

class _AdminModulesPageState extends State<AdminModulesPage> {
  late final AdminModulesController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminModulesController>()
        ? Get.find<AdminModulesController>()
        : Get.put(AdminModulesController());
    if (controller.modules.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchModules();
    }
  }

  Future<void> _openCreateModuleDialog() async {
    controller.formError.value = '';
    controller.previewBannerSvg.value = '';
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminCreateModuleDialog(controller: controller),
    );
    if (created == true && mounted) {
      Get.snackbar(
        'Modul Dibuat',
        'Modul baru beserta subbab PDF pertama berhasil ditambahkan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _openImportDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => AdminExcelImportDialog(
        title: 'Impor Modul via Excel',
        subtitle:
            'Unggah berkas .xlsx atau .xls sesuai template SIKERA (maks. 15 MB) untuk impor massal modul, subbab, dan soal.',
        maxMb: 15,
        allowLegacyXls: true,
        onImport: (file, overwrite) => controller.importModulesExcel(
          file: file,
          overwrite: overwrite,
        ),
      ),
    );
  }

  void _confirmDelete(AdminModuleModel module) {
    Get.dialog(
      AlertDialog(
        title: Text('Hapus Modul ${module.moduleNumber}?'),
        content: Text(
          'Modul "${module.title}" beserta seluruh subbab dan berkas PDF terkait akan dihapus permanen. Bank soal Pre-Test dan Post-Test umum tetap dipertahankan.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () {
              Get.back();
              controller.deleteModule(module);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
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
        title: const Text('Modul & Materi PDF'),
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
            tooltip: 'Kelola Kuis Materi',
            onPressed: () => Get.toNamed(Routes.ADMIN_TOPIC_QUIZ),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.quiz_outlined),
          ),
        ],
      ),
      body: Obx(() {
        final modules = controller.modules;
        final downloading = controller.isDownloadingTemplate.value;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchModules(forceRefresh: true),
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
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(
                        color: isDark
                            ? AppTheme.borderDark
                            : AppTheme.strongBorderLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Kurikulum Edukasi (${modules.length} Modul)',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total ${controller.totalTopics.value} subbab · ${controller.pdfTopicsCount.value} subbab PDF · Nomor modul berikutnya: ${controller.nextModuleNumber.value}',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: secondaryColor,
                            fontFeatures: AdminColors.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ElevatedButton.icon(
                              key: const ValueKey('admin-modules-add-btn'),
                              onPressed: _openCreateModuleDialog,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(164, 46),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 20),
                              label: const Text('Buat Modul Baru'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('admin-modules-template-btn'),
                              onPressed: downloading
                                  ? null
                                  : controller.downloadModuleTemplate,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(168, 46),
                              ),
                              icon: downloading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.download_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                downloading
                                    ? 'Mengunduh...'
                                    : 'Template Excel',
                              ),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('admin-modules-import-btn'),
                              onPressed: _openImportDialog,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(150, 46),
                              ),
                              icon: const Icon(
                                Icons.upload_file_outlined,
                                size: 18,
                              ),
                              label: const Text('Impor Excel'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && modules.isEmpty,
                    loadingMessage: 'Memuat daftar modul admin...',
                    errorMessage:
                        modules.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: modules.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.library_books_outlined,
                    emptyMessage:
                        'Belum ada modul pembelajaran. Buat modul baru dengan subbab PDF pertama atau impor lewat berkas Excel.',
                    onRetry: () => controller.fetchModules(forceRefresh: true),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scaled = MediaQuery.textScalerOf(context).scale(14);
                        final columns = constraints.maxWidth >= 780 && scaled <= 18
                            ? 2
                            : 1;
                        const gap = 14.0;
                        final width =
                            (constraints.maxWidth - gap * (columns - 1)) /
                            columns;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final module in modules)
                              SizedBox(
                                width: width,
                                child: _buildModuleCard(
                                  context,
                                  module,
                                  isDark,
                                  headingColor,
                                  secondaryColor,
                                ),
                              ),
                          ],
                        );
                      },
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

  Widget _buildModuleCard(
    BuildContext context,
    AdminModuleModel module,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final isDeleting = controller.deletingModuleId.value == module.id;
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('admin-module-card-${module.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 7,
            child: ModuleBanner(
              moduleId: module.id,
              moduleNumber: module.moduleNumber,
              bannerImage: module.bannerImage,
              title: module.title,
              borderRadius: BorderRadius.zero,
              useModuleFallback: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdminStatusTag(
                      label: 'Modul ${module.moduleNumber}',
                      tone: AdminTone.info,
                    ),
                    if (module.estimatedTime != null)
                      AdminStatusTag(
                        label: module.estimatedTime!,
                        tone: AdminTone.neutral,
                        icon: Icons.schedule_rounded,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  module.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: headingColor,
                  ),
                ),
                if (module.subtitle != null && module.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    module.subtitle!,
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    AdminStatusTag(
                      label: '${module.topics.length} subbab',
                      tone: AdminTone.neutral,
                    ),
                    AdminStatusTag(
                      label: '${module.pdfTopicsCount} PDF',
                      tone: AdminTone.success,
                      icon: Icons.picture_as_pdf_outlined,
                    ),
                    AdminStatusTag(
                      label: '${module.videoCount} video',
                      tone: AdminTone.info,
                      icon: Icons.play_circle_outline_rounded,
                    ),
                    AdminStatusTag(
                      label: '${module.quizCount} kuis',
                      tone: AdminTone.warning,
                      icon: Icons.quiz_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      key: ValueKey('manage-module-${module.id}'),
                      onPressed: isDeleting
                          ? null
                          : () {
                              controller.selectedModule.value = module;
                              Get.toNamed(
                                Routes.ADMIN_MODULE_DETAIL,
                                arguments: {'moduleId': module.id},
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(156, 44),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Kelola Subbab'),
                    ),
                    OutlinedButton.icon(
                      key: ValueKey('delete-module-${module.id}'),
                      onPressed: isDeleting
                          ? null
                          : () => _confirmDelete(module),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(100, 44),
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(
                          color: theme.colorScheme.error.withValues(alpha: 0.7),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(isDeleting ? 'Menghapus...' : 'Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminCreateModuleDialog extends StatefulWidget {
  const _AdminCreateModuleDialog({required this.controller});

  final AdminModulesController controller;

  @override
  State<_AdminCreateModuleDialog> createState() =>
      _AdminCreateModuleDialogState();
}

class _AdminCreateModuleDialogState extends State<_AdminCreateModuleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _moduleNumber;
  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _description = TextEditingController();
  final _estimatedTime = TextEditingController(text: '15 Menit');
  final _bannerUrl = TextEditingController();
  late final TextEditingController _topicCode;
  final _topicTitle = TextEditingController();

  String _bannerMode = 'auto';
  String _bannerTheme = 'teal';
  PickedAdminFile? _bannerFile;
  PickedAdminFile? _pdfFile;
  String _localError = '';

  @override
  void initState() {
    super.initState();
    final nextNum = widget.controller.nextModuleNumber.value;
    _moduleNumber = TextEditingController(text: nextNum.toString());
    _topicCode = TextEditingController(text: '$nextNum.1');
  }

  @override
  void dispose() {
    _moduleNumber.dispose();
    _title.dispose();
    _subtitle.dispose();
    _description.dispose();
    _estimatedTime.dispose();
    _bannerUrl.dispose();
    _topicCode.dispose();
    _topicTitle.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    setState(() => _localError = '');
    final res = await AdminFileHelper.pickPdf();
    if (res.canceled) return;
    if (res.error != null) {
      setState(() => _localError = res.error!);
      return;
    }
    setState(() => _pdfFile = res.file);
  }

  Future<void> _pickBanner() async {
    setState(() => _localError = '');
    final res = await AdminFileHelper.pickBannerImage();
    if (res.canceled) return;
    if (res.error != null) {
      setState(() => _localError = res.error!);
      return;
    }
    setState(() => _bannerFile = res.file);
  }

  Future<void> _previewAutoBanner() async {
    final numVal = int.tryParse(_moduleNumber.text.trim()) ?? 1;
    await widget.controller.loadPreviewBanner(
      number: numVal,
      title: _title.text,
      subtitle: _subtitle.text,
      theme: _bannerTheme,
    );
  }

  Future<void> _submit() async {
    setState(() => _localError = '');
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_pdfFile == null) {
      setState(() => _localError = 'Berkas PDF subbab pertama wajib dipilih.');
      return;
    }
    if (_bannerMode == 'upload' && _bannerFile == null) {
      setState(() => _localError = 'Pilih berkas gambar banner terlebih dahulu.');
      return;
    }
    final ok = await widget.controller.createModule(
      moduleNumber: int.parse(_moduleNumber.text.trim()),
      title: _title.text,
      subtitle: _subtitle.text,
      description: _description.text,
      estimatedTime: _estimatedTime.text,
      bannerMode: _bannerMode,
      bannerTheme: _bannerTheme,
      bannerImageUrl: _bannerUrl.text,
      bannerFile: _bannerFile,
      topicCode: _topicCode.text,
      topicTitle: _topicTitle.text,
      pdfFile: _pdfFile!,
    );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = widget.controller.isSaving.value;
      final apiError = widget.controller.formError.value;
      final svgPreview = widget.controller.previewBannerSvg.value;
      final loadingPreview = widget.controller.isLoadingPreview.value;

      return AlertDialog(
        title: const Text('Buat Modul Baru + Subbab PDF'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: apiError),
                if (_localError.isNotEmpty)
                  AdminErrorBanner(message: _localError),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        key: const ValueKey('module-form-number'),
                        controller: _moduleNumber,
                        enabled: !saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'No. Modul *',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 1) return 'Minimal 1.';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('module-form-time'),
                        controller: _estimatedTime,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Estimasi Waktu *',
                          hintText: '15 Menit',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Wajib diisi.'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('module-form-title'),
                  controller: _title,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Judul Modul *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Judul modul wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subtitle,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Subjudul (Opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('module-form-desc'),
                  controller: _description,
                  enabled: !saving,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Modul *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Deskripsi wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Banner Modul',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mode in const [
                      ('auto', 'Otomatis (SVG)'),
                      ('upload', 'Unggah Gambar'),
                      ('url', 'URL Gambar'),
                    ])
                      ChoiceChip(
                        label: Text(mode.$2),
                        selected: _bannerMode == mode.$1,
                        onSelected: saving
                            ? null
                            : (_) => setState(() => _bannerMode = mode.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_bannerMode == 'auto') ...[
                  DropdownButtonFormField<String>(
                    initialValue: _bannerTheme,
                    decoration: const InputDecoration(
                      labelText: 'Tema Banner SVG',
                    ),
                    items: AdminModulesController.bannerThemes
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t[0].toUpperCase() + t.substring(1)),
                          ),
                        )
                        .toList(),
                    onChanged: saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _bannerTheme = v);
                          },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: loadingPreview ? null : _previewAutoBanner,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    icon: loadingPreview
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.preview_outlined, size: 18),
                    label: const Text('Muat Preview Banner SVG'),
                  ),
                  if (svgPreview.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      child: AspectRatio(
                        aspectRatio: 16 / 7,
                        child: SvgPicture.string(svgPreview, fit: BoxFit.cover),
                      ),
                    ),
                  ],
                ] else if (_bannerMode == 'upload') ...[
                  OutlinedButton.icon(
                    onPressed: saving ? null : _pickBanner,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(
                      _bannerFile == null
                          ? 'Pilih Gambar Banner (maks. 5 MB)'
                          : '${_bannerFile!.name} (${_bannerFile!.readableSize})',
                    ),
                  ),
                ] else ...[
                  TextFormField(
                    controller: _bannerUrl,
                    enabled: !saving,
                    decoration: const InputDecoration(
                      labelText: 'URL / Path Banner *',
                      hintText: 'https://...',
                    ),
                    validator: (v) => _bannerMode == 'url' &&
                            (v == null || v.trim().isEmpty)
                        ? 'URL banner wajib diisi.'
                        : null,
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Subbab PDF Pertama (Wajib)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        key: const ValueKey('module-form-topic-code'),
                        controller: _topicCode,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Kode *',
                          hintText: '5.1',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Wajib diisi.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('module-form-topic-title'),
                        controller: _topicTitle,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Judul Subbab *',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Judul subbab wajib diisi.'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('module-form-pick-pdf-btn'),
                  onPressed: saving ? null : _pickPdf,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(
                    _pdfFile == null
                        ? 'Pilih Berkas PDF Materi (maks. 20 MB) *'
                        : '${_pdfFile!.name} (${_pdfFile!.readableSize})',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('module-form-submit-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(124, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Buat Modul'),
          ),
        ],
      );
    });
  }
}
