import 'admin_user_model.dart';
import 'module_model.dart';

int _evInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int? _evNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double? _evNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

double _evDouble(dynamic value, {double fallback = 0}) =>
    _evNullableDouble(value) ?? fallback;

String? _evOpt(dynamic value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class AdminPagination {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const AdminPagination({
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 15,
    this.total = 0,
  });

  bool get hasPrev => currentPage > 1;
  bool get hasNext => currentPage < lastPage;

  factory AdminPagination.fromJson(Map<String, dynamic> json) {
    return AdminPagination(
      currentPage: _evInt(json['current_page'], fallback: 1),
      lastPage: _evInt(json['last_page'], fallback: 1),
      perPage: _evInt(json['per_page'], fallback: 15),
      total: _evInt(json['total']),
    );
  }
}

class AdminEvaluationSummary {
  final int totalEvaluations;
  final int totalPosttests;
  final int totalPretests;
  final double avgPostScore;
  final double avgPreScore;
  final double avgNGain;
  final int highGainCount;
  final int mediumGainCount;
  final int lowGainCount;

  const AdminEvaluationSummary({
    this.totalEvaluations = 0,
    this.totalPosttests = 0,
    this.totalPretests = 0,
    this.avgPostScore = 0,
    this.avgPreScore = 0,
    this.avgNGain = 0,
    this.highGainCount = 0,
    this.mediumGainCount = 0,
    this.lowGainCount = 0,
  });

  factory AdminEvaluationSummary.fromJson(Map<String, dynamic> json) {
    return AdminEvaluationSummary(
      totalEvaluations: _evInt(json['total_evaluations']),
      totalPosttests: _evInt(json['total_posttests']),
      totalPretests: _evInt(json['total_pretests']),
      avgPostScore: _evDouble(json['avg_post_score']),
      avgPreScore: _evDouble(json['avg_pre_score']),
      avgNGain: _evDouble(json['avg_n_gain']),
      highGainCount: _evInt(json['high_gain_count']),
      mediumGainCount: _evInt(json['medium_gain_count']),
      lowGainCount: _evInt(json['low_gain_count']),
    );
  }
}

class AdminEvaluationItem {
  final int id;
  final int? userId;
  final String type;
  final int? moduleNumber;
  final double totalScore;
  final double? preScore;
  final double? postScore;
  final double? nGainScore;
  final double? pairedNGain;
  final String? nGainCategory;
  final String? submittedAt;
  final String? submittedAtLabel;
  final String userName;
  final String? userNim;
  final String? userInitials;
  final String? userProdi;
  final String? userFakultas;

  const AdminEvaluationItem({
    required this.id,
    this.userId,
    required this.type,
    this.moduleNumber,
    required this.totalScore,
    this.preScore,
    this.postScore,
    this.nGainScore,
    this.pairedNGain,
    this.nGainCategory,
    this.submittedAt,
    this.submittedAtLabel,
    required this.userName,
    this.userNim,
    this.userInitials,
    this.userProdi,
    this.userFakultas,
  });

  bool get isPostTest => type.toLowerCase().contains('post');
  String get typeLabel => isPostTest ? 'Post-Test' : 'Pre-Test';
  String get moduleLabel =>
      moduleNumber == null ? 'Umum' : 'Modul $moduleNumber';
  double? get effectiveNGain => pairedNGain ?? nGainScore;

  String get resolvedNGainCategory {
    if (nGainCategory != null && nGainCategory!.isNotEmpty) {
      return nGainCategory!;
    }
    final g = effectiveNGain;
    if (g == null) return '-';
    if (g >= 0.7) return 'Tinggi';
    if (g >= 0.3) return 'Sedang';
    return 'Rendah';
  }

  factory AdminEvaluationItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : null;
    return AdminEvaluationItem(
      id: _evInt(json['id']),
      userId: _evNullableInt(json['user_id'] ?? user?['id']),
      type: (json['type'] ?? 'pre_test').toString().trim(),
      moduleNumber: _evNullableInt(json['module_number']),
      totalScore: _evDouble(json['total_score']),
      preScore: _evNullableDouble(json['pre_score']),
      postScore: _evNullableDouble(json['post_score']),
      nGainScore: _evNullableDouble(json['n_gain_score']),
      pairedNGain: _evNullableDouble(json['paired_n_gain']),
      nGainCategory: _evOpt(json['n_gain_category']),
      submittedAt: _evOpt(json['submitted_at']),
      submittedAtLabel: _evOpt(json['submitted_at_label']),
      userName:
          _evOpt(json['user_name'] ?? user?['name']) ?? 'Mahasiswa',
      userNim: _evOpt(json['user_nim'] ?? user?['nim']),
      userInitials: _evOpt(json['user_initials'] ?? user?['initials']),
      userProdi: _evOpt(json['user_prodi'] ?? user?['prodi']),
      userFakultas: _evOpt(json['user_fakultas'] ?? user?['fakultas']),
    );
  }
}

