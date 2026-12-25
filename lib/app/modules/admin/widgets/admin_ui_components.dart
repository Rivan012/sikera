import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_module_model.dart';
import '../services/admin_file_helper.dart';

void showAdminSnackbar({
  required String title,
  required String message,
  required Color backgroundColor,
}) {
  if (Get.overlayContext == null) return;
  Get.snackbar(
    title,
    message,
    backgroundColor: backgroundColor,
    colorText: Colors.white,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(16),
  );
}

enum AdminTone { neutral, info, success, warning, error }

class AdminColors {
  AdminColors._();

  static const Color warningTextLight = Color(0xFF8A5A10);
  static const Color warningTextDark = Color(0xFFFCD34D);
  static const Color warningBgDark = Color(0xFF33250E);

  static const Color successTextDark = Color(0xFF6EE7B7);
  static const Color successBgDark = Color(0xFF0F2E28);

  static const Color errorTextDark = Color(0xFFFFB4AB);
  static const Color errorBgDark = Color(0xFF4C252B);

  static (Color fg, Color bg) tonePair(BuildContext context, AdminTone tone) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (tone) {
      AdminTone.neutral => (
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
        isDark ? AppTheme.elevatedSurfaceDark : AppTheme.pocketSurfaceLight,
      ),
      AdminTone.info => (
        isDark ? AppTheme.primary200 : AppTheme.primary900,
        isDark ? AppTheme.softAccentSurfaceDark : AppTheme.primary50,
      ),
      AdminTone.success => (
        isDark ? successTextDark : AppTheme.success,
        isDark ? successBgDark : AppTheme.successLight,
      ),
      AdminTone.warning => (
        isDark ? warningTextDark : warningTextLight,
        isDark ? warningBgDark : AppTheme.warningLight,
      ),
      AdminTone.error => (
        isDark ? errorTextDark : AppTheme.error,
        isDark ? errorBgDark : AppTheme.errorLight,
      ),
    };
  }

  static AdminTone nGainTone(String category) {
    final normalized = category.trim().toLowerCase();
    if (normalized.contains('tinggi') || normalized.contains('high')) {
      return AdminTone.success;
    }
    if (normalized.contains('sedang') || normalized.contains('medium')) {
      return AdminTone.info;
    }
    if (normalized.contains('rendah') || normalized.contains('low')) {
      return AdminTone.warning;
    }
    return AdminTone.neutral;
  }

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];
}

String? resolveAdminMediaUrl(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final trimmed = raw.trim();
  String url;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    url = trimmed;
  } else {
    final origin = Uri.parse(ApiConstants.baseUrl).origin;
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    url = '$origin$cleanPath';
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    if (ApiConstants.baseUrl.contains('10.0.2.2')) {
      url = url
          .replaceAll('127.0.0.1:8000', '10.0.2.2:8000')
          .replaceAll('localhost:8000', '10.0.2.2:8000');
    }
  }
  return url;
}

