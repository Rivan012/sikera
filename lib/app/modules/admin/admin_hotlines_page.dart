import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_hotline_model.dart';
import 'controllers/admin_hotlines_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminHotlinesPage extends StatefulWidget {
  const AdminHotlinesPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminHotlinesPage> createState() => _AdminHotlinesPageState();
}

class _AdminHotlinesPageState extends State<AdminHotlinesPage> {
  late final AdminHotlinesController controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminHotlinesController>()
        ? Get.find<AdminHotlinesController>()
        : Get.put(AdminHotlinesController());
    _searchController.text = controller.searchQuery.value;
    if (controller.hotlines.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchHotlines();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _launchHref(String href) async {
    final uri = Uri.tryParse(href);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openForm({AdminHotlineModel? editing}) async {
    controller.formError.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _HotlineFormDialog(
        controller: controller,
        editing: editing,
      ),
    );
    if (ok == true && mounted) {
      Get.snackbar(
        editing == null ? 'Layanan Ditambahkan' : 'Layanan Diperbarui',
        editing == null
            ? 'Layanan rujukan berhasil ditambahkan dan langsung tampil di direktori publik.'
            : 'Perubahan layanan rujukan berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void _confirmDelete(AdminHotlineModel hotline) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus layanan rujukan?'),
        content: Text(
          '"${hotline.name}" akan dihapus dari direktori layanan admin dan landing page publik.',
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
              controller.deleteHotline(hotline);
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
        title: const Text('Direktori Layanan & Rujukan'),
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
            tooltip: 'Tambah layanan rujukan',
            onPressed: () => _openForm(),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Obx(() {
        final items = controller.hotlines;
        final categories = controller.categories;
        final summary = controller.summary.value;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchHotlines(forceRefresh: true),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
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
                              'Direktori Rujukan Publik',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: headingColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total ${summary.totalHotlines} layanan · ${summary.verifiedPhoneCount} telepon terverifikasi · ${summary.verifiedWhatsappCount} WhatsApp terverifikasi',
                              style: TextStyle(
                                fontSize: 13,
                                color: secondaryColor,
                                fontFeatures: AdminColors.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          key: const ValueKey('admin-hotlines-add-btn'),
                          onPressed: () => _openForm(),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(170, 46),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Tambah Layanan'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: controller.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: 'Cari layanan rujukan',
                      hintText: 'Nama, kategori, nomor telepon, alamat',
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
                            tooltip: 'Cari layanan',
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
                    children: [
                      ChoiceChip(
                        label: const Text('Semua Kategori'),
                        selected: controller.categoryFilter.value == 'all',
                        onSelected: (_) => controller.setCategoryFilter('all'),
                      ),
                      for (final cat in categories)
                        ChoiceChip(
                          label: Text(cat),
                          selected: controller.categoryFilter.value == cat,
                          onSelected: (_) => controller.setCategoryFilter(cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && items.isEmpty,
                    loadingMessage: 'Memuat direktori layanan...',
                    errorMessage:
                        items.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: items.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.local_hospital_outlined,
                    emptyMessage:
                        'Belum ada layanan rujukan yang cocok dengan filter ini.',
                    onRetry: () => controller.fetchHotlines(forceRefresh: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildHotlineCard(
                            context,
                            items[i],
                            isDark,
                            headingColor,
                            secondaryColor,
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

  Widget _buildHotlineCard(
    BuildContext context,
    AdminHotlineModel hotline,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final isDeleting = controller.deletingHotlineId.value == hotline.id;
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('admin-hotline-card-${hotline.id}'),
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
                AdminStatusTag(label: hotline.category, tone: AdminTone.info),
                AdminStatusTag(
                  label: hotline.operatingHours,
                  tone: AdminTone.neutral,
                  icon: Icons.schedule_rounded,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hotline.name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: headingColor,
              ),
            ),
            if (hotline.description != null) ...[
              const SizedBox(height: 4),
              Text(
                hotline.description!,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: secondaryColor,
                ),
              ),
            ],
            if (hotline.address != null) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: secondaryColor,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      hotline.address!,
                      style: TextStyle(fontSize: 13, color: secondaryColor),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AdminStatusTag(
                  label: hotline.isVerifiedPhone
                      ? 'Telepon Terverifikasi: ${hotline.phoneNumber}'
                      : 'Telepon Belum Terverifikasi: ${hotline.phoneNumber}',
                  tone: hotline.isVerifiedPhone
                      ? AdminTone.success
                      : AdminTone.warning,
                  icon: hotline.isVerifiedPhone
                      ? Icons.verified_outlined
                      : Icons.info_outline_rounded,
                ),
                if (hotline.whatsappNumber != null)
                  AdminStatusTag(
                    label: hotline.isVerifiedWhatsapp
                        ? 'WA Terverifikasi: ${hotline.whatsappNumber}'
                        : 'WA Belum Terverifikasi: ${hotline.whatsappNumber}',
                    tone: hotline.isVerifiedWhatsapp
                        ? AdminTone.success
                        : AdminTone.warning,
                    icon: hotline.isVerifiedWhatsapp
                        ? Icons.verified_outlined
                        : Icons.info_outline_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (hotline.telHref != null)
                      TextButton.icon(
                        onPressed: () => _launchHref(hotline.telHref!),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(100, 44),
                        ),
                        icon: const Icon(Icons.call_outlined, size: 18),
                        label: const Text('Uji Telepon'),
                      ),
                    if (hotline.whatsappHref != null)
                      TextButton.icon(
                        onPressed: () => _launchHref(hotline.whatsappHref!),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(104, 44),
                        ),
                        icon: const Icon(Icons.chat_outlined, size: 18),
                        label: const Text('Uji WhatsApp'),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: ValueKey('edit-hotline-${hotline.id}'),
                      onPressed: isDeleting
                          ? null
                          : () => _openForm(editing: hotline),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(92, 44),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    OutlinedButton.icon(
                      key: ValueKey('delete-hotline-${hotline.id}'),
                      onPressed: isDeleting
                          ? null
                          : () => _confirmDelete(hotline),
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
          ],
        ),
      ),
    );
  }
}

class _HotlineFormDialog extends StatefulWidget {
  const _HotlineFormDialog({
    required this.controller,
    this.editing,
  });

  final AdminHotlinesController controller;
  final AdminHotlineModel? editing;

  @override
  State<_HotlineFormDialog> createState() => _HotlineFormDialogState();
}

class _HotlineFormDialogState extends State<_HotlineFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late final TextEditingController _address;
  late final TextEditingController _hours;
  late final TextEditingController _description;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final h = widget.editing;
    _name = TextEditingController(text: h?.name ?? '');
    _category = TextEditingController(text: h?.category ?? '');
    _phone = TextEditingController(text: h?.phoneNumber ?? '');
    _whatsapp = TextEditingController(text: h?.whatsappNumber ?? '');
    _address = TextEditingController(text: h?.address ?? '');
    _hours = TextEditingController(text: h?.operatingHours ?? '24 Jam');
    _description = TextEditingController(text: h?.description ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _address.dispose();
    _hours.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.saveHotline(
      editingId: widget.editing?.id,
      name: _name.text,
      category: _category.text,
      phoneNumber: _phone.text,
      whatsappNumber: _whatsapp.text,
      address: _address.text,
      operatingHours: _hours.text,
      description: _description.text,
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
        title: Text(_isEditing ? 'Edit Layanan Rujukan' : 'Tambah Layanan Rujukan'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: widget.controller.formError.value),
                TextFormField(
                  key: const ValueKey('hotline-form-name'),
                  controller: _name,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Nama Layanan *',
                    hintText: 'Contoh: Klinik Pratama UNIB',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama layanan wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('hotline-form-category'),
                  controller: _category,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Kategori *',
                    hintText:
                        'Contoh: Faskes & Rumah Sakit, PPKS Kampus, Konseling Psikologi',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Kategori wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('hotline-form-phone'),
                  controller: _phone,
                  enabled: !saving,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Telepon *',
                    hintText: 'Minimal 7 digit valid agar tampil sebagai tombol kontak',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nomor telepon wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsapp,
                  enabled: !saving,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp (Opsional)',
                    hintText: '08... atau 628...',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hours,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Jam Operasional',
                    hintText: '24 Jam atau Senin - Jumat (08.00 - 15.00 WIB)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  enabled: !saving,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat (Opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  enabled: !saving,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Layanan (Opsional)',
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
            key: const ValueKey('hotline-form-submit-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(116, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      );
    });
  }
}
