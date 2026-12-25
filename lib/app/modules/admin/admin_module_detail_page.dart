import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_module_model.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import '../education/widgets/module_banner.dart';
import 'admin_assessment_controller.dart';
import 'controllers/admin_modules_controller.dart';
import 'services/admin_file_helper.dart';
import 'widgets/admin_ui_components.dart';

class AdminModuleDetailPage extends StatefulWidget {
  const AdminModuleDetailPage({super.key});

  @override
  State<AdminModuleDetailPage> createState() => _AdminModuleDetailPageState();
}

class _AdminModuleDetailPageState extends State<AdminModuleDetailPage> {
  late final AdminModulesController controller;
  late final int _moduleId;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminModulesController>()
        ? Get.find<AdminModulesController>()
        : Get.put(AdminModulesController());
    final args = Get.arguments is Map ? Get.arguments as Map : const {};
    _moduleId =
        args['moduleId'] as int? ?? controller.selectedModule.value?.id ?? 0;
    if (_moduleId > 0) {
      controller.fetchModuleDetail(_moduleId);
    }
  }

  Future<void> _openBannerDialog(AdminModuleModel module) async {
    controller.formError.value = '';
    controller.previewBannerSvg.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _BannerEditorDialog(
        controller: controller,
        module: module,
      ),
    );
    if (ok == true && mounted) {
      ModuleBanner.clearCache();
      Get.snackbar(
        'Banner Diperbarui',
        'Banner Modul ${module.moduleNumber} berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _openTopicForm(
    AdminModuleModel module, {
    AdminTopicModel? editing,
  }) async {
    controller.formError.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _TopicFormDialog(
        controller: controller,
        module: module,
        editing: editing,
      ),
    );
    if (ok == true && mounted) {
      Get.snackbar(
        editing == null ? 'Subbab Ditambahkan' : 'Subbab Diperbarui',
        editing == null
            ? 'Subbab PDF baru berhasil ditambahkan ke modul.'
            : 'Perubahan subbab berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _openVideoDialog(
    AdminModuleModel module,
    AdminTopicModel topic,
  ) async {
    controller.videoError.value = '';
    controller.topicVideo.value = topic.video;
    controller.fetchTopicVideo(module.id, topic.id);
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _TopicVideoDialog(
        controller: controller,
        moduleId: module.id,
        topic: topic,
      ),
    );
    if (changed == true && mounted) {
      Get.snackbar(
        'Video Disimpan',
        'Video YouTube pendamping untuk subbab ${topic.topicCode} berhasil diperbarui.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _openQuizForm(
    AdminModuleModel module,
    AdminTopicModel topic,
  ) async {
    final assessment = Get.isRegistered<AdminAssessmentController>()
        ? Get.find<AdminAssessmentController>()
        : Get.put(AdminAssessmentController());
    assessment.topicQuizFormError.value = '';
    assessment.adminTopicQuiz.value = topic.quiz;
    final saved = await Get.toNamed(
      Routes.ADMIN_TOPIC_QUIZ_FORM,
      arguments: {
        'moduleId': module.id,
        'moduleTitle': module.title,
        'topicId': topic.id,
        'topicLabel': '${topic.topicCode} · ${topic.title}',
        'quiz': topic.quiz,
      },
    );
    if (saved == true) {
      await controller.fetchModuleDetail(module.id);
    }
  }

  Future<void> _moveTopic(
    AdminModuleModel module,
    int index,
    int delta,
  ) async {
    final topics = List<AdminTopicModel>.from(module.topics);
    final target = index + delta;
    if (target < 0 || target >= topics.length) return;
    final moved = topics.removeAt(index);
    topics.insert(target, moved);
    await controller.reorderTopics(
      moduleId: module.id,
      orderedTopicIds: topics.map((t) => t.id).toList(),
    );
  }

  void _confirmDeleteTopic(AdminModuleModel module, AdminTopicModel topic) {
    Get.dialog(
      AlertDialog(
        title: Text('Hapus subbab ${topic.topicCode}?'),
        content: Text(
          'Subbab "${topic.title}" beserta berkas PDF terkait akan dihapus permanen.',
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
              controller.deleteTopic(moduleId: module.id, topic: topic);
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
      appBar: AppBar(title: const Text('Detail & Subbab Modul')),
      body: Obx(() {
        final module = controller.selectedModule.value;

        return StateView(
          isLoading: controller.isLoadingDetail.value && module == null,
          loadingMessage: 'Memuat detail modul...',
          errorMessage:
              module == null && controller.detailError.value.isNotEmpty
              ? controller.detailError.value
              : null,
          isEmpty: module == null && !controller.isLoadingDetail.value,
          emptyIcon: Icons.library_books_outlined,
          emptyMessage: 'Detail modul tidak ditemukan.',
          onRetry: _moduleId > 0
              ? () => controller.fetchModuleDetail(_moduleId)
              : null,
          child: module == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  color: AppTheme.primary700,
                  onRefresh: () => controller.fetchModuleDetail(module.id),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AspectRatio(
                                  aspectRatio: 16 / 6,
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
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          AdminStatusTag(
                                            label: 'Modul ${module.moduleNumber}',
                                            tone: AdminTone.info,
                                          ),
                                          if (module.estimatedTime != null)
                                            AdminStatusTag(
                                              label: module.estimatedTime!,
                                              tone: AdminTone.neutral,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        module.title,
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: headingColor,
                                        ),
                                      ),
                                      if (module.subtitle != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          module.subtitle!,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: secondaryColor,
                                          ),
                                        ),
                                      ],
                                      if (module.description != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          module.description!,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            height: 1.45,
                                            color: secondaryColor,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 14),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: [
                                          ElevatedButton.icon(
                                            key: const ValueKey(
                                              'admin-module-add-topic-btn',
                                            ),
                                            onPressed: () =>
                                                _openTopicForm(module),
                                            style: ElevatedButton.styleFrom(
                                              minimumSize: const Size(176, 44),
                                            ),
                                            icon: const Icon(
                                              Icons.add_rounded,
                                              size: 19,
                                            ),
                                            label: const Text(
                                              'Tambah Subbab PDF',
                                            ),
                                          ),
                                          OutlinedButton.icon(
                                            key: const ValueKey(
                                              'admin-module-edit-banner-btn',
                                            ),
                                            onPressed: () =>
                                                _openBannerDialog(module),
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(156, 44),
                                            ),
                                            icon: const Icon(
                                              Icons.wallpaper_outlined,
                                              size: 18,
                                            ),
                                            label: const Text('Ubah Banner'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Text(
                                'Daftar Subbab (${module.topics.length})',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: headingColor,
                                ),
                              ),
                              if (controller.isReordering.value)
                                const Text(
                                  'Menyimpan urutan...',
                                  style: TextStyle(fontSize: 13),
                                )
                              else
                                Text(
                                  'Gunakan tombol naik/turun untuk mengatur urutan',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: secondaryColor,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (module.topics.isEmpty)
                            Card(
                              margin: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Text(
                                      'Modul ini belum memiliki subbab PDF.',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: headingColor,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () => _openTopicForm(module),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(180, 44),
                                      ),
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Tambah Subbab PDF'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            for (var i = 0; i < module.topics.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              _buildTopicCard(
                                context,
                                module: module,
                                topic: module.topics[i],
                                index: i,
                                total: module.topics.length,
                                isDark: isDark,
                                headingColor: headingColor,
                                secondaryColor: secondaryColor,
                              ),
                            ],
                        ],
                      ),
                    ),
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildTopicCard(
    BuildContext context, {
    required AdminModuleModel module,
    required AdminTopicModel topic,
    required int index,
    required int total,
    required bool isDark,
    required Color headingColor,
    required Color secondaryColor,
  }) {
    final isDeleting = controller.deletingTopicId.value == topic.id;
    final reordering = controller.isReordering.value;
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('admin-topic-card-${topic.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AdminStatusTag(
                            label: topic.topicCode,
                            tone: AdminTone.info,
                          ),
                          if (topic.hasPdf)
                            AdminStatusTag(
                              label: topic.readablePdfSize != null
                                  ? 'PDF · ${topic.readablePdfSize}'
                                  : 'PDF Tersedia',
                              tone: AdminTone.success,
                              icon: Icons.picture_as_pdf_outlined,
                            )
                          else
                            const AdminStatusTag(
                              label: 'Belum ada PDF',
                              tone: AdminTone.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        topic.title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: headingColor,
                        ),
                      ),
                      if (topic.pdfFilename != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          topic.pdfFilename!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      key: ValueKey('topic-move-up-${topic.id}'),
                      tooltip: 'Geser subbab ke atas',
                      onPressed: (index == 0 || reordering)
                          ? null
                          : () => _moveTopic(module, index, -1),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.keyboard_arrow_up_rounded),
                    ),
                    IconButton(
                      key: ValueKey('topic-move-down-${topic.id}'),
                      tooltip: 'Geser subbab ke bawah',
                      onPressed: (index == total - 1 || reordering)
                          ? null
                          : () => _moveTopic(module, index, 1),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AdminStatusTag(
                  label: topic.hasVideo
                      ? 'Video: ${topic.video!.position.label}'
                      : 'Video: Belum diatur',
                  tone: topic.hasVideo ? AdminTone.info : AdminTone.neutral,
                  icon: Icons.ondemand_video_outlined,
                ),
                AdminStatusTag(
                  label: topic.hasQuiz
                      ? 'Kuis: ${topic.quiz!.questions.length} soal (${topic.quiz!.position.label})'
                      : 'Kuis: Belum diatur',
                  tone: topic.hasQuiz ? AdminTone.success : AdminTone.neutral,
                  icon: Icons.quiz_outlined,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: ValueKey('edit-topic-${topic.id}'),
                  onPressed: isDeleting
                      ? null
                      : () => _openTopicForm(module, editing: topic),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(116, 44),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit / PDF'),
                ),
                OutlinedButton.icon(
                  key: ValueKey('topic-video-btn-${topic.id}'),
                  onPressed: isDeleting || !topic.hasPdf
                      ? null
                      : () => _openVideoDialog(module, topic),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(116, 44),
                  ),
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                  label: Text(topic.hasVideo ? 'Edit Video' : 'Atur Video'),
                ),
                OutlinedButton.icon(
                  key: ValueKey('topic-quiz-btn-${topic.id}'),
                  onPressed: isDeleting || !topic.hasPdf
                      ? null
                      : () => _openQuizForm(module, topic),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(112, 44),
                  ),
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: Text(topic.hasQuiz ? 'Edit Kuis' : 'Atur Kuis'),
                ),
                OutlinedButton.icon(
                  key: ValueKey('delete-topic-${topic.id}'),
                  onPressed: isDeleting
                      ? null
                      : () => _confirmDeleteTopic(module, topic),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 44),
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
    );
  }
}

class _BannerEditorDialog extends StatefulWidget {
  const _BannerEditorDialog({
    required this.controller,
    required this.module,
  });

  final AdminModulesController controller;
  final AdminModuleModel module;

  @override
  State<_BannerEditorDialog> createState() => _BannerEditorDialogState();
}

class _BannerEditorDialogState extends State<_BannerEditorDialog> {
  String _mode = 'auto';
  late String _theme;
  late final TextEditingController _urlController;
  PickedAdminFile? _file;
  String _localError = '';

  @override
  void initState() {
    super.initState();
    _theme = AdminModulesController.bannerThemes.contains(
      widget.module.bannerTheme,
    )
        ? widget.module.bannerTheme!
        : 'teal';
    _urlController = TextEditingController(
      text: widget.module.rawBannerImage ?? '',
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _localError = '');
    final res = await AdminFileHelper.pickBannerImage();
    if (res.canceled) return;
    if (res.error != null) {
      setState(() => _localError = res.error!);
      return;
    }
    setState(() => _file = res.file);
  }

  Future<void> _submit() async {
    setState(() => _localError = '');
    if (_mode == 'upload' && _file == null) {
      setState(() => _localError = 'Pilih berkas gambar banner terlebih dahulu.');
      return;
    }
    if (_mode == 'url' && _urlController.text.trim().isEmpty) {
      setState(() => _localError = 'Masukkan URL atau path banner.');
      return;
    }
    final ok = await widget.controller.updateModuleBanner(
      moduleId: widget.module.id,
      bannerMode: _mode,
      bannerTheme: _theme,
      bannerImageUrl: _urlController.text,
      bannerFile: _file,
    );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = widget.controller.isSaving.value;
      final loadingPreview = widget.controller.isLoadingPreview.value;
      final svgPreview = widget.controller.previewBannerSvg.value;

      return AlertDialog(
        title: Text('Ubah Banner Modul ${widget.module.moduleNumber}'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminErrorBanner(message: widget.controller.formError.value),
              if (_localError.isNotEmpty) AdminErrorBanner(message: _localError),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in const [
                    ('auto', 'Otomatis SVG'),
                    ('upload', 'Unggah Berkas'),
                    ('url', 'URL Gambar'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: _mode == item.$1,
                      onSelected: saving
                          ? null
                          : (_) => setState(() => _mode = item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_mode == 'auto') ...[
                DropdownButtonFormField<String>(
                  initialValue: _theme,
                  decoration: const InputDecoration(labelText: 'Tema Warna SVG'),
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
                          if (v != null) setState(() => _theme = v);
                        },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: loadingPreview
                      ? null
                      : () => widget.controller.loadPreviewBanner(
                          number: widget.module.moduleNumber,
                          title: widget.module.title,
                          subtitle: widget.module.subtitle,
                          theme: _theme,
                        ),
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
                  label: const Text('Lihat Preview SVG'),
                ),
                if (svgPreview.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: AspectRatio(
                      aspectRatio: 16 / 7,
                      child: SvgPicture.string(svgPreview, fit: BoxFit.cover),
                    ),
                  ),
                ],
              ] else if (_mode == 'upload') ...[
                OutlinedButton.icon(
                  onPressed: saving ? null : _pickImage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: Text(
                    _file == null
                        ? 'Pilih Gambar (JPG/PNG/GIF/SVG/WebP, maks 5 MB)'
                        : '${_file!.name} (${_file!.readableSize})',
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _urlController,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'URL / Path Banner',
                    hintText: 'https://...',
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(124, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan Banner'),
          ),
        ],
      );
    });
  }
}

class _TopicFormDialog extends StatefulWidget {
  const _TopicFormDialog({
    required this.controller,
    required this.module,
    this.editing,
  });

  final AdminModulesController controller;
  final AdminModuleModel module;
  final AdminTopicModel? editing;

  @override
  State<_TopicFormDialog> createState() => _TopicFormDialogState();
}

class _TopicFormDialogState extends State<_TopicFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _title;
  PickedAdminFile? _pdfFile;
  String _localError = '';

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(
      text: widget.editing?.topicCode ??
          '${widget.module.moduleNumber}.${widget.module.topics.length + 1}',
    );
    _title = TextEditingController(text: widget.editing?.title ?? '');
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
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

  Future<void> _submit() async {
    setState(() => _localError = '');
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_isEditing && _pdfFile == null) {
      setState(() => _localError = 'Berkas PDF materi wajib dipilih.');
      return;
    }
    final ok = _isEditing
        ? await widget.controller.updateTopic(
            moduleId: widget.module.id,
            topicId: widget.editing!.id,
            topicCode: _code.text,
            title: _title.text,
            replacementPdf: _pdfFile,
          )
        : await widget.controller.addTopic(
            moduleId: widget.module.id,
            topicCode: _code.text,
            title: _title.text,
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
      return AlertDialog(
        title: Text(_isEditing ? 'Edit Subbab Materi' : 'Tambah Subbab PDF'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: widget.controller.formError.value),
                if (_localError.isNotEmpty) AdminErrorBanner(message: _localError),
                TextFormField(
                  controller: _code,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Kode Subbab *',
                    hintText: 'Contoh: 1.2',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Kode subbab wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Judul Subbab *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Judul subbab wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: saving ? null : _pickPdf,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(
                    _pdfFile != null
                        ? '${_pdfFile!.name} (${_pdfFile!.readableSize})'
                        : (_isEditing
                              ? 'Ganti PDF (Opsional, maks. 20 MB)'
                              : 'Pilih Berkas PDF (Wajib, maks. 20 MB)'),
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
            style: FilledButton.styleFrom(minimumSize: const Size(116, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      );
    });
  }
}

class _TopicVideoDialog extends StatefulWidget {
  const _TopicVideoDialog({
    required this.controller,
    required this.moduleId,
    required this.topic,
  });

  final AdminModulesController controller;
  final int moduleId;
  final AdminTopicModel topic;

  @override
  State<_TopicVideoDialog> createState() => _TopicVideoDialogState();
}

class _TopicVideoDialogState extends State<_TopicVideoDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ytController;
  late final TextEditingController _descController;
  late TopicQuizPosition _position;
  bool _syncedFromServer = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.topic.video;
    _ytController = TextEditingController(text: initial?.youtubeVideoId ?? '');
    _descController = TextEditingController(text: initial?.description ?? '');
    _position = initial?.position ?? TopicQuizPosition.start;
  }

  @override
  void dispose() {
    _ytController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.saveTopicVideo(
      moduleId: widget.moduleId,
      topicId: widget.topic.id,
      position: _position,
      youtubeVideoId: _ytController.text,
      description: _descController.text,
    );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _delete() async {
    final ok = await widget.controller.deleteTopicVideo(
      moduleId: widget.moduleId,
      topicId: widget.topic.id,
    );
    if (ok && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final serverVideo = widget.controller.topicVideo.value;
      final loading = widget.controller.isLoadingVideo.value;
      final saving = widget.controller.isSavingVideo.value;
      final deleting = widget.controller.isDeletingVideo.value;
      final busy = saving || deleting;

      if (!loading && !_syncedFromServer && serverVideo != null) {
        _syncedFromServer = true;
        if (_ytController.text.isEmpty && serverVideo.youtubeVideoId != null) {
          _ytController.text = serverVideo.youtubeVideoId!;
        }
        if (_descController.text.isEmpty && serverVideo.description != null) {
          _descController.text = serverVideo.description!;
        }
        _position = serverVideo.position;
      }

      return AlertDialog(
        title: Text('Video Subbab ${widget.topic.topicCode}'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                AdminErrorBanner(message: widget.controller.videoError.value),
                const Text(
                  'Posisi Video',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final pos in TopicQuizPosition.values)
                      ChoiceChip(
                        label: Text(pos.label),
                        selected: _position == pos,
                        onSelected: busy
                            ? null
                            : (_) => setState(() => _position = pos),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('topic-video-url-input'),
                  controller: _ytController,
                  enabled: !busy,
                  decoration: const InputDecoration(
                    labelText: 'URL YouTube atau ID 11 Karakter *',
                    hintText: 'https://youtu.be/... atau v3F4QW_h32M',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'URL atau ID YouTube wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  enabled: !busy,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 5000,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Ringkas (Opsional)',
                    hintText: 'Ringkasan visual materi (maks. 5.000 karakter)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (serverVideo != null || widget.topic.hasVideo)
            TextButton(
              onPressed: busy ? null : _delete,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: Text(deleting ? 'Menghapus...' : 'Hapus Video'),
            ),
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('topic-video-save-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: busy ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan Video'),
          ),
        ],
      );
    });
  }
}
