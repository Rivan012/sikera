import 'module_model.dart';

enum AssessmentKind { pretest, posttest }

class AdminQuestionModel {
  final int id;
  final int? moduleId;
  final AssessmentKind kind;
  final String answerFormat;
  final String questionText;
  final List<QuestionOption> options;
  final String correctAnswer;
  final String? explanation;
  final int? sortOrder;

  const AdminQuestionModel({
    required this.id,
    this.moduleId,
    required this.kind,
    this.answerFormat = 'multiple_choice',
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    this.explanation,
    this.sortOrder,
  });

  static List<QuestionOption> defaultAdminLikertOptions() => [
    QuestionOption(label: 'A', text: 'Sangat Setuju', points: 4),
    QuestionOption(label: 'B', text: 'Setuju', points: 3),
    QuestionOption(label: 'C', text: 'Kurang Setuju', points: 2),
    QuestionOption(label: 'D', text: 'Tidak Setuju', points: 1),
  ];

  factory AdminQuestionModel.fromJson(
    Map<String, dynamic> json, {
    required AssessmentKind defaultKind,
    int? fallbackModuleId,
  }) {
    final rawFormat =
        json['answer_format']?.toString().trim().toLowerCase() ?? '';
    final resolvedFormat = rawFormat == 'likert' ? 'likert' : 'multiple_choice';
    var parsedOptions = QuestionOption.parseList(json);
    if (parsedOptions.isEmpty && resolvedFormat == 'likert') {
      parsedOptions = QuestionModel.defaultLikertOptions();
    }
    final rawType = json['type']?.toString().trim().toLowerCase() ?? '';
    final resolvedKind = rawType == 'posttest' || rawType == 'post_test'
        ? AssessmentKind.posttest
        : rawType == 'pretest' || rawType == 'pre_test'
        ? AssessmentKind.pretest
        : defaultKind;

    final rawCorrect =
        (json['correct_answer'] ??
                json['correct_option'] ??
                json['answer_key'] ??
                '')
            .toString()
            .trim()
            .toUpperCase();

    final rawExplanation = json['explanation']?.toString().trim();

    final rawModuleId = json['module_id'] ?? json['module_target'];
    final parsedModuleId = rawModuleId is int
        ? rawModuleId
        : int.tryParse(rawModuleId?.toString() ?? '') ?? fallbackModuleId;

    return AdminQuestionModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      moduleId: resolvedKind == AssessmentKind.pretest ? parsedModuleId : null,
      kind: resolvedKind,
      answerFormat: resolvedFormat,
      questionText: (json['question_text'] ?? json['question'] ?? '')
          .toString()
          .trim(),
      options: parsedOptions,
      correctAnswer: rawCorrect,
      explanation: rawExplanation != null && rawExplanation.isNotEmpty
          ? rawExplanation
          : null,
      sortOrder: json['order'] is int
          ? json['order'] as int
          : int.tryParse(json['order']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toPayload() {
    final trimmedCorrect = correctAnswer.trim().toUpperCase();
    final trimmedExplanation = explanation?.trim();
    return {
      if (moduleId != null) 'module_id': moduleId,
      'type': kind == AssessmentKind.pretest ? 'pretest' : 'posttest',
      'answer_format': answerFormat,
      'question_text': questionText.trim(),
      'options': options
          .map(
            (o) => {
              'label': o.label.trim().toUpperCase(),
              'text': o.text.trim(),
              if (answerFormat == 'likert' && o.points != null)
                'points': o.points,
            },
          )
          .toList(),
      if (answerFormat != 'likert' || trimmedCorrect.isNotEmpty)
        'correct_answer': trimmedCorrect,
      if (trimmedExplanation != null && trimmedExplanation.isNotEmpty)
        'explanation': trimmedExplanation,
    };
  }
}
