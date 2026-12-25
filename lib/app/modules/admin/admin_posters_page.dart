import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_poster_model.dart';
import 'controllers/admin_posters_controller.dart';
import 'services/admin_file_helper.dart';
import 'widgets/admin_ui_components.dart';

class AdminPostersPage extends StatefulWidget {
  const AdminPostersPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminPostersPage> createState() => _AdminPostersPageState();
}

class _AdminPostersPageState extends State<AdminPostersPage> {
  late final AdminPostersController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminPostersController>()
        ? Get.find<AdminPostersController>()
        : Get.put(AdminPostersController());
    if (controller.posters.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchPosters();
    }
  }

  Future<void> _openForm({AdminPosterModel? editing}) async {
    controller.formError.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminPosterFormDialog(
        controller: controller,
        editing: editing,
      ),
    );
    if (ok == true && mounted) {
      Get.snackbar(
        editing == null ? 'Poster Ditambahkan' : 'Poster Diperbarui',
        editing == null
            ? 'Poster visual Kaspro berhasil dipublikasikan.'
            : 'Perubahan poster berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void _confirmDelete(AdminPosterModel poster) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus poster Kaspro?'),
        content: Text(
          'Poster "${poster.title}" beserta berkas gambarnya akan dihapus permanen.',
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
              controller.deletePoster(poster);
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
        title: const Text('Poster Visual Kaspro'),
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
            tooltip: 'Tambah poster baru',
            onPressed: () => _openForm(),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
        ],
      ),
      body: Obx(() {
        final posters = controller.posters;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchPosters(forceRefresh: true),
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
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Galeri Poster Edukasi (${posters.length})',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: headingColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Poster yang ditambahkan langsung tampil bagi mahasiswa.',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: secondaryColor,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          key: const ValueKey('admin-posters-add-btn'),
                          onPressed: () => _openForm(),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(168, 46),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Tambah Poster'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && posters.isEmpty,
                    loadingMessage: 'Memuat daftar poster Kaspro...',
                    errorMessage:
                        posters.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: posters.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.photo_library_outlined,
                    emptyMessage:
                        'Belum ada poster visual Kaspro. Tambahkan poster pertama untuk dibagikan kepada mahasiswa.',
                    onRetry: () => controller.fetchPosters(forceRefresh: true),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scaled = MediaQuery.textScalerOf(context).scale(14);
                        final columns = constraints.maxWidth >= 920 && scaled <= 18
                            ? 3
                            : constraints.maxWidth >= 560 && scaled <= 20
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
                            for (final poster in posters)
                              SizedBox(
                                width: width,
                                child: _buildPosterCard(
                                  context,
                                  poster,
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

  Widget _buildPosterCard(
    BuildContext context,
    AdminPosterModel poster,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final isDeleting = controller.deletingPosterId.value == poster.id;
    final resolvedUrl = resolveAdminMediaUrl(poster.imageUrl);
    final isSvg = resolvedUrl?.toLowerCase().endsWith('.svg') == true;
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('admin-poster-card-${poster.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ColoredBox(
              color: isDark
                  ? AppTheme.elevatedSurfaceDark
                  : AppTheme.pocketSurfaceLight,
              child: resolvedUrl == null
                  ? Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 36,
                        color: secondaryColor,
                      ),
                    )
                  : isSvg
                  ? SvgPicture.network(
                      resolvedUrl,
                      fit: BoxFit.cover,
                      placeholderBuilder: (_) => const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Image.network(
                      resolvedUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 34,
                          color: secondaryColor,
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminStatusTag(label: poster.category, tone: AdminTone.info),
                const SizedBox(height: 8),
                Text(
                  poster.title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  poster.caption,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: secondaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Teks bagikan: ${poster.shareText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: ValueKey('edit-poster-${poster.id}'),
                      onPressed: isDeleting
                          ? null
                          : () => _openForm(editing: poster),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(92, 44),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    OutlinedButton.icon(
                      key: ValueKey('delete-poster-${poster.id}'),
                      onPressed: isDeleting
                          ? null
                          : () => _confirmDelete(poster),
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
        ],
      ),
    );
  }
}

class _AdminPosterFormDialog extends StatefulWidget {
  const _AdminPosterFormDialog({
    required this.controller,
    this.editing,
  });

  final AdminPostersController controller;
  final AdminPosterModel? editing;

  @override
  State<_AdminPosterFormDialog> createState() => _AdminPosterFormDialogState();
}

class _AdminPosterFormDialogState extends State<_AdminPosterFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _category;
  late final TextEditingController _caption;
  late final TextEditingController _shareText;
  PickedAdminFile? _imageFile;
  String _fileError = '';

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.editing;
    _title = TextEditingController(text: p?.title ?? '');
    _category = TextEditingController(text: p?.category ?? '');
    _caption = TextEditingController(text: p?.caption ?? '');
    _shareText = TextEditingController(
      text: p?.shareText ?? 'Edukasi SIKERA UNIB',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _caption.dispose();
    _shareText.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _fileError = '');
    final res = await AdminFileHelper.pickPosterImage();
    if (res.canceled) return;
    if (res.error != null) {
      setState(() => _fileError = res.error!);
      return;
    }
    setState(() => _imageFile = res.file);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.savePoster(
      editingId: widget.editing?.id,
      title: _title.text,
      category: _category.text,
      caption: _caption.text,
      shareText: _shareText.text,
      imageFile: _imageFile,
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

      return AlertDialog(
        title: Text(_isEditing ? 'Edit Poster Kaspro' : 'Tambah Poster Kaspro'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: apiError),
                if (_fileError.isNotEmpty) AdminErrorBanner(message: _fileError),
                TextFormField(
                  key: const ValueKey('poster-form-title'),
                  controller: _title,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Judul Poster *',
                    hintText: 'Maks. 255 karakter',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Judul poster wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('poster-form-category'),
                  controller: _category,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Kategori *',
                    hintText: 'Contoh: Higienitas, Infeksi Menular',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Kategori wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('poster-form-caption'),
                  controller: _caption,
                  enabled: !saving,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Caption / Penjelasan *',
                    hintText: 'Ringkasan pesan edukasi poster',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Caption poster wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _shareText,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Teks Bagikan (Opsional)',
                    hintText: 'Edukasi SIKERA UNIB',
                  ),
                ),
                const SizedBox(height: 14),
                if (_imageFile != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.memory(_imageFile!.bytes, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_imageFile!.name} (${_imageFile!.readableSize})',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: saving ? null : _pickImage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: Text(
                    _imageFile != null
                        ? 'Ganti Gambar Poster'
                        : (_isEditing
                              ? 'Ganti Gambar (JPG/PNG/WebP, maks 5 MB)'
                              : 'Pilih Gambar Opsional (JPG/PNG/WebP, maks 5 MB)'),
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
            key: const ValueKey('poster-form-submit-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(116, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      );
    });
  }
}
