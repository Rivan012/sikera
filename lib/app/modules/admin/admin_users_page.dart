import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_user_model.dart';
import 'controllers/admin_users_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({
    super.key,
    this.standalone = false,
    this.onOpenDrawer,
  });

  final bool standalone;
  final VoidCallback? onOpenDrawer;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  late final AdminUsersController controller;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminUsersController>()
        ? Get.find<AdminUsersController>()
        : Get.put(AdminUsersController());
    _searchController.text = controller.searchQuery.value;
    if (controller.users.isEmpty &&
        !controller.isLoading.value &&
        controller.errorMessage.value.isEmpty) {
      controller.fetchUsers();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openUserDetail(AdminUserModel user) async {
    controller.selectedUser.value = user;
    controller.fetchUserDetail(user.id);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _AdminUserDetailSheet(
        controller: controller,
        onEdit: (latest) {
          Navigator.of(ctx).pop();
          _openUserForm(editing: latest);
        },
      ),
    );
  }

  Future<void> _openUserForm({AdminUserModel? editing}) async {
    controller.formError.value = '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminUserFormDialog(
        controller: controller,
        editing: editing,
      ),
    );
    if (saved == true && mounted) {
      Get.snackbar(
        editing == null ? 'Pengguna Ditambahkan' : 'Pengguna Diperbarui',
        editing == null
            ? 'Akun pengguna baru berhasil dibuat.'
            : 'Perubahan data pengguna berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void _confirmDelete(AdminUserModel user) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus pengguna?'),
        content: Text(
          'Akun "${user.name}" (${user.email}) akan dihapus permanen. Sistem menolak penghapusan akun admin yang sedang login.',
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
              controller.deleteUser(user);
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
        title: const Text('Manajemen Pengguna'),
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
            tooltip: 'Tambah pengguna baru',
            key: const ValueKey('admin-users-add-icon-btn'),
            onPressed: () => _openUserForm(),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: Obx(() {
        final users = controller.users;
        final summary = controller.summary.value;
        final activeRole = controller.roleFilter.value;

        return RefreshIndicator(
          color: AppTheme.primary700,
          onRefresh: () => controller.fetchUsers(forceRefresh: true),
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
                              'Akun Aktif SIKERA',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: headingColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total ${summary.totalAllUsers} akun · ${summary.totalMahasiswaUsers} mahasiswa · ${summary.totalAdminUsers} admin',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: secondaryColor,
                                fontFeatures: AdminColors.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          key: const ValueKey('admin-users-add-btn'),
                          onPressed: () => _openUserForm(),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(180, 46),
                          ),
                          icon: const Icon(Icons.person_add_outlined, size: 19),
                          label: const Text('Tambah Pengguna'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('admin-users-search-input'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: controller.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: 'Cari pengguna',
                      hintText: 'Nama, email, NIM, atau inisial',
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
                            tooltip: 'Jalankan pencarian',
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
                        ('mahasiswa', 'Mahasiswa'),
                        ('admin', 'Admin'),
                      ])
                        ChoiceChip(
                          key: ValueKey('admin-users-role-${opt.$1}'),
                          label: Text(opt.$2),
                          selected: activeRole == opt.$1,
                          onSelected: (_) => controller.setRoleFilter(opt.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StateView(
                    isLoading: controller.isLoading.value && users.isEmpty,
                    loadingMessage: 'Memuat daftar pengguna...',
                    errorMessage:
                        users.isEmpty && controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : null,
                    isEmpty: users.isEmpty && !controller.isLoading.value,
                    emptyIcon: Icons.people_outline_rounded,
                    emptyMessage:
                        controller.searchQuery.value.isNotEmpty ||
                            activeRole != 'all'
                        ? 'Tidak ada pengguna yang cocok dengan filter atau kata kunci pencarian.'
                        : 'Belum ada pengguna terdaftar. Tambahkan akun baru untuk memulai.',
                    onRetry: () => controller.fetchUsers(forceRefresh: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < users.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildUserCard(
                            context,
                            users[i],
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

  Widget _buildUserCard(
    BuildContext context,
    AdminUserModel user,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final isDeleting = controller.deletingUserId.value == user.id;
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('admin-user-card-${user.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openUserDetail(user),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: isDark
                        ? AppTheme.softAccentSurfaceDark
                        : AppTheme.primary50,
                    child: Text(
                      user.displayInitials,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: headingColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              user.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: headingColor,
                              ),
                            ),
                            AdminStatusTag(
                              label: user.isAdmin ? 'Admin' : 'Mahasiswa',
                              tone: user.isAdmin
                                  ? AdminTone.warning
                                  : AdminTone.info,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            user.email,
                            if (user.nim != null) 'NIM ${user.nim}',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryColor,
                          ),
                        ),
                        if (user.prodi != null || user.fakultas != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (user.prodi != null) user.prodi!,
                              if (user.fakultas != null) user.fakultas!,
                            ].join(' · '),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AdminStatusTag(
                    label: user.pretestCompleted
                        ? 'Pre-Test: ${user.pretestAvgScore?.toStringAsFixed(0) ?? 'Selesai'}'
                        : 'Pre-Test: Belum',
                    tone: user.pretestCompleted
                        ? AdminTone.success
                        : AdminTone.neutral,
                    icon: user.pretestCompleted
                        ? Icons.check_circle_outline_rounded
                        : Icons.schedule_rounded,
                  ),
                  AdminStatusTag(
                    label: user.posttestCompleted
                        ? 'Post-Test: ${user.posttestScore?.toStringAsFixed(0) ?? 'Selesai'}'
                        : 'Post-Test: Belum',
                    tone: user.posttestCompleted
                        ? AdminTone.success
                        : AdminTone.neutral,
                  ),
                  if (user.nGainScore != null)
                    AdminStatusTag(
                      label: 'N-Gain ${user.nGainScore!.toStringAsFixed(2)}',
                      tone: AdminTone.info,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _openUserDetail(user),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(88, 44),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Detail'),
                  ),
                  OutlinedButton.icon(
                    key: ValueKey('edit-user-${user.id}'),
                    onPressed: isDeleting
                        ? null
                        : () => _openUserForm(editing: user),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(92, 44),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                  OutlinedButton.icon(
                    key: ValueKey('delete-user-${user.id}'),
                    onPressed: isDeleting ? null : () => _confirmDelete(user),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(96, 44),
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: 0.7),
                      ),
                    ),
                    icon: isDeleting
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colorScheme.error,
                            ),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(isDeleting ? 'Menghapus...' : 'Hapus'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminUserDetailSheet extends StatelessWidget {
  const _AdminUserDetailSheet({
    required this.controller,
    required this.onEdit,
  });

  final AdminUsersController controller;
  final ValueChanged<AdminUserModel> onEdit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Obx(() {
        final user = controller.selectedUser.value;
        if (controller.isLoadingDetail.value && user == null) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (user == null) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              controller.detailError.value.isEmpty
                  ? 'Data pengguna tidak ditemukan.'
                  : controller.detailError.value,
            ),
          );
        }

        final rows = [
          ('Email', user.email),
          ('Peran', user.isAdmin ? 'Admin' : 'Mahasiswa'),
          ('NIM', user.nim ?? '-'),
          ('Inisial', user.initials ?? '-'),
          ('Usia', user.usia != null ? '${user.usia} tahun' : '-'),
          (
            'Jenis Kelamin',
            user.gender == 'L'
                ? 'Laki-laki'
                : user.gender == 'P'
                ? 'Perempuan'
                : '-',
          ),
          ('Agama', user.agama ?? '-'),
          ('Program Studi', user.prodi ?? '-'),
          ('Fakultas', user.fakultas ?? '-'),
          ('Pendidikan Terakhir', user.pendidikanTerakhir ?? '-'),
          ('Poin', '${user.points}'),
          ('Biodata Terisi', user.isBiodataFilled ? 'Ya' : 'Belum'),
          (
            'Rata-rata Pre-Test',
            user.pretestAvgScore?.toStringAsFixed(1) ?? '-',
          ),
          ('Skor Post-Test', user.posttestScore?.toStringAsFixed(1) ?? '-'),
          ('N-Gain', user.nGainScore?.toStringAsFixed(3) ?? '-'),
        ];

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      user.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onEdit(user),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(92, 44),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              if (controller.isLoadingDetail.value)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              const SizedBox(height: 14),
              for (final (label, val) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 150,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          val,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _AdminUserFormDialog extends StatefulWidget {
  const _AdminUserFormDialog({
    required this.controller,
    this.editing,
  });

  final AdminUsersController controller;
  final AdminUserModel? editing;

  @override
  State<_AdminUserFormDialog> createState() => _AdminUserFormDialogState();
}

class _AdminUserFormDialogState extends State<_AdminUserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _nim;
  late final TextEditingController _initials;
  late final TextEditingController _usia;
  late final TextEditingController _agama;
  late final TextEditingController _prodi;
  late final TextEditingController _fakultas;
  late final TextEditingController _pendidikan;
  late final TextEditingController _points;
  late final TextEditingController _password;
  late final TextEditingController _passwordConfirm;

  late String _role;
  String? _gender;
  late bool _isBiodataFilled;
  late bool _pretestCompleted;
  late bool _posttestCompleted;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final u = widget.editing;
    _name = TextEditingController(text: u?.name ?? '');
    _email = TextEditingController(text: u?.email ?? '');
    _nim = TextEditingController(text: u?.nim ?? '');
    _initials = TextEditingController(text: u?.initials ?? '');
    _usia = TextEditingController(text: u?.usia?.toString() ?? '');
    _agama = TextEditingController(text: u?.agama ?? '');
    _prodi = TextEditingController(text: u?.prodi ?? '');
    _fakultas = TextEditingController(text: u?.fakultas ?? '');
    _pendidikan = TextEditingController(text: u?.pendidikanTerakhir ?? '');
    _points = TextEditingController(text: (u?.points ?? 0).toString());
    _password = TextEditingController();
    _passwordConfirm = TextEditingController();
    _role = u?.isAdmin == true ? 'admin' : 'mahasiswa';
    _gender = u?.gender;
    _isBiodataFilled = u?.isBiodataFilled ?? false;
    _pretestCompleted = u?.pretestCompleted ?? false;
    _posttestCompleted = u?.posttestCompleted ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _nim.dispose();
    _initials.dispose();
    _usia.dispose();
    _agama.dispose();
    _prodi.dispose();
    _fakultas.dispose();
    _pendidikan.dispose();
    _points.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'email': _email.text.trim(),
      'role': _role,
      if (_initials.text.trim().isNotEmpty) 'initials': _initials.text.trim(),
      if (_nim.text.trim().isNotEmpty) 'nim': _nim.text.trim().toUpperCase(),
      if (_usia.text.trim().isNotEmpty)
        'usia': int.tryParse(_usia.text.trim()),
      if (_gender != null && _gender!.isNotEmpty) 'gender': _gender,
      if (_agama.text.trim().isNotEmpty) 'agama': _agama.text.trim(),
      if (_prodi.text.trim().isNotEmpty) 'prodi': _prodi.text.trim(),
      if (_fakultas.text.trim().isNotEmpty) 'fakultas': _fakultas.text.trim(),
      if (_pendidikan.text.trim().isNotEmpty)
        'pendidikan_terakhir': _pendidikan.text.trim(),
      'points': int.tryParse(_points.text.trim()) ?? 0,
      'is_biodata_filled': _isBiodataFilled,
      'pretest_completed': _pretestCompleted,
      'posttest_completed': _posttestCompleted,
    };

    if (_password.text.isNotEmpty) {
      payload['password'] = _password.text;
      payload['password_confirmation'] = _passwordConfirm.text;
    }

    final ok = _isEditing
        ? await widget.controller.updateUser(widget.editing!.id, payload)
        : await widget.controller.createUser(payload);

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
        title: Text(_isEditing ? 'Edit Pengguna' : 'Tambah Pengguna Baru'),
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminErrorBanner(message: apiError),
                TextFormField(
                  key: const ValueKey('user-form-name'),
                  controller: _name,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap *',
                    hintText: 'Masukkan nama lengkap',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('user-form-email'),
                  controller: _email,
                  enabled: !saving,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email *',
                    hintText: 'nama@kampus.ac.id',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Email wajib diisi.';
                    }
                    if (!v.contains('@')) return 'Format email belum valid.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const ValueKey('user-form-role'),
                  initialValue: _role,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Peran Akun *'),
                  items: const [
                    DropdownMenuItem(
                      value: 'mahasiswa',
                      child: Text('Mahasiswa'),
                    ),
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  ],
                  onChanged: saving
                      ? null
                      : (v) {
                          if (v != null) setState(() => _role = v);
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nim,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'NIM',
                    hintText: 'G1A026001',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _initials,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Inisial',
                    hintText: 'Otomatis jika kosong',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usia,
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Usia (10-100)',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = int.tryParse(v.trim());
                    if (n == null || n < 10 || n > 100) {
                      return 'Usia harus antara 10 hingga 100.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _gender,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Jenis Kelamin',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                    DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                  ],
                  onChanged: saving
                      ? null
                      : (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _prodi,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Program Studi'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fakultas,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Fakultas'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _agama,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Agama'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _points,
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Poin'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pendidikan,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Pendidikan Terakhir',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('user-form-password'),
                  controller: _password,
                  enabled: !saving,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _isEditing
                        ? 'Kata Sandi Baru (Opsional)'
                        : 'Kata Sandi * (min. 6 karakter)',
                  ),
                  validator: (v) {
                    final text = v ?? '';
                    if (!_isEditing && text.isEmpty) {
                      return 'Kata sandi wajib diisi.';
                    }
                    if (text.isNotEmpty && text.length < 6) {
                      return 'Kata sandi minimal 6 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('user-form-password-confirm'),
                  controller: _passwordConfirm,
                  enabled: !saving,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _isEditing
                        ? 'Konfirmasi Kata Sandi Baru'
                        : 'Konfirmasi Kata Sandi *',
                  ),
                  validator: (v) {
                    if (_password.text.isNotEmpty && v != _password.text) {
                      return 'Konfirmasi kata sandi tidak cocok.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Biodata sudah terisi'),
                  value: _isBiodataFilled,
                  onChanged: saving
                      ? null
                      : (v) => setState(() => _isBiodataFilled = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pre-Test selesai'),
                  value: _pretestCompleted,
                  onChanged: saving
                      ? null
                      : (v) => setState(() => _pretestCompleted = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Post-Test selesai'),
                  value: _posttestCompleted,
                  onChanged: saving
                      ? null
                      : (v) => setState(() => _posttestCompleted = v),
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
            key: const ValueKey('user-form-submit-btn'),
            style: FilledButton.styleFrom(minimumSize: const Size(116, 44)),
            onPressed: saving ? null : _submit,
            child: Text(saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      );
    });
  }
}
