import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/module_model.dart';
import 'admin_assessment_controller.dart';

class _EditableQuizQuestion {
  _EditableQuizQuestion({
    this.id = 0,
    String questionText = '',
    List<QuestionOption>? options,
    String correctAnswer = 'A',
    String explanation = '',
  }) : questionController = TextEditingController(text: questionText),
       explanationController = TextEditingController(text: explanation),
       correctAnswer = correctAnswer.trim().toUpperCase().isNotEmpty
           ? correctAnswer.trim().toUpperCase()
           : 'A' {
    final source = (options != null && options.length >= 2)
        ? options
        : [
            QuestionOption(label: 'A', text: ''),
            QuestionOption(label: 'B', text: ''),
          ];
    for (final opt in source) {
      optionControllers.add(TextEditingController(text: opt.text));
    }
  }

  final int id;
  final TextEditingController questionController;
  final List<TextEditingController> optionControllers = [];
  final TextEditingController explanationController;
  String correctAnswer;

  void dispose() {
    questionController.dispose();
    explanationController.dispose();
    for (final c in optionControllers) {
      c.dispose();
    }
  }
}

class AdminTopicQuizFormPage extends StatefulWidget {
  const AdminTopicQuizFormPage({super.key});

  @override
  State<AdminTopicQuizFormPage> createState() => _AdminTopicQuizFormPageState();
}

class _AdminTopicQuizFormPageState extends State<AdminTopicQuizFormPage> {
  static const List<String> _optionLabels = ['A', 'B', 'C', 'D', 'E', 'F'];
  static const int _maxQuestions = 10;

  final _formKey = GlobalKey<FormState>();
  late final AdminAssessmentController controller;
  late final int _moduleId;
  late final int _topicId;
  late final String _topicLabel;
  late TopicQuizPosition _position;
  final List<_EditableQuizQuestion> _questions = [];

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminAssessmentController>()
        ? Get.find<AdminAssessmentController>()
        : Get.put(AdminAssessmentController());

    final args = Get.arguments is Map ? Get.arguments as Map : {};
    _moduleId =
        args['moduleId'] as int? ?? controller.selectedQuizModuleId.value ?? 1;
    _topicId =
        args['topicId'] as int? ?? controller.selectedQuizTopicId.value ?? 1;
    _topicLabel = args['topicLabel']?.toString() ?? 'Submateri';
    final existing = args['quiz'] is TopicQuizModel
        ? args['quiz'] as TopicQuizModel
        : null;

