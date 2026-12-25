import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/admin_assessment_model.dart';
import '../../data/models/module_model.dart';
import 'admin_assessment_controller.dart';

class AdminQuestionFormPage extends StatefulWidget {
  const AdminQuestionFormPage({super.key});

  @override
  State<AdminQuestionFormPage> createState() => _AdminQuestionFormPageState();
}

class _AdminQuestionFormPageState extends State<AdminQuestionFormPage> {
  static final List<String> _alphabetLabels = List.generate(
    26,
    (i) => String.fromCharCode(65 + i),
  );

  final _formKey = GlobalKey<FormState>();
  late final AdminAssessmentController controller;
  late final AssessmentKind kind;
  AdminQuestionModel? editingQuestion;

  String _answerFormat = 'multiple_choice';
  late final TextEditingController _questionController;
  late final TextEditingController _explanationController;
  final List<TextEditingController> _optionControllers = [];
  final List<TextEditingController> _pointsControllers = [];
  String _correctAnswer = 'A';
  String? _correctAnswerError;

  List<String> get _activeLabels => _alphabetLabels;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminAssessmentController>()
        ? Get.find<AdminAssessmentController>()
        : Get.put(AdminAssessmentController());

    final args = Get.arguments is Map ? Get.arguments as Map : {};
    kind = args['kind'] is AssessmentKind
        ? args['kind'] as AssessmentKind
        : AssessmentKind.pretest;
    editingQuestion = args['question'] is AdminQuestionModel
        ? args['question'] as AdminQuestionModel
        : null;

    _answerFormat = editingQuestion?.answerFormat == 'likert'
        ? 'likert'
        : 'multiple_choice';

    _questionController = TextEditingController(
      text: editingQuestion?.questionText ?? '',
    );
    _explanationController = TextEditingController(
      text: editingQuestion?.explanation ?? '',
    );

