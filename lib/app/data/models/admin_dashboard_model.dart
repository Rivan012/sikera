int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double _asDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

double? _asNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

class AdminModuleScoreStat {
  final String modul;
  final double pre;
  final double post;

  const AdminModuleScoreStat({
    required this.modul,
    required this.pre,
    required this.post,
  });

  factory AdminModuleScoreStat.fromJson(Map<String, dynamic> json) {
    return AdminModuleScoreStat(
      modul: (json['modul'] ?? json['module'] ?? json['title'] ?? '')
          .toString()
          .trim(),
      pre: _asDouble(json['pre'] ?? json['pre_score']),
      post: _asDouble(json['post'] ?? json['post_score']),
    );
  }
}

class AdminFakultasStat {
  final String fakultas;
  final int total;

  const AdminFakultasStat({required this.fakultas, required this.total});

  factory AdminFakultasStat.fromJson(Map<String, dynamic> json) {
    final label = (json['fakultas'] ?? json['name'] ?? '').toString().trim();
    return AdminFakultasStat(
      fakultas: label.isEmpty ? 'Belum Diisi' : label,
      total: _asInt(json['total'] ?? json['count']),
    );
  }
}

class AdminRecentEvaluation {
  final int id;
  final String type;
  final int? moduleNumber;
  final double totalScore;
  final double? preScore;
  final double? postScore;
  final double? nGainScore;
  final double? pairedNGain;
  final String? submittedAt;
  final String? submittedAtLabel;
  final String userName;
  final String? userNim;

  const AdminRecentEvaluation({
    required this.id,
    required this.type,
    this.moduleNumber,
    required this.totalScore,
    this.preScore,
    this.postScore,
    this.nGainScore,
    this.pairedNGain,
    this.submittedAt,
    this.submittedAtLabel,
    required this.userName,
    this.userNim,
  });

  bool get isPostTest => type.toLowerCase().contains('post');
  String get typeLabel => isPostTest ? 'Post-Test' : 'Pre-Test';
  double? get effectiveNGain => pairedNGain ?? nGainScore;

  factory AdminRecentEvaluation.fromJson(Map<String, dynamic> json) {
    return AdminRecentEvaluation(
      id: _asInt(json['id']),
      type: json['type']?.toString() ?? 'pre_test',
      moduleNumber: _asNullableInt(json['module_number']),
      totalScore: _asDouble(json['total_score']),
      preScore: _asNullableDouble(json['pre_score']),
      postScore: _asNullableDouble(json['post_score']),
      nGainScore: _asNullableDouble(json['n_gain_score']),
      pairedNGain: _asNullableDouble(json['paired_n_gain']),
      submittedAt: json['submitted_at']?.toString(),
      submittedAtLabel: json['submitted_at_label']?.toString(),
      userName: (json['user_name'] ?? 'Mahasiswa').toString().trim(),
      userNim: json['user_nim']?.toString().trim(),
    );
  }
}

class AdminDashboardModel {
  final int totalMahasiswa;
  final int pretestDone;
  final int posttestDone;
  final double participationRate;
  final double avgNGain;
  final String nGainCategory;
  final double avgPreScore;
  final double avgPostScore;
  final List<AdminModuleScoreStat> scoresByModule;
  final List<AdminFakultasStat> fakultasStats;
  final List<AdminRecentEvaluation> recentEvaluations;
  final int totalPretestQuestions;
  final int totalPosttestQuestions;
  final int totalPeriodLogs;
  final int totalDailyActivities;

  const AdminDashboardModel({
    required this.totalMahasiswa,
    required this.pretestDone,
    required this.posttestDone,
    required this.participationRate,
    required this.avgNGain,
    required this.nGainCategory,
    required this.avgPreScore,
    required this.avgPostScore,
    this.scoresByModule = const [],
    this.fakultasStats = const [],
    this.recentEvaluations = const [],
    this.totalPretestQuestions = 0,
    this.totalPosttestQuestions = 0,
    this.totalPeriodLogs = 0,
    this.totalDailyActivities = 0,
  });

  factory AdminDashboardModel.fromJson(Map<String, dynamic> json) {
    final scoresRaw = json['scores_by_module'];
    final fakultasRaw = json['fakultas_stats'];
    final recentRaw = json['recent_evaluations'];

    return AdminDashboardModel(
      totalMahasiswa: _asInt(json['total_mahasiswa']),
      pretestDone: _asInt(json['pretest_done']),
      posttestDone: _asInt(json['posttest_done']),
      participationRate: _asDouble(json['participation_rate']),
      avgNGain: _asDouble(json['avg_n_gain']),
      nGainCategory: (json['n_gain_category'] ?? '-').toString().trim(),
      avgPreScore: _asDouble(json['avg_pre_score']),
      avgPostScore: _asDouble(json['avg_post_score']),
      scoresByModule: scoresRaw is List
          ? scoresRaw
                .whereType<Map>()
                .map(
                  (e) => AdminModuleScoreStat.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      fakultasStats: fakultasRaw is List
          ? fakultasRaw
                .whereType<Map>()
                .map(
                  (e) => AdminFakultasStat.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      recentEvaluations: recentRaw is List
          ? recentRaw
                .whereType<Map>()
                .map(
                  (e) => AdminRecentEvaluation.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      totalPretestQuestions: _asInt(json['total_pretest_questions']),
      totalPosttestQuestions: _asInt(json['total_posttest_questions']),
      totalPeriodLogs: _asInt(json['total_period_logs']),
      totalDailyActivities: _asInt(json['total_daily_activities']),
    );
  }
}
