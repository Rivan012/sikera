import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../../core/utils/api_date_parser.dart';

String topicHtmlToPlainText(String? content) {
  final document = html.parseFragment(content ?? '');
  for (final element in document.querySelectorAll('script, style')) {
    element.remove();
  }
  for (final element in document.querySelectorAll('br')) {
    element.replaceWith(dom.Text('\n'));
  }
  for (final element in document.querySelectorAll('li')) {
    final siblings =
        element.parent?.children.where((e) => e.localName == 'li').toList() ??
        [];
    final marker = element.parent?.localName == 'ol'
        ? '${siblings.indexOf(element) + 1}. '
        : '- ';
    element.nodes.insert(0, dom.Text(marker));
  }
  for (final element in document.querySelectorAll(
    'p, div, section, h1, h2, h3, h4, h5, h6, ul, ol, li, blockquote, tr',
  )) {
    element.nodes.add(dom.Text('\n\n'));
  }
  for (final element in document.querySelectorAll('td, th')) {
    element.nodes.add(dom.Text(' '));
  }
  return (document.text ?? '')
      .replaceAll(RegExp(r'[^\S\n]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

class QuestionOption {
  final String label;
  final String text;

  QuestionOption({required this.label, required this.text});

  factory QuestionOption.fromJson(Map<String, dynamic> json) {
    return QuestionOption(
      label: json['label']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
    );
  }

  /// Parses multiple-choice options from list, map, or flat option_a..option_e fields.
  static List<QuestionOption> parseList(Map<String, dynamic> json) {
    final raw = json['options'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => QuestionOption.fromJson(Map<String, dynamic>.from(e)))
          .where((o) => o.label.trim().isNotEmpty)
          .toList();
    }
    if (raw is Map) {
      return raw.entries
          .map(
            (entry) => QuestionOption(
              label: entry.key.toString().trim().toUpperCase(),
              text: entry.value?.toString().trim() ?? '',
            ),
          )
          .where((o) => o.label.isNotEmpty)
          .toList();
    }

    const keys = [
      ('A', 'option_a'),
      ('B', 'option_b'),
      ('C', 'option_c'),
      ('D', 'option_d'),
      ('E', 'option_e'),
    ];
    final flat = <QuestionOption>[];
    for (final (label, key) in keys) {
      final value = json[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        flat.add(QuestionOption(label: label, text: value));
      }
    }
    return flat;
  }
}

class QuestionModel {
  final int id;
  final String questionText;
  final List<QuestionOption> options;

  QuestionModel({
    required this.id,
    required this.questionText,
    required this.options,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    List<QuestionOption> parsedOptions = [];
    if (json['options'] is List) {
      parsedOptions = (json['options'] as List)
          .map((e) => QuestionOption.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return QuestionModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      questionText: json['question_text']?.toString() ?? '',
      options: parsedOptions,
    );
  }
}

enum TopicQuizPosition {
  start,
  middle,
  end;

  String get apiValue => switch (this) {
    TopicQuizPosition.start => 'start',
    TopicQuizPosition.middle => 'middle',
    TopicQuizPosition.end => 'end',
  };

  String get label => switch (this) {
    TopicQuizPosition.start => 'Awal Materi',
    TopicQuizPosition.middle => 'Tengah Materi',
    TopicQuizPosition.end => 'Akhir Materi',
  };

  static TopicQuizPosition fromRaw(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'start' || 'awal' || 'top' || 'before' => TopicQuizPosition.start,
      'end' || 'akhir' || 'bottom' || 'after' => TopicQuizPosition.end,
      _ => TopicQuizPosition.middle,
    };
  }
}

class TopicQuizQuestionModel {
  final int id;
  final String questionText;
  final List<QuestionOption> options;
  final String? correctAnswer;
  final String? explanation;

  const TopicQuizQuestionModel({
    required this.id,
    required this.questionText,
    required this.options,
    this.correctAnswer,
    this.explanation,
  });

  factory TopicQuizQuestionModel.fromJson(Map<String, dynamic> json) {
    final rawCorrect =
        (json['correct_answer'] ??
                json['correct_option'] ??
                json['answer_key'])
            ?.toString()
            .trim()
            .toUpperCase();
    final rawExplanation = json['explanation']?.toString().trim();
    return TopicQuizQuestionModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      questionText: (json['question_text'] ?? json['question'] ?? '')
          .toString()
          .trim(),
      options: QuestionOption.parseList(json),
      correctAnswer: rawCorrect != null && rawCorrect.isNotEmpty
          ? rawCorrect
          : null,
      explanation: rawExplanation != null && rawExplanation.isNotEmpty
          ? rawExplanation
          : null,
    );
  }

  Map<String, dynamic> toAdminPayload() {
    final normalizedAnswer = correctAnswer?.trim().toUpperCase();
    final normalizedExplanation = explanation?.trim();
    return {
      if (id > 0) 'id': id,
      'question_text': questionText.trim(),
      'options': options
          .map(
            (o) => {
              'label': o.label.trim().toUpperCase(),
              'text': o.text.trim(),
            },
          )
          .toList(),
      if (normalizedAnswer != null && normalizedAnswer.isNotEmpty)
        'correct_answer': normalizedAnswer,
      if (normalizedExplanation != null && normalizedExplanation.isNotEmpty)
        'explanation': normalizedExplanation,
    };
  }
}

class TopicQuizModel {
  final int id;
  final TopicQuizPosition position;
  final int totalQuestions;
  final List<TopicQuizQuestionModel> questions;

  const TopicQuizModel({
    required this.id,
    required this.position,
    required this.totalQuestions,
    required this.questions,
  });

  factory TopicQuizModel.fromJson(Map<String, dynamic> json) {
    final source = json['quiz'] is Map
        ? Map<String, dynamic>.from(json['quiz'] as Map)
        : json;
    final rawQuestions = source['questions'];
    final parsedQuestions = rawQuestions is List
        ? rawQuestions
              .whereType<Map>()
              .map(
                (item) => TopicQuizQuestionModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <TopicQuizQuestionModel>[];
    final parsedTotal = source['total_questions'] is int
        ? source['total_questions'] as int
        : int.tryParse(source['total_questions']?.toString() ?? '');
    return TopicQuizModel(
      id: source['id'] is int
          ? source['id'] as int
          : int.tryParse(source['id']?.toString() ?? '') ?? 0,
      position: TopicQuizPosition.fromRaw(source['position']),
      totalQuestions: parsedTotal ?? parsedQuestions.length,
      questions: parsedQuestions,
    );
  }

  /// Unwraps `data.quiz` or direct quiz objects and returns null when empty.
  static TopicQuizModel? maybeFromResponse(dynamic data) {
    if (data is! Map) return null;
    final map = Map<String, dynamic>.from(data);
    final rawQuiz = map.containsKey('quiz') ? map['quiz'] : map;
    if (rawQuiz is! Map) return null;
    final quiz = TopicQuizModel.fromJson(Map<String, dynamic>.from(rawQuiz));
    if (quiz.questions.isEmpty && quiz.id <= 0) {
      return null;
    }
    return quiz;
  }

  Map<String, dynamic> toAdminPayload() {
    return {
      'position': position.apiValue,
      'questions': questions.map((q) => q.toAdminPayload()).toList(),
    };
  }
}

class TopicQuizQuestionResult {
  final int questionId;
  final String selectedAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final String? explanation;

  const TopicQuizQuestionResult({
    required this.questionId,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    this.explanation,
  });

  factory TopicQuizQuestionResult.fromJson(Map<String, dynamic> json) {
    final rawExplanation = json['explanation']?.toString().trim();
    return TopicQuizQuestionResult(
      questionId: json['question_id'] is int
          ? json['question_id'] as int
          : int.tryParse(json['question_id']?.toString() ?? '') ?? 0,
      selectedAnswer: (json['selected_answer'] ?? '')
          .toString()
          .trim()
          .toUpperCase(),
      correctAnswer: (json['correct_answer'] ?? '')
          .toString()
          .trim()
          .toUpperCase(),
      isCorrect: json['is_correct'] == true,
      explanation: rawExplanation != null && rawExplanation.isNotEmpty
          ? rawExplanation
          : null,
    );
  }
}

class TopicQuizAttemptResult {
  final int attemptId;
  final int correctAnswers;
  final int totalQuestions;
  final int score;
  final List<TopicQuizQuestionResult> results;

  const TopicQuizAttemptResult({
    required this.attemptId,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.score,
    required this.results,
  });

  factory TopicQuizAttemptResult.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'];
    final parsedResults = rawResults is List
        ? rawResults
              .whereType<Map>()
              .map(
                (item) => TopicQuizQuestionResult.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <TopicQuizQuestionResult>[];
    final parsedTotal = json['total_questions'] is int
        ? json['total_questions'] as int
        : int.tryParse(json['total_questions']?.toString() ?? '') ??
              parsedResults.length;
    final parsedCorrect = json['correct_answers'] is int
        ? json['correct_answers'] as int
        : int.tryParse(json['correct_answers']?.toString() ?? '') ??
              parsedResults.where((r) => r.isCorrect).length;
    final parsedScore = json['score'] is int
        ? json['score'] as int
        : int.tryParse(json['score']?.toString() ?? '') ??
              (parsedTotal > 0 ? ((parsedCorrect * 100) / parsedTotal).round() : 0);
    return TopicQuizAttemptResult(
      attemptId: json['attempt_id'] is int
          ? json['attempt_id'] as int
          : int.tryParse(json['attempt_id']?.toString() ?? '') ?? 0,
      correctAnswers: parsedCorrect,
      totalQuestions: parsedTotal,
      score: parsedScore,
      results: parsedResults,
    );
  }
}

enum LessonSection {
  pdf,
  video,
  quiz;

  String get shortLabel => switch (this) {
    LessonSection.pdf => 'PDF',
    LessonSection.video => 'Video',
    LessonSection.quiz => 'Kuis',
  };
}

class SubchapterGroup {
  final String key;
  final String code;
  final String title;
  final List<TopicModel> topics;

  const SubchapterGroup({
    required this.key,
    required this.code,
    required this.title,
    required this.topics,
  });

  TopicModel get primaryTopic => topics.first;

  List<int> get topicIds =>
      topics.map((t) => t.id).where((id) => id > 0).toList();

  bool get hasPdf => topics.any((t) => t.hasPdf || t.hasPdfSource);

  bool get hasReadingSection => topics.any(
    (t) =>
        t.hasPdf ||
        t.hasPdfSource ||
        t.hasReadingText ||
        (!t.hasVideo && !t.hasVideoSource && !t.hasQuiz),
  );

  bool get hasVideo => topics.any((t) => t.hasVideo || t.hasVideoSource);

  bool get hasQuiz =>
      topics.any((t) => t.hasQuiz || (t.quiz?.questions.isNotEmpty ?? false));

  int get totalQuizQuestions =>
      topics.fold<int>(0, (sum, t) => sum + (t.quiz?.questions.length ?? 0));

  bool get isCompleted =>
      topics.isNotEmpty && topics.every((t) => t.isCompleted);

  bool get isLocked => topics.isNotEmpty && topics.every((t) => t.isLocked);

  bool get isInProgress =>
      !isCompleted && topics.any((t) => t.isCompleted);

  List<LessonSection> get availableSections => [
    if (hasReadingSection) LessonSection.pdf,
    if (hasVideo) LessonSection.video,
    if (hasQuiz) LessonSection.quiz,
  ];
}

class UnifiedTopicQuizEntry {
  final int topicId;
  final String topicCode;
  final String topicTitle;
  final TopicQuizModel quiz;

  const UnifiedTopicQuizEntry({
    required this.topicId,
    required this.topicCode,
    required this.topicTitle,
    required this.quiz,
  });
}

class TopicModel {
  final int id;
  final String topicCode;
  final String title;
  final String? youtubeVideoId;
  final String? youtubeEmbedUrl;
  final String? materialDescription;
  final String? contentHtml;
  final String? pdfUrl;
  final TopicQuizModel? quiz;
  final bool isCompleted;
  final bool isLocked;
  final bool hasVideo;
  final bool hasPdf;
  final bool hasQuiz;

  bool get hasVideoSource =>
      (youtubeVideoId?.trim().isNotEmpty ?? false) ||
      (youtubeEmbedUrl?.trim().isNotEmpty ?? false);

  bool get hasPdfSource => pdfUrl?.trim().isNotEmpty ?? false;

  bool get hasReadingText => topicHtmlToPlainText(contentHtml).isNotEmpty;

  bool get hasMaterialDescription =>
      materialDescription?.trim().isNotEmpty ?? false;

  TopicModel({
    required this.id,
    required this.topicCode,
    required this.title,
    this.youtubeVideoId,
    this.youtubeEmbedUrl,
    this.materialDescription,
    this.contentHtml,
    this.pdfUrl,
    this.quiz,
    this.isCompleted = false,
    this.isLocked = false,
    this.hasVideo = false,
    bool? hasPdf,
    bool? hasQuiz,
  }) : hasPdf = hasPdf ?? (pdfUrl?.trim().isNotEmpty ?? false),
       hasQuiz = hasQuiz ?? (quiz != null && quiz.questions.isNotEmpty);

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    var content = json['content_html']?.toString();
    var pdf = json['pdf_url']?.toString().trim() ?? '';
    final file = json['file_url']?.toString().trim() ?? '';
    final fileType = json['mime_type'] ?? json['content_type'];
    if (pdf.isEmpty &&
        (_isPdfPath(file) || fileType == 'application/pdf' || fileType == 'pdf')) {
      pdf = file;
    }
    final body = content?.trim() ?? '';
    if (!body.contains(RegExp(r'\s')) && _isPdfPath(body)) {
      if (pdf.isEmpty) pdf = body;
      if (pdf == body) content = null;
    } else if (body.contains('<')) {
      final fragment = html.parseFragment(body);
      for (final element in fragment.querySelectorAll(
        'a[href], iframe[src], embed[src], object[data]',
      )) {
        final link = (element.attributes['href'] ??
                element.attributes['src'] ??
                element.attributes['data']!)
            .trim();
        if (link.isEmpty) continue;
        if (pdf.isEmpty &&
            (_isPdfPath(link) || element.attributes['type'] == 'application/pdf')) {
          pdf = link;
        }
        if (link == pdf) {
          element.remove();
          content = fragment.outerHtml;
        }
      }
    }
    final youtubeVideoId = _optionalText(json['youtube_video_id']);
    final youtubeEmbedUrl = _optionalText(json['youtube_embed_url']);
    final materialDescription = _parseMaterialDescription(
      json['material_description'] ??
          json['video_description'] ??
          json['description'],
    );
    final rawQuiz = json['quiz'];
    final parsedQuiz = rawQuiz is Map
        ? TopicQuizModel.fromJson(Map<String, dynamic>.from(rawQuiz))
        : null;
    final format = json['format']?.toString().trim().toLowerCase() ?? '';
    final resolvedQuiz =
        parsedQuiz != null && parsedQuiz.questions.isNotEmpty
            ? parsedQuiz
            : null;
    return TopicModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      topicCode: json['topic_code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      youtubeVideoId: youtubeVideoId,
      youtubeEmbedUrl: youtubeEmbedUrl,
      materialDescription: materialDescription,
      contentHtml: content,
      pdfUrl: pdf.isEmpty ? null : pdf,
      quiz: resolvedQuiz,
      isCompleted: json['is_completed'] == true,
      isLocked: json['is_locked'] == true,
      hasVideo:
          json['has_video'] == true ||
          youtubeVideoId != null ||
          youtubeEmbedUrl != null,
      hasPdf: json['has_pdf'] == true || pdf.isNotEmpty || format == 'pdf',
      hasQuiz: json['has_quiz'] == true || resolvedQuiz != null,
    );
  }

  static String? _optionalText(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _parseMaterialDescription(dynamic raw) {
    if (raw == null) return null;
    final text = raw.toString().replaceAll('\r\n', '\n').trim();
    if (text.isEmpty) return null;
    if (!RegExp(r'<[a-zA-Z/][^>]*>').hasMatch(text)) {
      return text;
    }
    final normalized = topicHtmlToPlainText(text);
    return normalized.isEmpty ? null : normalized;
  }

  static bool _isPdfPath(String value) =>
      !value.contains(RegExp(r'[<>\r\n]')) &&
      (Uri.tryParse(value)?.path.toLowerCase().endsWith('.pdf') ?? false);
}

class ModuleDetailModel {
  final int id;
  final int moduleNumber;
  final String title;
  final String? subtitle;
  final String? description;
  final String? bannerImage;
  final bool isLocked;
  final bool hasPretest;
  final bool allTopicsDone;
  final bool hasPosttest;
  final int? posttestScore;
  final double? nGain;
  final List<TopicModel> topics;

  List<SubchapterGroup> get subchapters => groupSubchapters(topics);

  /// Groups topics sharing the same normalized `topic_code` into one subchapter.
  /// Topics with empty codes stay isolated by ID so unrelated items never merge.
  static List<SubchapterGroup> groupSubchapters(List<TopicModel> rawTopics) {
    final grouped = <String, List<TopicModel>>{};
    final order = <String>[];
    for (final topic in rawTopics) {
      final normalizedCode = topic.topicCode.trim().toLowerCase();
      final key = normalizedCode.isNotEmpty
          ? normalizedCode
          : 'id:${topic.id}';
      final bucket = grouped.putIfAbsent(key, () {
        order.add(key);
        return <TopicModel>[];
      });
      bucket.add(topic);
    }

    return [
      for (final key in order)
        () {
          final items = grouped[key]!;
          final code = items
              .map((t) => t.topicCode.trim())
              .firstWhere((c) => c.isNotEmpty, orElse: () => '');
          final preferred = items.firstWhere(
            (t) =>
                (t.hasPdf || t.hasPdfSource || t.hasReadingText) &&
                t.title.trim().isNotEmpty,
            orElse: () => items.firstWhere(
              (t) => t.title.trim().isNotEmpty,
              orElse: () => items.first,
            ),
          );
          final title = preferred.title.trim().isNotEmpty
              ? preferred.title.trim()
              : (code.isNotEmpty ? 'Subbab $code' : 'Materi Pembelajaran');
          return SubchapterGroup(
            key: key,
            code: code,
            title: title,
            topics: items,
          );
        }(),
    ];
  }

  ModuleDetailModel({
    required this.id,
    required this.moduleNumber,
    required this.title,
    this.subtitle,
    this.description,
    this.bannerImage,
    this.isLocked = false,
    required this.hasPretest,
    this.allTopicsDone = false,
    required this.hasPosttest,
    this.posttestScore,
    this.nGain,
    this.topics = const [],
  });

  factory ModuleDetailModel.fromJson(Map<String, dynamic> json) {
    final mod = json['module'] is Map<String, dynamic>
        ? json['module'] as Map<String, dynamic>
        : json;

    List<TopicModel> parsedTopics = [];
    final rawTopics = json['topics'] ?? mod['topics'];
    if (rawTopics is List) {
      parsedTopics = rawTopics
          .map((e) => TopicModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final rawNGain = json['n_gain'] ?? mod['n_gain'];
    double? parsedNGain;
    if (rawNGain != null) {
      parsedNGain = rawNGain is num ? rawNGain.toDouble() : double.tryParse(rawNGain.toString());
    }

    final rawScore = json['posttest_score'] ?? mod['posttest_score'];
    int? parsedScore;
    if (rawScore != null) {
      parsedScore = rawScore is int ? rawScore : int.tryParse(rawScore.toString());
    }

    return ModuleDetailModel(
      id: mod['id'] is int ? mod['id'] : int.tryParse(mod['id'].toString()) ?? 0,
      moduleNumber: mod['module_number'] is int
          ? mod['module_number']
          : int.tryParse(mod['module_number']?.toString() ?? '1') ?? 1,
      title: mod['title']?.toString() ?? '',
      subtitle: mod['subtitle']?.toString(),
      description: mod['description']?.toString() ?? mod['subtitle']?.toString(),
      bannerImage: mod['banner_image']?.toString() ?? json['banner_image']?.toString(),
      isLocked: json['is_locked'] == true || mod['is_locked'] == true,
      hasPretest: json['has_pretest'] == true || mod['has_pretest'] == true,
      allTopicsDone: json['all_topics_done'] == true || mod['all_topics_done'] == true,
      hasPosttest: json['has_posttest'] == true || mod['has_posttest'] == true,
      posttestScore: parsedScore,
      nGain: parsedNGain,
      topics: parsedTopics,
    );
  }
}

enum PosttestAvailability {
  lockedIncompleteModules,
  waitingCooldown,
  available,
  completed,
}

class GlobalPosttestStatus {
  static const int requiredDelayDays = 3;

  final int totalModules;
  final int completedModules;
  final bool allModulesCompleted;
  final DateTime? allModulesCompletedAt;
  final DateTime? availableAt;
  final bool isUnlocked;
  final bool hasCompletedPosttest;
  final int? pretestScore;
  final int? posttestScore;
  final double? nGainScore;
  final String? effectivenessCategory;
  final int delayDays;
  final Duration? _delayDurationOverride;
  final Duration? serverRemaining;
  final String? remainingLabel;
  final DateTime? serverTime;
  final DateTime? syncedAt;
  final bool isFromServer;
  final bool hasExplicitUnlockFlag;

  const GlobalPosttestStatus({
    this.totalModules = 0,
    this.completedModules = 0,
    this.allModulesCompleted = false,
    this.allModulesCompletedAt,
    this.availableAt,
    this.isUnlocked = false,
    this.hasCompletedPosttest = false,
    this.pretestScore,
    this.posttestScore,
    this.nGainScore,
    this.effectivenessCategory,
    this.delayDays = requiredDelayDays,
    Duration? delayDuration,
    this.serverRemaining,
    this.remainingLabel,
    this.serverTime,
    this.syncedAt,
    this.isFromServer = false,
    this.hasExplicitUnlockFlag = false,
  }) : _delayDurationOverride = delayDuration;

  Duration get delayDuration {
    if (_delayDurationOverride != null) return _delayDurationOverride;
    if (availableAt != null &&
        allModulesCompletedAt != null &&
        !availableAt!.isBefore(allModulesCompletedAt!)) {
      return availableAt!.difference(allModulesCompletedAt!);
    }
    return Duration(days: delayDays < 0 ? 0 : delayDays);
  }

  /// Offset between the API clock and the device clock at sync time so countdowns
  /// and unlock checks stay aligned even if the device clock drifts.
  Duration get clockOffset {
    if (serverTime == null || syncedAt == null) return Duration.zero;
    return serverTime!.difference(syncedAt!);
  }

  DateTime serverNow(DateTime deviceNow) => deviceNow.add(clockOffset);

  DateTime? get effectiveAvailableAt {
    if (availableAt != null) return availableAt;
    if (allModulesCompletedAt != null) {
      return allModulesCompletedAt!.add(delayDuration);
    }
    if (serverRemaining != null) {
      final anchor = serverTime ?? syncedAt;
      if (anchor != null) return anchor.add(serverRemaining!);
    }
    return null;
  }

  /// Target waktu buka Post-Test pada jam perangkat lokal agar jadwal
  /// notifikasi OS tetap akurat meski jam perangkat berbeda dari jam server.
  DateTime? targetDeviceUnlockAt(DateTime deviceNow) {
    if (!allModulesCompleted ||
        hasCompletedPosttest ||
        isUnlocked ||
        isWaitingServerUnlock) {
      return null;
    }
    if (serverRemaining != null && serverRemaining! > Duration.zero) {
      if (syncedAt != null) {
        final target = syncedAt!.add(serverRemaining!).toLocal();
        return target.isAfter(deviceNow) ? target : null;
      }
      if (effectiveAvailableAt == null) {
        final target = deviceNow.add(serverRemaining!).toLocal();
        return target.isAfter(deviceNow) ? target : null;
      }
    }
    final unlockAt = effectiveAvailableAt;
    if (unlockAt == null) return null;
    final target = unlockAt.subtract(clockOffset).toLocal();
    return target.isAfter(deviceNow) ? target : null;
  }

  /// Waktu buka Post-Test lokal yang ditampilkan ke pengguna pada kartu dan
  /// isi notifikasi, selaras dengan jadwal hitung mundur yang sedang aktif.
  DateTime? displayUnlockAt(DateTime deviceNow) {
    final target = targetDeviceUnlockAt(deviceNow);
    if (target == null) return null;
    return (effectiveAvailableAt ?? target).toLocal();
  }

  bool get hasKnownSchedule =>
      isUnlocked ||
      hasCompletedPosttest ||
      effectiveAvailableAt != null ||
      serverRemaining != null ||
      (remainingLabel?.trim().isNotEmpty ?? false);

  bool get isWaitingServerUnlock =>
      allModulesCompleted &&
      !hasCompletedPosttest &&
      !isUnlocked &&
      isFromServer &&
      hasExplicitUnlockFlag &&
      effectiveAvailableAt != null &&
      serverTime != null &&
      !serverTime!.isBefore(effectiveAvailableAt!) &&
      (serverRemaining == null || serverRemaining! <= Duration.zero);

  PosttestAvailability availabilityAt(DateTime now) {
    if (hasCompletedPosttest) return PosttestAvailability.completed;
    if (!allModulesCompleted) {
      return PosttestAvailability.lockedIncompleteModules;
    }
    if (isUnlocked) return PosttestAvailability.available;

    if (isFromServer && hasExplicitUnlockFlag) {
      if (serverRemaining != null &&
          serverRemaining! > Duration.zero &&
          syncedAt != null) {
        final elapsed = now.difference(syncedAt!);
        if (elapsed < serverRemaining!) {
          return PosttestAvailability.waitingCooldown;
        }
        return PosttestAvailability.available;
      }
      if (isWaitingServerUnlock) {
        return PosttestAvailability.waitingCooldown;
      }
      if (serverRemaining != null &&
          serverRemaining! <= Duration.zero &&
          effectiveAvailableAt == null) {
        return PosttestAvailability.waitingCooldown;
      }
    }

    final unlockAt = effectiveAvailableAt;
    if (unlockAt != null && !serverNow(now).isBefore(unlockAt)) {
      return PosttestAvailability.available;
    }
    return PosttestAvailability.waitingCooldown;
  }

  Duration remainingDuration(DateTime now) {
    if (hasCompletedPosttest || isUnlocked) return Duration.zero;
    if (serverRemaining != null &&
        (serverRemaining! > Duration.zero || effectiveAvailableAt == null)) {
      if (syncedAt == null) return serverRemaining!;
      final elapsed = now.difference(syncedAt!);
      final safeElapsed = elapsed.isNegative ? Duration.zero : elapsed;
      final left = serverRemaining! - safeElapsed;
      return left.isNegative ? Duration.zero : left;
    }
    final unlockAt = effectiveAvailableAt;
    if (unlockAt == null) return delayDuration;
    final diff = unlockAt.difference(serverNow(now));
    return diff.isNegative ? Duration.zero : diff;
  }

  String formatRemaining(DateTime now) {
    final diff = remainingDuration(now);
    if (diff <= Duration.zero) return 'Siap dikerjakan';
    final days = diff.inDays;
    final hours = diff.inHours.remainder(24);
    final minutes = diff.inMinutes.remainder(60);
    final seconds = diff.inSeconds.remainder(60);
    if (days > 0) {
      return hours > 0 ? '$days hari $hours jam lagi' : '$days hari lagi';
    }
    if (hours > 0) {
      return minutes > 0 ? '$hours jam $minutes menit lagi' : '$hours jam lagi';
    }
    if (minutes > 0) {
      return seconds > 0
          ? '$minutes menit $seconds detik lagi'
          : '$minutes menit lagi';
    }
    if (seconds > 0) return '$seconds detik lagi';
    return 'Kurang dari 1 detik lagi';
  }

  String formatDelayLabel({bool titleCase = false}) =>
      formatDurationLabel(delayDuration, titleCase: titleCase);

  static String formatDurationLabel(
    Duration duration, {
    bool titleCase = false,
  }) {
    if (duration <= Duration.zero) return '';
    String unit(String lower, String upper) => titleCase ? upper : lower;
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    if (days > 0) {
      return hours > 0
          ? '$days ${unit('hari', 'Hari')} $hours ${unit('jam', 'Jam')}'
          : '$days ${unit('hari', 'Hari')}';
    }
    if (hours > 0) {
      return minutes > 0
          ? '$hours ${unit('jam', 'Jam')} $minutes ${unit('menit', 'Menit')}'
          : '$hours ${unit('jam', 'Jam')}';
    }
    if (minutes > 0) {
      return seconds > 0
          ? '$minutes ${unit('menit', 'Menit')} $seconds ${unit('detik', 'Detik')}'
          : '$minutes ${unit('menit', 'Menit')}';
    }
    return '$seconds ${unit('detik', 'Detik')}';
  }

  GlobalPosttestStatus withSyncContext({
    DateTime? serverTime,
    DateTime? syncedAt,
  }) {
    final resolvedServerTime = serverTime ?? this.serverTime;
    final resolvedSyncedAt = syncedAt ?? this.syncedAt;
    var resolvedAvailableAt = availableAt;
    if (resolvedAvailableAt == null && serverRemaining != null) {
      final anchor = resolvedServerTime ?? resolvedSyncedAt;
      if (anchor != null) {
        resolvedAvailableAt = anchor.add(serverRemaining!);
      }
    }
    return copyWith(
      availableAt: resolvedAvailableAt,
      serverTime: resolvedServerTime,
      syncedAt: resolvedSyncedAt,
      isFromServer: true,
    );
  }

  GlobalPosttestStatus copyWith({
    int? totalModules,
    int? completedModules,
    bool? allModulesCompleted,
    DateTime? allModulesCompletedAt,
    DateTime? availableAt,
    bool? isUnlocked,
    bool? hasCompletedPosttest,
    int? pretestScore,
    int? posttestScore,
    double? nGainScore,
    String? effectivenessCategory,
    int? delayDays,
    Duration? delayDuration,
    Duration? serverRemaining,
    String? remainingLabel,
    DateTime? serverTime,
    DateTime? syncedAt,
    bool? isFromServer,
    bool? hasExplicitUnlockFlag,
  }) {
    return GlobalPosttestStatus(
      totalModules: totalModules ?? this.totalModules,
      completedModules: completedModules ?? this.completedModules,
      allModulesCompleted: allModulesCompleted ?? this.allModulesCompleted,
      allModulesCompletedAt:
          allModulesCompletedAt ?? this.allModulesCompletedAt,
      availableAt: availableAt ?? this.availableAt,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      hasCompletedPosttest: hasCompletedPosttest ?? this.hasCompletedPosttest,
      pretestScore: pretestScore ?? this.pretestScore,
      posttestScore: posttestScore ?? this.posttestScore,
      nGainScore: nGainScore ?? this.nGainScore,
      effectivenessCategory:
          effectivenessCategory ?? this.effectivenessCategory,
      delayDays: delayDays ?? this.delayDays,
      delayDuration: delayDuration ?? _delayDurationOverride,
      serverRemaining: serverRemaining ?? this.serverRemaining,
      remainingLabel: remainingLabel ?? this.remainingLabel,
      serverTime: serverTime ?? this.serverTime,
      syncedAt: syncedAt ?? this.syncedAt,
      isFromServer: isFromServer ?? this.isFromServer,
      hasExplicitUnlockFlag:
          hasExplicitUnlockFlag ?? this.hasExplicitUnlockFlag,
    );
  }

  static DateTime? parseDate(dynamic value) => parseApiDateTime(value);

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static Duration? parseDelayDuration(Map<String, dynamic> json) {
    final days = _parseInt(json['unlock_delay_days'] ?? json['delay_days']);
    final hours = _parseInt(json['unlock_delay_hours'] ?? json['delay_hours']);
    final minutes = _parseInt(
      json['unlock_delay_minutes'] ?? json['delay_minutes'],
    );
    final seconds = _parseInt(
      json['unlock_delay_seconds'] ?? json['delay_seconds'],
    );

    if (days != null && days > 0) {
      final extraHours = (hours != null && hours > 0 && hours < 24) ? hours : 0;
      return Duration(days: days, hours: extraHours);
    }
    if (hours != null && hours > 0) {
      final extraMinutes =
          (minutes != null && minutes > 0 && minutes < 60) ? minutes : 0;
      return Duration(hours: hours, minutes: extraMinutes);
    }
    if (minutes != null && minutes > 0) {
      final extraSeconds =
          (seconds != null && seconds > 0 && seconds < 60) ? seconds : 0;
      return Duration(minutes: minutes, seconds: extraSeconds);
    }
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds);
    }
    if (days == 0 || hours == 0 || minutes == 0 || seconds == 0) {
      return Duration.zero;
    }
    return null;
  }

  static Duration? _parseRemainingDuration(Map<String, dynamic> json) {
    final rawObj = json['remaining'];
    if (rawObj is Map<String, dynamic>) {
      final totalSeconds = _parseInt(
        rawObj['total_seconds'] ?? rawObj['seconds'],
      );
      if (totalSeconds != null) {
        return Duration(seconds: totalSeconds < 0 ? 0 : totalSeconds);
      }
      final d = _parseInt(rawObj['days']) ?? 0;
      final h = _parseInt(rawObj['hours']) ?? 0;
      final m = _parseInt(rawObj['minutes']) ?? 0;
      final s = _parseInt(rawObj['seconds']) ?? 0;
      if (d > 0 || h > 0 || m > 0 || s > 0) {
        return Duration(days: d, hours: h, minutes: m, seconds: s);
      }
    }

    final sec = _parseInt(
      json['remaining_seconds'] ??
          json['seconds_remaining'] ??
          json['remaining_time_seconds'] ??
          json['wait_seconds'] ??
          json['cooldown_seconds'] ??
          (rawObj is num || rawObj is String ? rawObj : null),
    );
    if (sec != null) return Duration(seconds: sec < 0 ? 0 : sec);

    final min = _parseInt(
      json['remaining_minutes'] ?? json['minutes_remaining'],
    );
    if (min != null) return Duration(minutes: min < 0 ? 0 : min);

    final hrs = _parseInt(json['remaining_hours'] ?? json['hours_remaining']);
    if (hrs != null) return Duration(hours: hrs < 0 ? 0 : hrs);

    final days = _parseInt(json['remaining_days'] ?? json['days_remaining']);
    if (days != null) return Duration(days: days < 0 ? 0 : days);

    return null;
  }

  factory GlobalPosttestStatus.fromJson(
    Map<String, dynamic> json, {
    DateTime? serverTime,
    DateTime? syncedAt,
  }) {
    final nestedGate =
        json['posttest_gate'] ?? json['posttest'] ?? json['posttest_status'];
    final Map<String, dynamic> source =
        nestedGate is Map<String, dynamic> ? nestedGate : json;

    final completedAt = parseDate(
      source['all_modules_completed_at'] ??
          source['completed_at'] ??
          source['modules_completed_at'],
    );
    var availableAt = parseDate(
      source['posttest_available_at'] ??
          source['available_at'] ??
          source['unlock_at'] ??
          source['unlocked_at'] ??
          source['can_access_at'],
    );
    final payloadServerTime =
        parseDate(
          source['server_time'] ??
              source['current_time'] ??
              source['server_now'] ??
              source['now'] ??
              source['timestamp'] ??
              json['server_time'] ??
              json['current_time'] ??
              json['server_now'] ??
              json['now'] ??
              json['timestamp'],
        ) ??
        serverTime;
    final remainingFromServer = _parseRemainingDuration(source);
    if (availableAt == null && remainingFromServer != null) {
      final anchor = payloadServerTime ?? syncedAt;
      if (anchor != null) {
        availableAt = anchor.add(remainingFromServer);
      }
    }

    final rawState = source['state']?.toString().trim().toLowerCase() ?? '';
    final total = _parseInt(source['total_modules']) ?? 0;
    final completed = _parseInt(source['completed_modules']) ?? 0;
    final allCompleted = source['all_modules_completed'] is bool
        ? source['all_modules_completed'] as bool
        : (rawState == 'ready' ||
              rawState == 'available' ||
              rawState == 'unlocked' ||
              rawState == 'waiting' ||
              rawState == 'cooldown' ||
              rawState == 'completed' ||
              (total > 0 && completed >= total));
    final hasExplicitUnlock =
        source.containsKey('is_posttest_unlocked') ||
        source.containsKey('is_unlocked') ||
        source.containsKey('can_take_posttest') ||
        rawState.isNotEmpty;
    final unlocked =
        source['is_posttest_unlocked'] == true ||
        source['is_unlocked'] == true ||
        source['can_take_posttest'] == true ||
        rawState == 'ready' ||
        rawState == 'available' ||
        rawState == 'unlocked' ||
        rawState == 'open';
    final done =
        source['has_completed_posttest'] == true ||
        source['has_posttest'] == true ||
        source['is_completed'] == true ||
        rawState == 'completed' ||
        rawState == 'done' ||
        rawState == 'finished';

    final explicitDelayDays = _parseInt(
      source['unlock_delay_days'] ?? source['delay_days'],
    );
    final parsedDelayDuration = parseDelayDuration(source);
    final Duration resolvedDelayDuration;
    if (availableAt != null &&
        completedAt != null &&
        !availableAt.isBefore(completedAt)) {
      resolvedDelayDuration = availableAt.difference(completedAt);
    } else {
      resolvedDelayDuration =
          parsedDelayDuration ?? const Duration(days: requiredDelayDays);
    }

    final rawRemainingLabel =
        (source['remaining_text'] ??
                source['remaining_label'] ??
                source['wait_message'])
            ?.toString()
            .trim();

    final rawLatest = source['latest_posttest'] ?? json['latest_posttest'];
    final latest = rawLatest is Map<String, dynamic> ? rawLatest : null;

    return GlobalPosttestStatus(
      totalModules: total,
      completedModules: completed,
      allModulesCompleted: allCompleted,
      allModulesCompletedAt: completedAt,
      availableAt: availableAt,
      isUnlocked: unlocked,
      hasCompletedPosttest: done,
      pretestScore: _parseInt(
        latest?['pretest_score'] ??
            source['pretest_score'] ??
            source['pretest_average_score'] ??
            json['pretest_average_score'],
      ),
      posttestScore: _parseInt(
        latest?['posttest_score'] ??
            latest?['score'] ??
            source['posttest_score'] ??
            source['score'],
      ),
      nGainScore: _parseDouble(
        latest?['n_gain_score'] ??
            latest?['n_gain'] ??
            source['n_gain_score'] ??
            source['n_gain'],
      ),
      effectivenessCategory:
          (latest?['effectiveness_category'] ??
                  source['effectiveness_category'])
              ?.toString(),
      delayDays: explicitDelayDays ?? resolvedDelayDuration.inDays,
      delayDuration: resolvedDelayDuration,
      serverRemaining: remainingFromServer,
      remainingLabel:
          rawRemainingLabel != null && rawRemainingLabel.isNotEmpty
          ? rawRemainingLabel
          : null,
      serverTime: payloadServerTime,
      syncedAt: syncedAt,
      isFromServer: true,
      hasExplicitUnlockFlag: hasExplicitUnlock,
    );
  }
}
