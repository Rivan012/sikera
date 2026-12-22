import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/user_model.dart';
import 'profile_controller.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final ProfileController _controller;
  late final TextEditingController _initialsController;
  late final TextEditingController _usiaController;
  late final TextEditingController _prodiController;
  late final TextEditingController _fakultasController;

  UserModel? _seededUser;
  String _selectedGender = 'P';
  String _selectedAgama = ProfileController.agamaOptions.first;
  String _selectedPendidikan = ProfileController.pendidikanOptions.first;
  List<String> _agamaItems = ProfileController.agamaOptions;
  List<String> _pendidikanItems = ProfileController.pendidikanOptions;

  String _errorMessage = '';
  Map<String, String> _fieldErrors = {};
  bool _isSaving = false;
  bool _allowPopOnce = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<ProfileController>();
    _initialsController = TextEditingController();
    _usiaController = TextEditingController();
    _prodiController = TextEditingController();
    _fakultasController = TextEditingController();
    final current = _controller.user.value;
    if (current != null) {
      _seedFromUser(current);
    } else {
      _controller.fetchProfile();
    }
  }

  @override
  void dispose() {
    _initialsController.dispose();
    _usiaController.dispose();
    _prodiController.dispose();
    _fakultasController.dispose();
    super.dispose();
  }

  List<String> _buildOptions(List<String> presets, String? currentValue) {
    final trimmed = currentValue?.trim() ?? '';
    if (trimmed.isEmpty || presets.contains(trimmed)) {
      return presets;
    }
    return [trimmed, ...presets];
  }

  void _seedFromUser(UserModel user) {
    _seededUser = user;
    _initialsController.text = user.initials?.trim() ?? '';
    _usiaController.text = user.usia != null ? '${user.usia}' : '';
    _prodiController.text = user.prodi?.trim() ?? '';
    _fakultasController.text = user.fakultas?.trim() ?? '';

    final normalizedGender = user.gender?.trim().toUpperCase();
    _selectedGender = normalizedGender == 'L' ? 'L' : 'P';

    _agamaItems = _buildOptions(ProfileController.agamaOptions, user.agama);
    final agama = user.agama?.trim() ?? '';
    _selectedAgama = agama.isNotEmpty
        ? agama
        : ProfileController.agamaOptions.first;

    _pendidikanItems = _buildOptions(
      ProfileController.pendidikanOptions,
      user.pendidikanTerakhir,
    );
    final pendidikan = user.pendidikanTerakhir?.trim() ?? '';
    _selectedPendidikan = pendidikan.isNotEmpty
        ? pendidikan
        : ProfileController.pendidikanOptions.first;
  }

  bool get _hasChanges {
    final user = _seededUser;
    if (user == null) return false;
    final originalGender =
        user.gender?.trim().toUpperCase() == 'L' ? 'L' : 'P';
    final originalAgama = (user.agama?.trim().isNotEmpty ?? false)
        ? user.agama!.trim()
        : ProfileController.agamaOptions.first;
    final originalPendidikan =
        (user.pendidikanTerakhir?.trim().isNotEmpty ?? false)
        ? user.pendidikanTerakhir!.trim()
        : ProfileController.pendidikanOptions.first;
    final originalUsia = user.usia != null ? '${user.usia}' : '';

    return _initialsController.text.trim() != (user.initials?.trim() ?? '') ||
        _usiaController.text.trim() != originalUsia ||
        _selectedGender != originalGender ||
        _selectedAgama != originalAgama ||
        _prodiController.text.trim() != (user.prodi?.trim() ?? '') ||
        _fakultasController.text.trim() != (user.fakultas?.trim() ?? '') ||
        _selectedPendidikan != originalPendidikan;
  }

  void _clearFieldError(String field) {
    if (_errorMessage.isEmpty && !_fieldErrors.containsKey(field)) return;
    setState(() {
      _errorMessage = '';
      if (_fieldErrors.containsKey(field)) {
        _fieldErrors = Map<String, String>.from(_fieldErrors)..remove(field);
      }
    });
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text(
          'Perubahan biodata yang belum disimpan akan hilang jika kamu kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _allowPopOnce = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _handleBackPressed() async {
    if (_isSaving) return;
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    await _confirmDiscard();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();

    final usiaText = _usiaController.text.trim();
    final usia = int.tryParse(usiaText);
    final prodi = _prodiController.text.trim();
    final errors = <String, String>{};

    if (usiaText.isEmpty) {
      errors['usia'] = 'Usia wajib diisi.';
    } else if (usia == null || usia < 15 || usia > 40) {
      errors['usia'] = 'Masukkan usia antara 15 dan 40 tahun.';
    }

    if (prodi.isEmpty) {
      errors['prodi'] = 'Program studi wajib diisi.';
    }

    if (_selectedGender != 'L' && _selectedGender != 'P') {
      errors['gender'] = 'Pilih jenis kelamin.';
    }

    if (_selectedAgama.trim().isEmpty) {
      errors['agama'] = 'Pilih agama.';
    }

    if (_selectedPendidikan.trim().isEmpty) {
      errors['pendidikan_terakhir'] = 'Pilih pendidikan terakhir.';
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _errorMessage = 'Periksa kembali kolom biodata yang belum sesuai.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = '';
      _fieldErrors = {};
    });

    final result = await _controller.updateBiodata(
      initials: _initialsController.text.trim(),
      usia: usia!,
      gender: _selectedGender,
      agama: _selectedAgama,
      prodi: prodi,
      fakultas: _fakultasController.text.trim(),
      pendidikanTerakhir: _selectedPendidikan,
    );

    if (!mounted) return;
    if (result.success) {
      setState(() {
        _isSaving = false;
        _allowPopOnce = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pop(true);
        Get.snackbar(
          'Profil Diperbarui',
          result.message ?? 'Biodata kamu berhasil disimpan.',
          backgroundColor: AppTheme.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: AppTheme.radiusMd,
        );
      });
      return;
    }

    setState(() {
      _isSaving = false;
      _fieldErrors = result.fieldErrors;
      _errorMessage =
          result.message ?? 'Biodata belum dapat diperbarui. Coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final cardBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final cardBorder = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return PopScope(
      canPop: _allowPopOnce || (!_isSaving && !_hasChanges),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _isSaving) return;
        _confirmDiscard();
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          title: const Text('Edit Profil'),
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _isSaving ? null : _handleBackPressed,
          ),
        ),
        body: Obx(() {
          final currentUser = _controller.user.value;
          if (_seededUser == null && currentUser != null) {
            _seedFromUser(currentUser);
          }

          return StateView(
            isLoading: _controller.isLoading.value && currentUser == null,
            loadingMessage: 'Memuat data profil...',
            errorMessage: currentUser == null &&
                    _controller.errorMessage.value.isNotEmpty
                ? _controller.errorMessage.value
                : null,
            isEmpty: currentUser == null,
            emptyIcon: Icons.account_circle_outlined,
            emptyMessage:
                'Data profil belum tersedia. Muat ulang terlebih dahulu.',
            onRetry: _controller.fetchProfile,
            child: currentUser == null
                ? const SizedBox.shrink()
                : SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scaledBase = MediaQuery.textScalerOf(
                          context,
                        ).scale(16);
                        final compact =
                            constraints.maxWidth < 360 || scaledBase > 22;
                        final horizontalPad = constraints.maxWidth < 360
                            ? 16.0
                            : constraints.maxWidth >= 768
                            ? 28.0
                            : 20.0;

                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: SingleChildScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.fromLTRB(
                                horizontalPad,
                                16,
                                horizontalPad,
                                32,
                              ),
                              child: LayoutBuilder(
                                builder: (context, inner) {
                                  final twoCol =
                                      inner.maxWidth >= 480 && scaledBase <= 21;
                                  final sideBySideGender =
                                      inner.maxWidth >= 360 && scaledBase <= 20;

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _AccountReadOnlyCard(
                                        user: currentUser,
                                        compact: compact,
                                        isDark: isDark,
                                        headingColor: headingColor,
                                        secondaryColor: secondaryColor,
                                      ),
                                      const SizedBox(height: 16),
                                      _FormSectionCard(
                                        cardBg: cardBg,
                                        cardBorder: cardBorder,
                                        isDark: isDark,
                                        compact: compact,
                                        title: 'Data Pribadi',
                                        subtitle:
                                            'Perbarui data dasar untuk menyesuaikan materi edukasi.',
                                        headingColor: headingColor,
                                        secondaryColor: secondaryColor,
                                        children: [
                                          _responsivePair(
                                            twoCol: twoCol,
                                            first: _textField(
                                              context,
                                              fieldKey: 'edit-profile-initials',
                                              apiField: 'initials',
                                              label: 'Inisial (Opsional)',
                                              hint: 'Contoh: AP',
                                              controller: _initialsController,
                                              textInputAction:
                                                  TextInputAction.next,
                                              onChanged: () =>
                                                  _clearFieldError('initials'),
                                            ),
                                            second: _textField(
                                              context,
                                              fieldKey: 'edit-profile-age',
                                              apiField: 'usia',
                                              label: 'Usia (Tahun)',
                                              hint: '15 sampai 40 tahun',
                                              controller: _usiaController,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              textInputAction:
                                                  TextInputAction.next,
                                              onChanged: () =>
                                                  _clearFieldError('usia'),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Jenis Kelamin',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: headingColor,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          RadioGroup<String>(
                                            groupValue: _selectedGender,
                                            onChanged: (val) {
                                              if (val == null || _isSaving) {
                                                return;
                                              }
                                              setState(() {
                                                _selectedGender = val;
                                                _errorMessage = '';
                                                _fieldErrors =
                                                    Map<String, String>.from(
                                                      _fieldErrors,
                                                    )..remove('gender');
                                              });
                                            },
                                            child: sideBySideGender
                                                ? Row(
                                                    children: [
                                                      Expanded(
                                                        child:
                                                            _genderOptionTile(
                                                              context,
                                                              title:
                                                                  'Perempuan',
                                                              value: 'P',
                                                              selectedValue:
                                                                  _selectedGender,
                                                              isDark: isDark,
                                                            ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child:
                                                            _genderOptionTile(
                                                              context,
                                                              title:
                                                                  'Laki-laki',
                                                              value: 'L',
                                                              selectedValue:
                                                                  _selectedGender,
                                                              isDark: isDark,
                                                            ),
                                                      ),
                                                    ],
                                                  )
                                                : Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    children: [
                                                      _genderOptionTile(
                                                        context,
                                                        title: 'Perempuan',
                                                        value: 'P',
                                                        selectedValue:
                                                            _selectedGender,
                                                        isDark: isDark,
                                                      ),
                                                      const SizedBox(
                                                        height: 10,
                                                      ),
                                                      _genderOptionTile(
                                                        context,
                                                        title: 'Laki-laki',
                                                        value: 'L',
                                                        selectedValue:
                                                            _selectedGender,
                                                        isDark: isDark,
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                          if (_fieldErrors['gender']
                                              case final message?) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              message,
                                              style: TextStyle(
                                                color: colors.error,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 16),
                                          _responsivePair(
                                            twoCol: twoCol,
                                            first: _dropdownField(
                                              context,
                                              dropdownKey: 'edit-profile-agama',
                                              label: 'Agama',
                                              error: _fieldErrors['agama'],
                                              value: _selectedAgama,
                                              items: _agamaItems,
                                              headingColor: headingColor,
                                              onChanged: (val) {
                                                if (val == null) return;
                                                setState(() {
                                                  _selectedAgama = val;
                                                  _errorMessage = '';
                                                  _fieldErrors =
                                                      Map<String, String>.from(
                                                        _fieldErrors,
                                                      )..remove('agama');
                                                });
                                              },
                                            ),
                                            second: _dropdownField(
                                              context,
                                              dropdownKey:
                                                  'edit-profile-pendidikan',
                                              label: 'Pendidikan Terakhir',
                                              error:
                                                  _fieldErrors['pendidikan_terakhir'],
                                              value: _selectedPendidikan,
                                              items: _pendidikanItems,
                                              headingColor: headingColor,
                                              onChanged: (val) {
                                                if (val == null) return;
                                                setState(() {
                                                  _selectedPendidikan = val;
                                                  _errorMessage = '';
                                                  _fieldErrors =
                                                      Map<String, String>.from(
                                                        _fieldErrors,
                                                      )..remove(
                                                        'pendidikan_terakhir',
                                                      );
                                                });
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      _FormSectionCard(
                                        cardBg: cardBg,
                                        cardBorder: cardBorder,
                                        isDark: isDark,
                                        compact: compact,
                                        title: 'Informasi Akademik',
                                        subtitle:
                                            'Sesuaikan program studi dan fakultas aktifmu.',
                                        headingColor: headingColor,
                                        secondaryColor: secondaryColor,
                                        children: [
                                          _responsivePair(
                                            twoCol: twoCol,
                                            first: _textField(
                                              context,
                                              fieldKey: 'edit-profile-prodi',
                                              apiField: 'prodi',
                                              label: 'Program Studi',
                                              hint: 'Contoh: Sistem Informasi',
                                              controller: _prodiController,
                                              textInputAction:
                                                  TextInputAction.next,
                                              onChanged: () =>
                                                  _clearFieldError('prodi'),
                                            ),
                                            second: _textField(
                                              context,
                                              fieldKey: 'edit-profile-fakultas',
                                              apiField: 'fakultas',
                                              label: 'Fakultas (Opsional)',
                                              hint: 'Contoh: Teknik',
                                              controller: _fakultasController,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onSubmitted: _handleSave,
                                              onChanged: () =>
                                                  _clearFieldError('fakultas'),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_errorMessage.isNotEmpty) ...[
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: colors.errorContainer,
                                            borderRadius: BorderRadius.circular(
                                              AppTheme.radiusMd,
                                            ),
                                            border: Border.all(
                                              color: colors.error,
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                Icons.error_outline_rounded,
                                                size: 20,
                                                color: colors.onErrorContainer,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Semantics(
                                                  liveRegion: true,
                                                  child: Text(
                                                    _errorMessage,
                                                    key: const ValueKey(
                                                      'edit-profile-error',
                                                    ),
                                                    style: TextStyle(
                                                      color: colors
                                                          .onErrorContainer,
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      height: 1.45,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 20),
                                      ElevatedButton(
                                        key: const ValueKey(
                                          'edit-profile-save-btn',
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size(
                                            double.infinity,
                                            50,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 14,
                                          ),
                                        ),
                                        onPressed: _isSaving
                                            ? null
                                            : _handleSave,
                                        child: _isSaving
                                            ? const Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text('Menyimpan...'),
                                                ],
                                              )
                                            : const Text('Simpan Perubahan'),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          );
        }),
      ),
    );
  }

  Widget _responsivePair({
    required bool twoCol,
    required Widget first,
    required Widget second,
  }) {
    if (twoCol) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [first, const SizedBox(height: 16), second],
    );
  }

  Widget _genderOptionTile(
    BuildContext context, {
    required String title,
    required String value,
    required String selectedValue,
    required bool isDark,
  }) {
    final colors = Theme.of(context).colorScheme;
    final selected = value == selectedValue;
    final unselectedBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final selectedBg = isDark
        ? AppTheme.softAccentSurfaceDark
        : AppTheme.primary50;
    final selectedBorder = isDark ? AppTheme.primary500 : AppTheme.primary700;

    return Material(
      color: selected ? selectedBg : unselectedBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: selected ? selectedBorder : colors.outline,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: RadioListTile<String>(
        key: ValueKey('edit-profile-gender-$value'),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        value: value,
        enabled: !_isSaving,
        activeColor: selectedBorder,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _dropdownField(
    BuildContext context, {
    required String dropdownKey,
    required String label,
    required String? error,
    required String value,
    required List<String> items,
    required Color headingColor,
    required ValueChanged<String?> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: headingColor,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey(dropdownKey),
          isExpanded: true,
          itemHeight: null,
          initialValue: value,
          decoration: InputDecoration(
            errorText: error,
            errorMaxLines: 6,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: BorderSide(color: colors.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: BorderSide(color: colors.primary, width: 2),
            ),
          ),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: _isSaving ? null : onChanged,
        ),
      ],
    );
  }

  Widget _textField(
    BuildContext context, {
    required String fieldKey,
    required String apiField,
    required String label,
    required String hint,
    required TextEditingController controller,
    required VoidCallback onChanged,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextInputAction? textInputAction,
    VoidCallback? onSubmitted,
  }) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: headingColor,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextField(
            key: ValueKey(fieldKey),
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textInputAction: textInputAction,
            autocorrect: false,
            readOnly: _isSaving,
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: InputDecoration(
              errorText: _fieldErrors[apiField],
              errorMaxLines: 6,
              hintText: hint,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: BorderSide(color: colors.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: BorderSide(color: colors.primary, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountReadOnlyCard extends StatelessWidget {
  const _AccountReadOnlyCard({
    required this.user,
    required this.compact,
    required this.isDark,
    required this.headingColor,
    required this.secondaryColor,
  });

  final UserModel user;
  final bool compact;
  final bool isDark;
  final Color headingColor;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    final bannerBg = isDark
        ? AppTheme.softAccentSurfaceDark
        : AppTheme.primary50;
    final bannerBorder = isDark
        ? AppTheme.borderDark
        : AppTheme.strongBorderLight;

    final rows = [
      ('Nama', user.name.trim().isEmpty ? 'Belum tersedia' : user.name.trim()),
      (
        'Email',
        (user.email?.trim().isEmpty ?? true)
            ? 'Belum tersedia'
            : user.email!.trim(),
      ),
      if (user.nim?.trim().isNotEmpty ?? false) ('NIM', user.nim!.trim()),
    ];

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: bannerBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Akun',
            style: TextStyle(
              fontSize: compact ? 16 : 17,
              fontWeight: FontWeight.w700,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Nama, email, dan NIM mengikuti data akun terdaftar.',
            style: TextStyle(
              fontSize: 13,
              color: secondaryColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    rows[i].$1,
                    style: TextStyle(
                      fontSize: 13,
                      color: secondaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: headingColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.cardBg,
    required this.cardBorder,
    required this.isDark,
    required this.compact,
    required this.title,
    required this.subtitle,
    required this.headingColor,
    required this.secondaryColor,
    required this.children,
  });

  final Color cardBg;
  final Color cardBorder;
  final bool isDark;
  final bool compact;
  final String title;
  final String subtitle;
  final Color headingColor;
  final Color secondaryColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: cardBorder, width: 1),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              color: headingColor,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13.5,
              color: secondaryColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }
}
