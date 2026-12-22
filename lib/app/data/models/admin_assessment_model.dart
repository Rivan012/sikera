import 'module_model.dart';

enum AssessmentKind { pretest, posttest }

class AdminQuestionModel {
  final int id;
  final int? moduleId;
  final AssessmentKind kind;
  final String questionText;
  final List<QuestionOption> options;
  final String correctAnswer;
  final int? sortOrder;

  const AdminQuestionModel({
    required this.id,
    this.moduleId,
    required this.kind,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    this.sortOrder,
  });

  factory AdminQuestionModel.fromJson(
    Map<String, dynamic> json, {
    required AssessmentKind defaultKind,
    int? fallbackModuleId,
  }) {
    final parsedOptions = QuestionOption.parseList(json);
    final rawType = json['type']?.toString().trim().toLowerCase() ?? '';
    final resolvedKind = rawType == 'posttest'
        ? AssessmentKind.posttest
        : rawType == 'pretest'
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

    final rawModuleId = json['module_id'];
    final parsedModuleId = rawModuleId is int
        ? rawModuleId
        : int.tryParse(rawModuleId?.toString() ?? '') ?? fallbackModuleId;

    return AdminQuestionModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      moduleId: resolvedKind == AssessmentKind.pretest ? parsedModuleId : null,
      kind: resolvedKind,
      questionText: (json['question_text'] ?? json['question'] ?? '')
          .toString()
          .trim(),
      options: parsedOptions,
      correctAnswer: rawCorrect,
      sortOrder: json['order'] is int
          ? json['order'] as int
          : int.tryParse(json['order']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      if (moduleId != null) 'module_id': moduleId,
      'type': kind == AssessmentKind.pretest ? 'pretest' : 'posttest',
      'question_text': questionText.trim(),
      'options': options
          .map(
            (o) => {
              'label': o.label.trim().toUpperCase(),
              'text': o.text.trim(),
            },
          )
          .toList(),
      'correct_answer': correctAnswer.trim().toUpperCase(),
    };
  }
}