class AdminEvaluationQuestionItem {
  final int questionId;
  final int number;
  final String answerFormat;
  final String questionText;
  final List<QuestionOption> options;
  final String? userAnswer;
  final String? userAnswerText;
  final String? correctAnswer;
  final String? correctAnswerText;
  final bool? isCorrect;
  final int? earnedPoints;
  final int? maxPoints;
  final String? explanation;
  final String? comparisonAnswer;
  final String? comparisonAnswerText;

  const AdminEvaluationQuestionItem({
    required this.questionId,
    required this.number,
    required this.answerFormat,
    required this.questionText,
    this.options = const [],
    this.userAnswer,
    this.userAnswerText,
    this.correctAnswer,
    this.correctAnswerText,
    this.isCorrect,
    this.earnedPoints,
    this.maxPoints,
    this.explanation,
    this.comparisonAnswer,
    this.comparisonAnswerText,
  });

  bool get isLikert => answerFormat.toLowerCase() == 'likert';

  factory AdminEvaluationQuestionItem.fromJson(
    Map<String, dynamic> json, {
    int fallbackNumber = 1,
  }) {
    final rawFormat =
        (json['answer_format'] ?? 'multiple_choice').toString().trim().toLowerCase();
    return AdminEvaluationQuestionItem(
      questionId: _evInt(json['question_id'] ?? json['id']),
      number: _evInt(json['number'] ?? json['index'], fallback: fallbackNumber),
      answerFormat: rawFormat == 'likert' ? 'likert' : 'multiple_choice',
      questionText: (json['question_text'] ?? json['question'] ?? '')
          .toString()
          .trim(),
      options: QuestionOption.parseList(json),
      userAnswer: _evOpt(json['user_answer'] ?? json['selected_answer']),
      userAnswerText: _evOpt(
        json['user_answer_text'] ?? json['selected_answer_text'],
      ),
      correctAnswer: _evOpt(json['correct_answer']),
      correctAnswerText: _evOpt(json['correct_answer_text']),
      isCorrect: json['is_correct'] is bool ? json['is_correct'] as bool : null,
      earnedPoints: _evNullableInt(
        json['earned_points'] ?? json['points'] ?? json['likert_points'],
      ),
      maxPoints: _evNullableInt(json['max_points'] ?? json['likert_max_points']),
      explanation: _evOpt(json['explanation']),
      comparisonAnswer: _evOpt(json['comparison_answer']),
      comparisonAnswerText: _evOpt(json['comparison_answer_text']),
    );
  }
}

class AdminEvaluationDetail {
  final AdminEvaluationItem evaluation;
  final AdminUserModel? student;
  final List<AdminEvaluationQuestionItem> questionItems;
  final int correctCount;
  final int totalQuestions;
  final int mcQuestionsCount;
  final int mcCorrectCount;
  final int likertQuestionsCount;
  final int likertEarnedPoints;
  final int likertMaxPoints;
  final double? comparisonScore;

  const AdminEvaluationDetail({
    required this.evaluation,
    this.student,
    this.questionItems = const [],
    this.correctCount = 0,
    this.totalQuestions = 0,
    this.mcQuestionsCount = 0,
    this.mcCorrectCount = 0,
    this.likertQuestionsCount = 0,
    this.likertEarnedPoints = 0,
    this.likertMaxPoints = 0,
    this.comparisonScore,
  });

  factory AdminEvaluationDetail.fromJson(Map<String, dynamic> json) {
    final evalMap = json['evaluation'] is Map
        ? Map<String, dynamic>.from(json['evaluation'] as Map)
        : json;
    final studentMap = json['student'] is Map
        ? Map<String, dynamic>.from(json['student'] as Map)
        : null;
    final rawItems = json['question_items'];
    final items = <AdminEvaluationQuestionItem>[];
    if (rawItems is List) {
      for (var i = 0; i < rawItems.length; i++) {
        final item = rawItems[i];
        if (item is Map) {
          items.add(
            AdminEvaluationQuestionItem.fromJson(
              Map<String, dynamic>.from(item),
              fallbackNumber: i + 1,
            ),
          );
        }
      }
    }

    return AdminEvaluationDetail(
      evaluation: AdminEvaluationItem.fromJson(evalMap),
      student: studentMap != null ? AdminUserModel.fromJson(studentMap) : null,
      questionItems: items,
      correctCount: _evInt(json['correct_count']),
      totalQuestions: _evInt(
        json['total_questions'],
        fallback: items.length,
      ),
      mcQuestionsCount: _evInt(json['mc_questions_count']),
      mcCorrectCount: _evInt(json['mc_correct_count']),
      likertQuestionsCount: _evInt(json['likert_questions_count']),
      likertEarnedPoints: _evInt(json['likert_earned_points']),
      likertMaxPoints: _evInt(json['likert_max_points']),
      comparisonScore: _evNullableDouble(json['comparison_score']),
    );
  }
}
