import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_rating_model.dart';
import 'controllers/admin_ratings_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminRatingsPage extends StatefulWidget {
  const AdminRatingsPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminRatingsPage> createState() => _AdminRatingsPageState();
}

class _AdminRatingsPageState extends State<AdminRatingsPage> {
  late final AdminRatingsController controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminRatingsController>()
        ? Get.find<AdminRatingsController>()
        : Get.put(AdminRatingsController());
    _searchController.text = controller.searchQuery.value;
    if (controller.ratings.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchRatings();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateDialog() async {
    controller.formError.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _RatingFormDialog(controller: controller),
    );
    if (ok == true && mounted) {
      Get.snackbar(
        'Rating Disimpan',
        'Data rating pengguna berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _openEditDialog(AdminRatingModel item) async {
    controller.formError.value = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _RatingFormDialog(controller: controller, editing: item),
    );
    if (ok == true && mounted) {
      Get.snackbar(
        'Rating Diperbarui',
        'Nilai rating berhasil diperbarui.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void _confirmDelete(AdminRatingModel item) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus rating ini?'),
        content: Text(
          'Rating ${item.rating}/5 dari ${item.user?.name ?? 'Pengguna #${item.userId}'} akan dihapus dari ringkasan landing page.',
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
              controller.deleteRating(item);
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
        title: const Text('Manajemen Rating Aplikasi'),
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
            tooltip: 'Simpan rating pengguna',
            onPressed: _openCreateDialog,
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Obx(() {
        final items = controller.ratings;
        final summary = controller.summary.value;
        final pageInfo = controller.pagination.value;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchRatings(forceRefresh: true),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _buildRatingSummaryCard(
                    context,
                    summary,
                    isDark,
                    headingColor,
                    secondaryColor,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: controller.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: 'Cari pemberi rating',
                      hintText: 'Nama, email, NIM, prodi, atau fakultas',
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
                            tooltip: 'Cari rating',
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
                      for (final opt in const [
                        ('all', 'Semua'),
                        ('5', '5 Bintang'),
                        ('4', '4 Bintang'),
                        ('3', '3 Bintang'),
                        ('2', '2 Bintang'),
                        ('1', '1 Bintang'),
                      ])
                        ChoiceChip(
                          key: ValueKey('admin-rating-filter-${opt.$1}'),
                          label: Text(opt.$2),
                          selected: controller.ratingFilter.value == opt.$1,
                          onSelected: (_) => controller.setRatingFilter(opt.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && items.isEmpty,
                    loadingMessage: 'Memuat daftar rating aplikasi...',
                    errorMessage:
                        items.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: items.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.star_outline_rounded,
                    emptyMessage:
                        'Belum ada data rating untuk filter ini.',
                    onRetry: () => controller.fetchRatings(forceRefresh: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildRatingCard(
                            context,
                            items[i],
                            isDark,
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
                                controller.fetchRatings(page: p),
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

  Widget _buildRatingSummaryCard(
    BuildContext context,
    AdminRatingSummary summary,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 680 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18;

            final left = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Skor Rata-rata Aplikasi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      summary.averageRating.toStringAsFixed(2),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: headingColor,
                        fontFeatures: AdminColors.tabularFigures,
                      ),
                    ),
                    Text(
                      '/ 5',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${summary.totalRatings} penilaian tercatat',
                  style: TextStyle(fontSize: 13, color: secondaryColor),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const ValueKey('admin-rating-add-btn'),
                  onPressed: _openCreateDialog,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Catat Rating',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            );

            final right = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (summary.distribution.isEmpty)
                  Text(
                    'Sebaran skor bintang akan muncul setelah ada rating.',
                    style: TextStyle(fontSize: 13, color: secondaryColor),
                  )
                else
                  for (var i = 0; i < summary.distribution.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    AdminScoreBar(
                      label: '${summary.distribution[i].rating} Bintang',
                      value: summary.distribution[i].percentage,
                      maxValue: 100,
                      valueText:
                          '${summary.distribution[i].count} (${summary.distribution[i].percentage.toStringAsFixed(0)}%)',
                      color: isDark ? AppTheme.primary500 : AppTheme.primary700,
                    ),
                  ],
              ],
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: left),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: right),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 16), right],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRatingCard(
    BuildContext context,
    AdminRatingModel item,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final isDeleting = controller.deletingRatingId.value == item.id;
    final theme = Theme.of(context);
    final user = item.user;

    return Card(
      key: ValueKey('admin-rating-card-${item.id}'),
      margin: EdgeInsets.zero,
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
                  user?.name ?? 'Pengguna #${item.userId}',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                AdminStatusTag(
                  label: '${item.rating} / 5 Bintang',
                  tone: item.rating >= 4
                      ? AdminTone.success
                      : item.rating == 3
                      ? AdminTone.info
                      : AdminTone.warning,
                  icon: Icons.star_rounded,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (user?.nim != null) 'NIM ${user!.nim}',
                if (user?.prodi != null) user!.prodi!,
                if (user?.fakultas != null) user!.fakultas!,
                if (item.updatedAtLabel != null) item.updatedAtLabel!,
              ].join(' · '),
              style: TextStyle(fontSize: 13, color: secondaryColor),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  key: ValueKey('edit-rating-${item.id}'),
                  onPressed: isDeleting ? null : () => _openEditDialog(item),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(112, 44),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ubah Nilai'),
                ),
                OutlinedButton.icon(
                  key: ValueKey('delete-rating-${item.id}'),
                  onPressed: isDeleting ? null : () => _confirmDelete(item),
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

class _RatingFormDialog extends StatefulWidget {
  const _RatingFormDialog({
    required this.controller,
    this.editing,
  });

  final AdminRatingsController controller;
  final AdminRatingModel? editing;

  @override
  State<_RatingFormDialog> createState() => _RatingFormDialogState();
}

class _RatingFormDialogState extends State<_RatingFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _userIdController;
  late int _rating;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _userIdController = TextEditingController(
      text: widget.editing?.userId.toString() ?? '',
    );
    _rating = widget.editing?.rating ?? 5;
  }

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = _isEditing
        ? await widget.controller.updateRating(
            ratingId: widget.editing!.id,
            rating: _rating,
          )
        : await widget.controller.saveRating(
            userId: int.parse(_userIdController.text.trim()),
            rating: _rating,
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
        title: Text(
          _isEditing ? 'Ubah Nilai Rating' : 'Simpan Rating Pengguna',
        ),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: widget.controller.formError.value),
                if (!_isEditing) ...[
                  TextFormField(
                    key: const ValueKey('rating-form-user-id'),
                    controller: _userIdController,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ID Pengguna *',
                      hintText: 'Masukkan ID akun pengguna',
                    ),
                    validator: (v) {
                      final n = int.tryParse(v?.trim() ?? '');
                      if (n == null || n < 1) {
                        return 'ID pengguna harus berupa angka valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  Text(
                    widget.editing!.user?.name ??
                        'Pengguna #${widget.editing!.userId}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                const Text(
                  'Pilih Skor Bintang (1 sampai 5)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var star = 1; star <= 5; star++)
                      ChoiceChip(
                        key: ValueKey('rating-form-star-$star'),
                        label: Text('$star Bintang'),
                        selected: _rating == star,
                        onSelected: saving
                            ? null
                            : (_) => setState(() => _rating = star),
                      ),
                  ],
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
            key: const ValueKey('rating-form-submit-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(116, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      );
    });
  }
}
