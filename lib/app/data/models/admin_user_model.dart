int _userInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int? _userNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double? _userNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

bool _userBool(dynamic value) =>
    value == true || value == 1 || value?.toString().toLowerCase() == 'true';

String? _userOptionalText(dynamic value) {
  final text = value?.toString().trim();
  return (text == null || text.isEmpty) ? null : text;
}

class AdminUserModel {
  final int id;
  final String name;
  final String? initials;
  final String email;
  final String? nim;
  final String role;
  final int? usia;
  final String? gender;
  final String? agama;
  final String? prodi;
  final String? fakultas;
  final String? pendidikanTerakhir;
  final int points;
  final bool isBiodataFilled;
  final bool pretestCompleted;
  final bool posttestCompleted;
  final double? pretestAvgScore;
  final int pretestModulesCount;
  final double? posttestScore;
  final double? nGainScore;

  const AdminUserModel({
    required this.id,
    required this.name,
    this.initials,
    required this.email,
    this.nim,
    required this.role,
    this.usia,
    this.gender,
    this.agama,
    this.prodi,
    this.fakultas,
    this.pendidikanTerakhir,
    this.points = 0,
    this.isBiodataFilled = false,
    this.pretestCompleted = false,
    this.posttestCompleted = false,
    this.pretestAvgScore,
    this.pretestModulesCount = 0,
    this.posttestScore,
    this.nGainScore,
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  String get displayInitials {
    if (initials != null && initials!.isNotEmpty) return initials!;
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      id: _userInt(json['id']),
      name: (json['name'] ?? '').toString().trim(),
      initials: _userOptionalText(json['initials']),
      email: (json['email'] ?? '').toString().trim(),
      nim: _userOptionalText(json['nim']),
      role: (json['role'] ?? 'mahasiswa').toString().trim().toLowerCase(),
      usia: _userNullableInt(json['usia']),
      gender: _userOptionalText(json['gender'])?.toUpperCase(),
      agama: _userOptionalText(json['agama']),
      prodi: _userOptionalText(json['prodi']),
      fakultas: _userOptionalText(json['fakultas']),
      pendidikanTerakhir: _userOptionalText(json['pendidikan_terakhir']),
      points: _userInt(json['points']),
      isBiodataFilled: _userBool(json['is_biodata_filled']),
      pretestCompleted: _userBool(json['pretest_completed']),
      posttestCompleted: _userBool(json['posttest_completed']),
      pretestAvgScore: _userNullableDouble(json['pretest_avg_score']),
      pretestModulesCount: _userInt(json['pretest_modules_count']),
      posttestScore: _userNullableDouble(json['posttest_score']),
      nGainScore: _userNullableDouble(json['n_gain_score']),
    );
  }
}

class AdminUserSummary {
  final int totalAllUsers;
  final int totalMahasiswaUsers;
  final int totalAdminUsers;

  const AdminUserSummary({
    this.totalAllUsers = 0,
    this.totalMahasiswaUsers = 0,
    this.totalAdminUsers = 0,
  });

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) {
    return AdminUserSummary(
      totalAllUsers: _userInt(json['total_all_users']),
      totalMahasiswaUsers: _userInt(json['total_mahasiswa_users']),
      totalAdminUsers: _userInt(json['total_admin_users']),
    );
  }
}
