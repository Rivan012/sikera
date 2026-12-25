import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/api_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/user_model.dart';
import '../../routes/app_pages.dart';
import '../legal/widgets/legal_links.dart';
import 'profile_controller.dart';

class ProfileTab extends GetView<ProfileController> {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Obx(() {
        final user = controller.user.value;
        return StateView(
          isLoading: controller.isLoading.value,
          loadingMessage: 'Memuat profil...',
          errorMessage: controller.errorMessage.value,
          isEmpty: user == null,
          emptyIcon: Icons.account_circle_outlined,
          emptyMessage:
              'Profil belum tersedia. Muat ulang untuk melihat data akunmu.',
          onRetry: controller.fetchProfile,
          child: user == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  onRefresh: controller.fetchProfile,
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          children: [
                            _ProfileCard(user: user),
                            if (user.isAdmin) ...[
                              const SizedBox(height: 20),
                              _AdminMenuSection(),
                            ],
                            const SizedBox(height: 20),
                            _AcademicDetails(user: user),
                            const SizedBox(height: 16),
                            Text(
                              'Tampilan',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Card(
                              margin: EdgeInsets.zero,
                              child: Obx(
                                () => SwitchListTile(
                                  secondary: Icon(
                                    controller.isDarkMode.value
                                        ? Icons.dark_mode_outlined
                                        : Icons.light_mode_outlined,
                                  ),
                                  title: const Text('Mode gelap'),
                                  subtitle: const Text(
                                    'Gunakan tampilan dengan latar gelap.',
                                  ),
                                  value: controller.isDarkMode.value,
                                  onChanged: controller.toggleTheme,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const LegalLinks(),
                            const SizedBox(height: 8),
                            Center(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  foregroundColor: theme.colorScheme.error,
                                ),
                                onPressed: () => _confirmLogout(context),
                                icon: const Icon(
                                  Icons.logout_rounded,
                                  size: 18,
                                ),
                                label: const Text('Keluar dari akun'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      }),
    );
  }

  void _confirmLogout(BuildContext context) {
    Get.dialog(
      AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk mengakses akun SIKERA.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 48),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () {
              Get.back();
              controller.logout();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final name = user.name.trim();
    final email = user.email?.trim() ?? '';
    final initials = name.isEmpty ? '' : name.characters.first.toUpperCase();
    final fallback = initials.isEmpty
        ? const Icon(
            Icons.person_outline_rounded,
            size: 32,
            color: AppTheme.primary900,
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              initials,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppTheme.primary900,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 34),
                child: Container(
                  width: double.infinity,
                  height: 68,
                  alignment: AlignmentDirectional.topStart,
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        dark ? AppTheme.surfaceDark : AppTheme.primary900,
                        dark
                            ? AppTheme.softAccentSurfaceDark
                            : AppTheme.primary700,
                      ],
                    ),
                  ),
                  child: Image.asset(
                    'assets/logo/sikera_logo_putih.png',
                    width: 46,
                    height: 46,
                    cacheWidth: 160,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.cardColor,
                ),
                child: _AvatarButton(avatar: user.avatar, fallback: fallback),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Column(
              children: [
                Text(
                  name.isEmpty ? 'Nama belum tersedia' : name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email.isEmpty ? 'Email belum tersedia' : email,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                if (user.isAdmin) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? AppTheme.softAccentSurfaceDark
                          : AppTheme.primary50,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      'Peran: Admin',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: dark ? AppTheme.primary200 : AppTheme.primary900,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey('profile-edit-btn'),
                  onPressed: () => Get.toNamed(Routes.PROFILE_EDIT),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit Profil'),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            color: dark
                ? AppTheme.pocketSurfaceDark
                : AppTheme.pocketSurfaceLight,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 36,
              runSpacing: 12,
              children: [
                _metric(
                  context,
                  Icons.workspace_premium_outlined,
                  user.points,
                  'Poin belajar',
                ),
                _metric(
                  context,
                  Icons.date_range_outlined,
                  user.streakDays,
                  'Hari aktif',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, IconData icon, int count, String label) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            Text(
              '$count',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.avatar, required this.fallback});

  final String? avatar;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final raw = avatar?.trim() ?? '';
    final uri = raw.isEmpty ? null : Uri.tryParse(raw);
    final url = uri == null
        ? null
        : Uri.parse(ApiConstants.baseUrl).resolve('/').resolveUri(uri);
    final hasPhoto =
        url != null &&
        (url.scheme == 'https' || url.scheme == 'http') &&
        url.host.isNotEmpty;
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: 'Lihat avatar',
      padding: EdgeInsets.zero,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Avatar profil'),
          scrollable: true,
          content: hasPhoto
              ? SizedBox(
                  width: 320,
                  child: Image.network(
                    url.toString(),
                    height: 280,
                    fit: BoxFit.contain,
                    semanticLabel: 'Foto profil',
                    errorBuilder: (_, _, _) =>
                        const Text('Foto profil gagal dimuat.'),
                  ),
                )
              : Text(
                  raw.isEmpty
                      ? 'Belum ada foto profil.'
                      : 'Foto profil gagal dimuat.',
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
      icon: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child: ColoredBox(
              color: AppTheme.primary50,
              child: hasPhoto
                  ? Image.network(
                      url.toString(),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Center(child: fallback),
                    )
                  : Center(child: fallback),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: CircleAvatar(
              radius: 11,
              backgroundColor: colors.primary,
              child: Icon(
                Icons.open_in_full,
                size: 14,
                color: colors.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AcademicDetails extends StatelessWidget {
  const _AcademicDetails({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fields = [
      (Icons.badge_outlined, 'Nomor induk mahasiswa (NIM)', user.nim),
      (Icons.menu_book_outlined, 'Program studi', user.prodi),
      (Icons.account_balance_outlined, 'Fakultas', user.fakultas),
      (
        Icons.person_outline_rounded,
        'Jenis kelamin',
        switch (user.gender) {
          'L' => 'Laki-laki',
          'P' => 'Perempuan',
          _ => null,
        },
      ),
      (Icons.short_text_rounded, 'Inisial', user.initials),
      (
        Icons.cake_outlined,
        'Usia',
        user.usia != null ? '${user.usia} tahun' : null,
      ),
      (Icons.volunteer_activism_outlined, 'Agama', user.agama),
      (
        Icons.school_outlined,
        'Pendidikan terakhir',
        user.pendidikanTerakhir,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Informasi akademik',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context);
                final columns = constraints.maxWidth >= 2 * scale.scale(230)
                    ? 2
                    : 1;
                return Wrap(
                  children: [
                    for (final (index, (icon, label, value)) in fields.indexed)
                      SizedBox(
                        width: constraints.maxWidth / columns,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (index >= columns) const Divider(height: 1),
                            ListTile(
                              leading: Icon(
                                icon,
                                color: theme.colorScheme.primary,
                              ),
                              title: Text(
                                label,
                                style: theme.textTheme.bodySmall,
                              ),
                              subtitle: Text(
                                value != null && value.trim().isNotEmpty
                                    ? value
                                    : 'Belum tersedia',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminMenuSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Menu Admin',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                key: const ValueKey('profile-admin-pretest-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.assignment_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Kelola Pre-Test',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Kelola bank soal Pre-Test awal sebelum mahasiswa mengakses Modul 1.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_PRETEST),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-posttest-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.quiz_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Kelola Post-Test',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Kelola soal Post-Test Akhir dan masa tunggu penyelesaian modul.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_POSTTEST),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-topic-quiz-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.menu_book_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Kelola Kuis Materi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Atur kuis sisipan di awal, tengah, atau akhir submateri.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_TOPIC_QUIZ),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-dashboard-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.analytics_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Dashboard Riset Admin',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Ringkasan N-Gain, partisipasi, fakultas, dan evaluasi terbaru.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_DASHBOARD),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-users-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.people_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Manajemen Pengguna',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Kelola akun mahasiswa dan admin aktif beserta ringkasan nilai.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_USERS),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-modules-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.library_books_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Modul & Subbab PDF',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Buat modul, banner SVG, subbab PDF, urutan, dan video YouTube.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_MODULES),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-evaluations-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.fact_check_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Analisis & Lembar Evaluasi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Lihat rincian jawaban PG/Likert, statistik N-Gain, dan ekspor Excel.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_EVALUATIONS),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-ratings-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.star_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Rating Aplikasi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Pantau sebaran skor bintang dan kelola rating pengguna.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_RATINGS),
              ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('profile-admin-hotlines-tile'),
                minVerticalPadding: 12,
                leading: Icon(
                  Icons.local_hospital_outlined,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Direktori Layanan & Rujukan',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Kelola kontak faskes, PPKS, dan konseling terverifikasi.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Get.toNamed(Routes.ADMIN_HOTLINES),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
