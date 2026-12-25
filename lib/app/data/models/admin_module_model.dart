import 'module_model.dart';

int _modInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int? _modNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

String? _modOptText(dynamic value) {
  final t = value?.toString().trim();
  return (t == null || t.isEmpty) ? null : t;
}

class AdminTopicModel {
  final int id;
  final int? moduleId;
  final String topicCode;
  final String title;
  final int orderIndex;
  final String? pdfUrl;
  final String? pdfFilename;
  final int? pdfSizeBytes;
  final bool hasPdf;
  final TopicVideoModel? video;
  final TopicQuizModel? quiz;

  const AdminTopicModel({
    required this.id,
    this.moduleId,
    required this.topicCode,
    required this.title,
    this.orderIndex = 0,
    this.pdfUrl,
    this.pdfFilename,
    this.pdfSizeBytes,
    this.hasPdf = false,
    this.video,
    this.quiz,
  });

  bool get hasVideo => video != null && video!.hasSource;
  bool get hasQuiz =>
      quiz != null && (quiz!.questions.isNotEmpty || quiz!.totalQuestions > 0);

  String? get readablePdfSize {
    final size = pdfSizeBytes;
    if (size == null || size <= 0) return null;
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory AdminTopicModel.fromJson(Map<String, dynamic> json) {
    final pdfUrl = _modOptText(json['pdf_url'] ?? json['file_url']);
    final pdfFilename = _modOptText(
      json['pdf_filename'] ?? json['pdf_name'] ?? json['file_name'],
    );
    final video = TopicVideoModel.maybeFromJson(json['video'] ?? json);
    final rawQuiz = json['quiz'];
    final quiz = rawQuiz is Map
        ? TopicQuizModel.maybeFromResponse(Map<String, dynamic>.from(rawQuiz))
        : null;
    final hasPdf =
        json['has_pdf'] == true ||
        (pdfUrl != null && pdfUrl.isNotEmpty) ||
        (pdfFilename != null && pdfFilename.isNotEmpty);

    return AdminTopicModel(
      id: _modInt(json['id']),
      moduleId: _modNullableInt(json['module_id']),
      topicCode: (json['topic_code'] ?? '').toString().trim(),
      title: (json['title'] ?? '').toString().trim(),
      orderIndex: _modInt(json['order_index']),
      pdfUrl: pdfUrl,
      pdfFilename: pdfFilename,
      pdfSizeBytes: _modNullableInt(json['pdf_size_bytes'] ?? json['pdf_size']),
      hasPdf: hasPdf,
      video: video,
      quiz: quiz,
    );
  }
}

class AdminModuleModel {
  final int id;
  final int moduleNumber;
  final String title;
  final String? subtitle;
  final String? description;
  final String? estimatedTime;
  final String? bannerImage;
  final String? rawBannerImage;
  final String? bannerTheme;
  final List<AdminTopicModel> topics;

  const AdminModuleModel({
    required this.id,
    required this.moduleNumber,
    required this.title,
    this.subtitle,
    this.description,
    this.estimatedTime,
    this.bannerImage,
    this.rawBannerImage,
    this.bannerTheme,
    this.topics = const [],
  });

  int get pdfTopicsCount => topics.where((t) => t.hasPdf).length;
  int get quizCount => topics.where((t) => t.hasQuiz).length;
  int get videoCount => topics.where((t) => t.hasVideo).length;

  factory AdminModuleModel.fromJson(Map<String, dynamic> json) {
    final rawTopics = json['topics'];
    final parsedTopics = rawTopics is List
        ? rawTopics
              .whereType<Map>()
              .map(
                (e) => AdminTopicModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : const <AdminTopicModel>[];
    parsedTopics.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return AdminModuleModel(
      id: _modInt(json['id']),
      moduleNumber: _modInt(json['module_number'], fallback: 1),
      title: (json['title'] ?? '').toString().trim(),
      subtitle: _modOptText(json['subtitle']),
      description: _modOptText(json['description']),
      estimatedTime: _modOptText(json['estimated_time']),
      bannerImage: _modOptText(json['banner_image']),
      rawBannerImage: _modOptText(json['raw_banner_image']),
      bannerTheme: _modOptText(json['banner_theme']),
      topics: parsedTopics,
    );
  }
}

class AdminImportResult {
  final String message;
  final Map<String, dynamic> stats;

  const AdminImportResult({required this.message, this.stats = const {}});

  List<MapEntry<String, String>> get readableEntries {
    const labelMap = {
      'modules_created': 'Modul dibuat',
      'modules_updated': 'Modul diperbarui',
      'topics_created': 'Subbab dibuat',
      'topics_updated': 'Subbab diperbarui',
      'questions_created': 'Soal dibuat',
      'questions_updated': 'Soal diperbarui',
      'created': 'Dibuat',
      'updated': 'Diperbarui',
      'imported': 'Diimpor',
      'skipped': 'Dilewati',
      'total': 'Total diproses',
    };
    final out = <MapEntry<String, String>>[];
    stats.forEach((key, value) {
      if (value == null || value is Map || value is List) return;
      final label = labelMap[key] ?? key.replaceAll('_', ' ');
      out.add(MapEntry(label, value.toString()));
    });
    return out;
  }
}