    _position = existing?.position ?? TopicQuizPosition.middle;
    if (existing != null && existing.questions.isNotEmpty) {
      for (final q in existing.questions) {
        _questions.add(
          _EditableQuizQuestion(
            id: q.id,
            questionText: q.questionText,
            options: q.options,
            correctAnswer: q.correctAnswer ?? 'A',
            explanation: q.explanation ?? '',
          ),
        );
      }
    } else {
      _questions.add(_EditableQuizQuestion());
    }
  }

  @override
  void dispose() {
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }

  void _addQuestion() {
    if (_questions.length >= _maxQuestions) return;
    setState(() {
      _questions.add(_EditableQuizQuestion());
    });
  }

  void _removeQuestion(int index) {
    if (_questions.length <= 1) return;
    setState(() {
      _questions[index].dispose();
      _questions.removeAt(index);
    });
  }

  void _addOption(_EditableQuizQuestion question) {
    if (question.optionControllers.length >= _optionLabels.length) return;
    setState(() {
      question.optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(_EditableQuizQuestion question, int optionIndex) {
    if (question.optionControllers.length <= 2) return;
    setState(() {
      final removedLabel = _optionLabels[optionIndex];
      question.optionControllers[optionIndex].dispose();
      question.optionControllers.removeAt(optionIndex);
      final validLabels = _optionLabels
          .take(question.optionControllers.length)
          .toList();
      if (!validLabels.contains(question.correctAnswer) ||
          question.correctAnswer == removedLabel) {
        question.correctAnswer = validLabels.first;
      }
    });
  }

  Future<void> _submit() async {
    controller.topicQuizFormError.value = '';
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payloadQuestions = <TopicQuizQuestionModel>[];
    for (final item in _questions) {
      final options = <QuestionOption>[];
      for (var i = 0; i < item.optionControllers.length; i++) {
        options.add(
          QuestionOption(
            label: _optionLabels[i],
            text: item.optionControllers[i].text.trim(),
          ),
        );
      }
      final explanation = item.explanationController.text.trim();
      payloadQuestions.add(
        TopicQuizQuestionModel(
          id: item.id,
          questionText: item.questionController.text.trim(),
          options: options,
          correctAnswer: item.correctAnswer,
          explanation: explanation.isEmpty ? null : explanation,
        ),
      );
    }

    final saved = await controller.saveAdminTopicQuiz(
      moduleId: _moduleId,
      topicId: _topicId,
      position: _position,
      questions: payloadQuestions,
    );

    if (saved && mounted) {
      Get.back(result: true);
      Get.snackbar(
        'Kuis Materi Disimpan',
        'Kuis berhasil disimpan pada posisi ${_position.label}.',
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
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Obx(() {
      final isSaving = controller.isSavingTopicQuiz.value;
      final apiError = controller.topicQuizFormError.value;

      return PopScope(
        canPop: !isSaving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Atur Kuis Materi')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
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
                              Text(
                                _topicLabel,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: headingColor,
                                ),
                              ),
                              const SizedBox(height: 16),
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
                                        fontSize: 13.5,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              Text(
                                'Posisi Kuis di Flipbook',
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
                                  for (final pos in TopicQuizPosition.values)
                                    ChoiceChip(
                                      key: ValueKey(
                                        'topic-quiz-position-${pos.apiValue}',
                                      ),
                                      label: Text(pos.label),
                                      selected: _position == pos,
                                      onSelected: isSaving
                                          ? null
                                          : (_) => setState(
                                              () => _position = pos,
                                            ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.padded,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                      selectedColor: isDark
                                          ? AppTheme.softAccentSurfaceDark
                                          : AppTheme.primary50,
                                      backgroundColor: isDark
                                          ? AppTheme.surfaceDark
                                          : AppTheme.surfaceLight,
                                      side: BorderSide(
                                        color: _position == pos
                                            ? accent
                                            : borderColor,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              for (var qIdx = 0;
                                  qIdx < _questions.length;
                                  qIdx++) ...[
                                if (qIdx > 0) const SizedBox(height: 16),
                                _buildQuestionEditorCard(
                                  context,
                                  index: qIdx,
                                  question: _questions[qIdx],
                                  isSaving: isSaving,
                                  headingColor: headingColor,
                                  secondaryColor: secondaryColor,
                                ),
                              ],
                              const SizedBox(height: 16),
                              if (_questions.length < _maxQuestions)
                                OutlinedButton.icon(
                                  key: const ValueKey(
                                    'topic-quiz-add-question-btn',
                                  ),
                                  onPressed: isSaving ? null : _addQuestion,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 20),
                                  label: Text(
                                    'Tambah Pertanyaan (${_questions.length}/$_maxQuestions)',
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
                        border: Border(top: BorderSide(color: borderColor)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving ? null : () => Get.back(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              key: const ValueKey('topic-quiz-save-btn'),
                              onPressed: isSaving ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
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
                                isSaving ? 'Menyimpan...' : 'Simpan Kuis',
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

  Widget _buildQuestionEditorCard(
    BuildContext context, {
    required int index,
    required _EditableQuizQuestion question,
    required bool isSaving,
    required Color headingColor,
    required Color secondaryColor,
  }) {
    final optionCount = question.optionControllers.length;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                  'Pertanyaan ${index + 1}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                if (_questions.length > 1)
                  TextButton.icon(
                    onPressed: isSaving ? null : () => _removeQuestion(index),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(110, 44),
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus Soal'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: ValueKey('topic-quiz-question-input-$index'),
              controller: question.questionController,
              enabled: !isSaving,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Teks Pertanyaan',
                hintText: 'Tulis pertanyaan pemahaman materi',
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
                  'Pilihan Jawaban & Kunci',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                if (optionCount < _optionLabels.length)
                  TextButton.icon(
                    onPressed: isSaving ? null : () => _addOption(question),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(110, 44),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah Opsi'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            RadioGroup<String>(
              groupValue: question.correctAnswer,
              onChanged: (value) {
                if (value != null && !isSaving) {
                  setState(() => question.correctAnswer = value);
                }
              },
              child: Column(
                children: [
                  for (var i = 0; i < optionCount; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Tooltip(
                            message:
                                'Jadikan ${_optionLabels[i]} kunci jawaban',
                            child: SizedBox(
                              width: 44,
                              height: 48,
                              child: Radio<String>(
                                key: ValueKey(
                                  'topic-quiz-correct-$index-${_optionLabels[i]}',
                                ),
                                value: _optionLabels[i],
                                enabled: !isSaving,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey(
                                'topic-quiz-option-$index-${_optionLabels[i]}',
                              ),
                              controller: question.optionControllers[i],
                              enabled: !isSaving,
                              decoration: InputDecoration(
                                labelText: 'Pilihan ${_optionLabels[i]}',
                                hintText:
                                    'Masukkan teks pilihan ${_optionLabels[i]}',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Pilihan ${_optionLabels[i]} wajib diisi.';
                                }
                                return null;
                              },
                            ),
                          ),
                          if (optionCount > 2) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Hapus pilihan ${_optionLabels[i]}',
                              onPressed: isSaving
                                  ? null
                                  : () => _removeOption(question, i),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(44, 48),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: ValueKey('topic-quiz-explanation-input-$index'),
              controller: question.explanationController,
              enabled: !isSaving,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Penjelasan Jawaban (Opsional)',
                hintText: 'Tampil setelah mahasiswa mengirim jawaban kuis',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Kunci jawaban terpilih: ${question.correctAnswer}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