class AdminStatusTag extends StatelessWidget {
  const AdminStatusTag({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final AdminTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = AdminColors.tonePair(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminShellMenuButton extends StatelessWidget {
  const AdminShellMenuButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: TextButton.icon(
        key: const ValueKey('admin-mobile-menu-btn'),
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: fg,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        icon: const Icon(Icons.menu_rounded, size: 22),
        label: const Text(
          'Menu',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class AdminErrorBanner extends StatelessWidget {
  const AdminErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    if (message.trim().isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminPaginationBar extends StatelessWidget {
  const AdminPaginationBar({
    super.key,
    required this.currentPage,
    required this.lastPage,
    required this.totalItems,
    required this.onPageSelected,
  });

  final int currentPage;
  final int lastPage;
  final int totalItems;
  final ValueChanged<int> onPageSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Text(
            'Halaman $currentPage dari $lastPage · $totalItems data',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: secondary,
              fontFeatures: AdminColors.tabularFigures,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: currentPage > 1
                    ? () => onPageSelected(currentPage - 1)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(116, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text('Sebelumnya'),
              ),
              OutlinedButton.icon(
                onPressed: currentPage < lastPage
                    ? () => onPageSelected(currentPage + 1)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(116, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: const Text('Berikutnya'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminExcelImportDialog extends StatefulWidget {
  const AdminExcelImportDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.maxMb,
    this.allowLegacyXls = true,
    required this.onImport,
  });

  final String title;
  final String subtitle;
  final int maxMb;
  final bool allowLegacyXls;
  final Future<AdminImportResult?> Function(
    PickedAdminFile file,
    bool overwrite,
  )
  onImport;

  @override
  State<AdminExcelImportDialog> createState() => _AdminExcelImportDialogState();
}

class _AdminExcelImportDialogState extends State<AdminExcelImportDialog> {
  PickedAdminFile? _selectedFile;
  bool _overwrite = true;
  bool _isSubmitting = false;
  String _error = '';
  AdminImportResult? _result;

  Future<void> _pickFile() async {
    setState(() => _error = '');
    final outcome = await AdminFileHelper.pickExcel(
      maxMb: widget.maxMb,
      allowLegacyXls: widget.allowLegacyXls,
    );
    if (outcome.canceled) return;
    if (outcome.error != null) {
      setState(() => _error = outcome.error!);
      return;
    }
    setState(() {
      _selectedFile = outcome.file;
      _result = null;
    });
  }

  Future<void> _submit() async {
    final file = _selectedFile;
    if (file == null) {
      setState(() => _error = 'Pilih berkas Excel terlebih dahulu.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = '';
    });
    final res = await widget.onImport(file, _overwrite);
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      if (res != null) {
        _result = res;
      } else {
        _error = 'Impor gagal diproses. Periksa format workbook lalu coba lagi.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.subtitle,
              style: TextStyle(fontSize: 13.5, height: 1.45, color: secondary),
            ),
            const SizedBox(height: 14),
            if (_error.isNotEmpty) AdminErrorBanner(message: _error),
            if (_result != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? AdminColors.successBgDark
                      : AppTheme.successLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _result!.message,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AdminColors.successTextDark
                            : AppTheme.success,
                      ),
                    ),
                    if (_result!.readableEntries.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      for (final entry in _result!.readableEntries)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '${entry.key}: ${entry.value}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppTheme.textPrimaryDark
                                  : AppTheme.primary900,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.elevatedSurfaceDark
                    : AppTheme.pocketSurfaceLight,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _selectedFile == null
                        ? 'Belum ada berkas dipilih (maks. ${widget.maxMb} MB)'
                        : '${_selectedFile!.name} (${_selectedFile!.readableSize})',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _pickFile,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: Text(
                      _selectedFile == null
                          ? 'Pilih Berkas Excel'
                          : 'Ganti Berkas',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Timpa data lama (overwrite)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Perbarui data yang sudah ada dengan isi workbook baru.',
                style: TextStyle(fontSize: 12.5),
              ),
              value: _overwrite,
              onChanged: _isSubmitting
                  ? null
                  : (v) => setState(() => _overwrite = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(_result != null ? 'Tutup' : 'Batal'),
        ),
        if (_result == null)
          FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(124, 44)),
            icon: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.file_upload_outlined, size: 18),
            label: Text(_isSubmitting ? 'Mengimpor...' : 'Mulai Impor'),
          ),
      ],
    );
  }
}

class AdminScoreBar extends StatelessWidget {
  const AdminScoreBar({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.valueText,
    required this.color,
  });

  final String label;
  final double value;
  final double maxValue;
  final String valueText;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    final track = isDark ? AppTheme.elevatedSurfaceDark : AppTheme.primary50;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppTheme.textPrimaryDark : AppTheme.primary900,
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppTheme.textSecondaryDark
                    : AppTheme.textSecondaryLight,
                fontFeatures: AdminColors.tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: track,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
