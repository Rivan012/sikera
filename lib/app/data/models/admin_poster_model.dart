int _posterInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

String? _posterOpt(dynamic value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class AdminPosterModel {
  final int id;
  final String title;
  final String category;
  final String caption;
  final String shareText;
  final String? imageUrl;
  final int downloadCount;
  final int shareCount;
  final String? createdAt;
  final String? updatedAt;

  const AdminPosterModel({
    required this.id,
    required this.title,
    required this.category,
    required this.caption,
    this.shareText = 'Edukasi SIKERA UNIB',
    this.imageUrl,
    this.downloadCount = 0,
    this.shareCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory AdminPosterModel.fromJson(Map<String, dynamic> json) {
    return AdminPosterModel(
      id: _posterInt(json['id']),
      title: (json['title'] ?? '').toString().trim(),
      category: (json['category'] ?? 'Umum').toString().trim(),
      caption: (json['caption'] ?? json['description'] ?? '').toString().trim(),
      shareText:
          _posterOpt(json['share_text']) ?? 'Edukasi SIKERA UNIB',
      imageUrl: _posterOpt(
        json['image_url'] ?? json['image_path'] ?? json['image'],
      ),
      downloadCount: _posterInt(json['download_count']),
      shareCount: _posterInt(json['share_count']),
      createdAt: _posterOpt(json['created_at']),
      updatedAt: _posterOpt(json['updated_at']),
    );
  }
}