    final initialOptions = editingQuestion?.options ?? const [];
    if (initialOptions.length >= 2) {
      for (var i = 0; i < initialOptions.length; i++) {
        final opt = initialOptions[i];
        _optionControllers.add(TextEditingController(text: opt.text));
        final defaultPts = initialOptions.length - i;
        _pointsControllers.add(
          TextEditingController(text: (opt.points ?? defaultPts).toString()),
        );
      }
      _correctAnswer = editingQuestion!.correctAnswer.isNotEmpty
          ? editingQuestion!.correctAnswer.toUpperCase()
          : _activeLabels.first;
    } else if (_answerFormat == 'likert') {
      for (final opt in AdminQuestionModel.defaultAdminLikertOptions()) {
        _optionControllers.add(TextEditingController(text: opt.text));
        _pointsControllers.add(
          TextEditingController(text: (opt.points ?? 1).toString()),
        );
      }
      _correctAnswer = '';
    } else {
      for (var i = 0; i < 4; i++) {
        _optionControllers.add(TextEditingController());
        _pointsControllers.add(TextEditingController(text: '${4 - i}'));
      }
      _correctAnswer = 'A';
    }
  }

  void _switchFormat(String nextFormat) {
    if (_answerFormat == nextFormat) return;
    setState(() {
      _answerFormat = nextFormat;
      _correctAnswerError = null;
      for (final c in _optionControllers) {
        c.dispose();
      }
      for (final c in _pointsControllers) {
        c.dispose();
      }
      _optionControllers.clear();
      _pointsControllers.clear();
      if (nextFormat == 'likert') {
        for (final opt in AdminQuestionModel.defaultAdminLikertOptions()) {
          _optionControllers.add(TextEditingController(text: opt.text));
          _pointsControllers.add(
            TextEditingController(text: (opt.points ?? 1).toString()),
          );
        }
        _correctAnswer = '';
      } else {
        for (var i = 0; i < 4; i++) {
          _optionControllers.add(TextEditingController());
          _pointsControllers.add(TextEditingController(text: '${4 - i}'));
        }
        _correctAnswer = 'A';
      }
    });
  }

  @override
  void dispose() {
    _questionController.dispose();
    _explanationController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    for (final c in _pointsControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length >= _activeLabels.length) return;
    setState(() {
      _optionControllers.add(TextEditingController());
      _pointsControllers.add(TextEditingController(text: '1'));
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    setState(() {
      final removedLabel = _activeLabels[index];
      _optionControllers[index].dispose();
      _pointsControllers[index].dispose();
      _optionControllers.removeAt(index);
      _pointsControllers.removeAt(index);
      final validLabels = _activeLabels.take(_optionControllers.length).toList();
      if (_answerFormat != 'likert' &&
          (!validLabels.contains(_correctAnswer) ||
              _correctAnswer == removedLabel)) {
        _correctAnswer = validLabels.first;
      }
    });
  }

  Future<void> _submit() async {
    controller.formErrorMessage.value = '';
    setState(() => _correctAnswerError = null);

    final validForm = _formKey.currentState?.validate() ?? false;
    final validLabels = _activeLabels.take(_optionControllers.length).toList();
    if (_answerFormat != 'likert' && !validLabels.contains(_correctAnswer)) {
      setState(() {
        _correctAnswerError = 'Pilih satu kunci jawaban yang benar.';
      });
      return;
    }
    if (!validForm) return;

    final options = <QuestionOption>[];
    for (var i = 0; i < _optionControllers.length; i++) {
      final pts = _answerFormat == 'likert'
          ? int.tryParse(_pointsControllers[i].text.trim())
          : null;
      options.add(
        QuestionOption(
          label: _activeLabels[i],
          text: _optionControllers[i].text.trim(),
          points: pts,
        ),
      );
    }

    final saved = await controller.saveQuestion(
      kind: kind,
      editingId: editingQuestion?.id,
      answerFormat: _answerFormat,
      questionText: _questionController.text.trim(),
      options: options,
      correctAnswer: _answerFormat == 'likert' ? '' : _correctAnswer,
      explanation: _explanationController.text.trim().isEmpty
          ? null
          : _explanationController.text.trim(),
    );

    if (saved && mounted) {
      Get.back(result: true);
      Get.snackbar(
        editingQuestion == null ? 'Soal Ditambahkan' : 'Soal Diperbarui',
        kind == AssessmentKind.pretest
            ? 'Soal Pre-Test berhasil disimpan.'
            : 'Soal Post-Test berhasil disimpan.',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final isEditing = editingQuestion != null;
    final title = kind == AssessmentKind.pretest
        ? (isEditing ? 'Edit Soal Pre-Test' : 'Tambah Soal Pre-Test')
        : (isEditing ? 'Edit Soal Post-Test' : 'Tambah Soal Post-Test');

    return Obx(() {
      final isSaving = controller.isSaving.value;
      final apiError = controller.formErrorMessage.value;
      final isLikert = _answerFormat == 'likert';

      return PopScope(
        canPop: !isSaving,
        child: Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (apiError.isNotEmpty) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusMd,
                                      ),
                                    ),
                                    child: Text(
                                      apiError,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onErrorContainer,
                                        fontSize: 13.5,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              Text(
                                'Format Jawaban',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: headingColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    key: const ValueKey(
                                      'form-format-multiple_choice',
                                    ),
                                    label: const Text('Pilihan Ganda'),
                                    selected: !isLikert,
                                    onSelected: isSaving
                                        ? null
                                        : (_) => _switchFormat(
                                            'multiple_choice',
                                          ),
                                  ),
                                  ChoiceChip(
                                    key: const ValueKey('form-format-likert'),
                                    label: const Text('Skala Likert'),
                                    selected: isLikert,
                                    onSelected: isSaving
                                        ? null
                                        : (_) => _switchFormat('likert'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Pertanyaan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: headingColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                key: const ValueKey('form-question-input'),
                                controller: _questionController,
                                enabled: !isSaving,
                                minLines: 2,
                                maxLines: 5,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Tulis pertanyaan secara jelas dan mudah dipahami mahasiswa',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Pertanyaan wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    isLikert
                                        ? 'Skala Pilihan Likert & Bobot Poin'
                                        : 'Pilihan Jawaban & Kunci (A sampai Z)',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: headingColor,
                                    ),
                                  ),
                                  if (_optionControllers.length <
                                      _activeLabels.length)
                                    TextButton.icon(
                                      onPressed: isSaving ? null : _addOption,
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Tambah Opsi'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isLikert
                                    ? 'Tentukan label pernyataan dan bobot poin untuk setiap tingkat skala. Item Likert tidak membutuhkan kunci jawaban.'
                                    : 'Pilih huruf jawaban yang benar pada tombol pilihan di sebelah kiri.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: secondaryColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              RadioGroup<String>(
                                groupValue: _correctAnswer,
                                onChanged: (value) {
                                  if (!isLikert &&
                                      value != null &&
                                      !isSaving) {
                                    setState(() {
                                      _correctAnswer = value;
                                      _correctAnswerError = null;
                                    });
                                  }
                                },
                                child: Column(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < _optionControllers.length;
                                      i++
                                    )
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (!isLikert) ...[
                                              Tooltip(
                                                message:
                                                    'Tandai ${_activeLabels[i]} sebagai kunci jawaban',
                                                child: SizedBox(
                                                  width: 44,
                                                  height: 48,
                                                  child: Radio<String>(
                                                    key: ValueKey(
                                                      'form-correct-${_activeLabels[i]}',
                                                    ),
                                                    value: _activeLabels[i],
                                                    enabled: !isSaving,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                            ],
                                            Expanded(
                                              child: TextFormField(
                                                key: ValueKey(
                                                  'form-option-${_activeLabels[i]}',
                                                ),
                                                controller:
                                                    _optionControllers[i],
                                                enabled: !isSaving,
                                                decoration: InputDecoration(
                                                  labelText:
                                                      'Pilihan ${_activeLabels[i]}',
                                                  hintText:
                                                      'Masukkan teks pilihan ${_activeLabels[i]}',
                                                ),
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.trim().isEmpty) {
                                                    return 'Pilihan ${_activeLabels[i]} wajib diisi.';
                                                  }
                                                  return null;
                                                },
                                              ),
                                            ),
                                            if (isLikert) ...[
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                width: 78,
                                                child: TextFormField(
                                                  key: ValueKey(
                                                    'form-points-${_activeLabels[i]}',
                                                  ),
                                                  controller:
                                                      _pointsControllers[i],
                                                  enabled: !isSaving,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration:
                                                      const InputDecoration(
                                                        labelText: 'Poin',
                                                      ),
                                                  validator: (v) {
                                                    if (!isLikert) return null;
                                                    final n = int.tryParse(
                                                      v?.trim() ?? '',
                                                    );
                                                    if (n == null || n < 0) {
                                                      return 'Angka';
                                                    }
                                                    return null;
                                                  },
                                                ),
                                              ),
                                            ],
                                            if (_optionControllers.length >
                                                2) ...[
                                              const SizedBox(width: 4),
                                              IconButton(
                                                tooltip:
                                                    'Hapus pilihan ${_activeLabels[i]}',
                                                onPressed: isSaving
                                                    ? null
                                                    : () => _removeOption(i),
                                                style: IconButton.styleFrom(
                                                  minimumSize: const Size(
                                                    44,
                                                    48,
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                  size: 20,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (_correctAnswerError != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    _correctAnswerError!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              if (!isLikert) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppTheme.elevatedSurfaceDark
                                        : AppTheme.pocketSurfaceLight,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusMd,
                                    ),
                                  ),
                                  child: Text(
                                    'Kunci jawaban terpilih: $_correctAnswer',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: headingColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              Text(
                                'Penjelasan (Opsional)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: headingColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: const ValueKey('form-explanation-input'),
                                controller: _explanationController,
                                enabled: !isSaving,
                                minLines: 2,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Catatan atau pembahasan ilmiah untuk lembar jawaban evaluasi',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        border: Border(
                          top: BorderSide(
                            color: isDark
                                ? AppTheme.borderDark
                                : AppTheme.borderLight,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving ? null : () => Get.back(),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              key: const ValueKey('form-save-question-btn'),
                              onPressed: isSaving ? null : _submit,
                              icon: isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined, size: 20),
                              label: Text(
                                isSaving ? 'Menyimpan...' : 'Simpan Soal',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
