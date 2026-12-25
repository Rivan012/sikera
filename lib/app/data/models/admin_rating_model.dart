int _rtInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

double _rtDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString().trim() ?? '') ?? 0;
}

String? _rtOpt(dynamic value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class AdminRatingUser {
  final int id;
  final String name;
  final String? initials;
  final String? email;
  final String? nim;
  final String? prodi;
  final String? fakultas;
  final String? role;

  const AdminRatingUser({
    required this.id,
    required this.name,
    this.initials,
    this.email,
    this.nim,
    this.prodi,
    this.fakultas,
    this.role,
  });

  factory AdminRatingUser.fromJson(Map<String, dynamic> json) {
    return AdminRatingUser(
      id: _rtInt(json['id']),
      name: (json['name'] ?? 'Pengguna').toString().trim(),
      initials: _rtOpt(json['initials']),
      email: _rtOpt(json['email']),
      nim: _rtOpt(json['nim']),
      prodi: _rtOpt(json['prodi']),
      fakultas: _rtOpt(json['fakultas']),
      role: _rtOpt(json['role']),
    );
  }
}

class AdminRatingModel {
  final int id;
  final int userId;
  final int rating;
  final String? createdAt;
  final String? updatedAt;
  final String? updatedAtLabel;
  final AdminRatingUser? user;

  const AdminRatingModel({
    required this.id,
    required this.userId,
    required this.rating,
    this.createdAt,
    this.updatedAt,
    this.updatedAtLabel,
    this.user,
  });

  factory AdminRatingModel.fromJson(Map<String, dynamic> json) {
    final userRaw = json['user'];
    return AdminRatingModel(
      id: _rtInt(json['id']),
      userId: _rtInt(json['user_id']),
      rating: _rtInt(json['rating']).clamp(1, 5),
      createdAt: _rtOpt(json['created_at']),
      updatedAt: _rtOpt(json['updated_at']),
      updatedAtLabel: _rtOpt(json['updated_at_label']),
      user: userRaw is Map
          ? AdminRatingUser.fromJson(Map<String, dynamic>.from(userRaw))
          : null,
    );
  }
}

class AdminRatingDistribution {
  final int rating;
  final int count;
  final double percentage;

  const AdminRatingDistribution({
    required this.rating,
    required this.count,
    required this.percentage,
  });

  factory AdminRatingDistribution.fromJson(Map<String, dynamic> json) {
    return AdminRatingDistribution(
      rating: _rtInt(json['rating']),
      count: _rtInt(json['count']),
      percentage: _rtDouble(json['percentage']),
    );
  }
}

class AdminRatingSummary {
  final int totalRatings;
  final double averageRating;
  final List<AdminRatingDistribution> distribution;

  const AdminRatingSummary({
    this.totalRatings = 0,
    this.averageRating = 0,
    this.distribution = const [],
  });

  factory AdminRatingSummary.fromJson(Map<String, dynamic> json) {
    final distRaw = json['distribution'];
    return AdminRatingSummary(
      totalRatings: _rtInt(json['total_ratings']),
      averageRating: _rtDouble(json['average_rating']),
      distribution: distRaw is List
          ? distRaw
                .whereType<Map>()
                .map(
                  (e) => AdminRatingDistribution.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
    );
  }
}
