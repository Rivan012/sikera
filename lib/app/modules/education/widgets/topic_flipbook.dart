import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdfrx/pdfrx.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';
import '../../../data/models/module_model.dart';
import 'pdf_zoom_viewer.dart';
import 'topic_quiz_page_view.dart';
import 'topic_video_player.dart';

List<String> topicBookPages(String? content) {
  var remaining = topicHtmlToPlainText(content);
  final pages = <String>[];
  // Keep page boundaries stable on rotation; enlarged text can scroll per page.
  const pageLength = 850;
  while (remaining.length > pageLength) {
    var end = remaining.lastIndexOf('\n\n', pageLength);
    if (end < pageLength ~/ 2) {
      end = remaining.lastIndexOf(RegExp(r'\s'), pageLength);
    }
    if (end <= 0) end = remaining.indexOf(RegExp(r'\s'), pageLength);
    if (end < 0) break;
    pages.add(remaining.substring(0, end).trim());
    remaining = remaining.substring(end).trimLeft();
  }
  if (remaining.isNotEmpty) pages.add(remaining);
  return pages;
}

class TopicFlipbook extends StatelessWidget {
  final TopicModel topic;
  final List<TopicModel>? topics;
  final String? moduleTitle;
  final LessonSection? initialSection;
  final VoidCallback onFinished;
  final TopicQuizModel? quiz;
  final List<UnifiedTopicQuizEntry>? quizzes;
  final Map<String, String> quizAnswers;
  final TopicQuizAttemptResult? quizResult;
  final bool isSubmittingQuiz;
  final String? quizSubmitError;
  final void Function(String questionId, String answer)? onSelectQuizAnswer;
  final VoidCallback? onSubmitQuiz;
  final VoidCallback? onRetryQuiz;
  final Map<int, Map<String, String>>? quizAnswersByTopic;
  final Map<int, TopicQuizAttemptResult>? quizResultsByTopic;
  final Set<int>? submittingQuizTopicIds;
  final Map<int, String>? quizSubmitErrorsByTopic;
  final void Function(int topicId, String questionId, String answer)?
  onSelectQuizAnswerForTopic;
  final void Function(int topicId)? onSubmitQuizForTopic;
  final void Function(int topicId)? onRetryQuizForTopic;

  const TopicFlipbook({
    super.key,
    required this.topic,
    this.topics,
    this.moduleTitle,
    this.initialSection,
    required this.onFinished,
    this.quiz,
    this.quizzes,
    this.quizAnswers = const {},
    this.quizResult,
    this.isSubmittingQuiz = false,
    this.quizSubmitError,
    this.onSelectQuizAnswer,
    this.onSubmitQuiz,
    this.onRetryQuiz,
    this.quizAnswersByTopic,
    this.quizResultsByTopic,
    this.submittingQuizTopicIds,
    this.quizSubmitErrorsByTopic,
    this.onSelectQuizAnswerForTopic,
    this.onSubmitQuizForTopic,
    this.onRetryQuizForTopic,
  });

  List<TopicModel> get _effectiveTopics =>
      (topics != null && topics!.isNotEmpty) ? topics! : [topic];

  List<UnifiedTopicQuizEntry> get _effectiveQuizzes {
    if (quizzes != null) {
      return quizzes!
          .where((entry) => entry.quiz.questions.isNotEmpty)
          .toList();
    }
    final singleQuiz = quiz ?? topic.quiz;
    if (singleQuiz != null && singleQuiz.questions.isNotEmpty) {
      return [
        UnifiedTopicQuizEntry(
          topicId: topic.id,
          topicCode: topic.topicCode,
          topicTitle: topic.title,
          quiz: singleQuiz,
        ),
      ];
    }
    final collected = <UnifiedTopicQuizEntry>[];
    for (final item in _effectiveTopics) {
      if (item.quiz != null && item.quiz!.questions.isNotEmpty) {
        collected.add(
          UnifiedTopicQuizEntry(
            topicId: item.id,
            topicCode: item.topicCode,
            topicTitle: item.title,
            quiz: item.quiz!,
          ),
        );
      }
    }
    return collected;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTopics = _effectiveTopics;
    final effectiveQuizzes = _effectiveQuizzes;
    final hasAnyPdf = effectiveTopics.any((t) => t.hasPdfSource);
    final loaderKey = ValueKey(
      effectiveTopics.map((t) => '${t.id}:${t.pdfUrl ?? ''}').join('|'),
    );

    if (!hasAnyPdf) {
      return _BookPages(
        key: loaderKey,
        primaryTopic: topic,
        topics: effectiveTopics,
        moduleTitle: moduleTitle,
        initialSection: initialSection,
        documentsByTopicIndex: const {},
        pdfErrorsByTopicIndex: const {},
        loadingPdfTopicIndices: const {},
        onFinished: onFinished,
        quizzes: effectiveQuizzes,
        quizAnswers: quizAnswers,
        quizResult: quizResult,
        isSubmittingQuiz: isSubmittingQuiz,
        quizSubmitError: quizSubmitError,
        onSelectQuizAnswer: onSelectQuizAnswer,
        onSubmitQuiz: onSubmitQuiz,
        onRetryQuiz: onRetryQuiz,
        quizAnswersByTopic: quizAnswersByTopic,
        quizResultsByTopic: quizResultsByTopic,
        submittingQuizTopicIds: submittingQuizTopicIds,
        quizSubmitErrorsByTopic: quizSubmitErrorsByTopic,
        onSelectQuizAnswerForTopic: onSelectQuizAnswerForTopic,
        onSubmitQuizForTopic: onSubmitQuizForTopic,
        onRetryQuizForTopic: onRetryQuizForTopic,
      );
    }

    return _PdfBook(
      key: loaderKey,
      primaryTopic: topic,
      topics: effectiveTopics,
      moduleTitle: moduleTitle,
      initialSection: initialSection,
      onFinished: onFinished,
      quizzes: effectiveQuizzes,
      quizAnswers: quizAnswers,
      quizResult: quizResult,
      isSubmittingQuiz: isSubmittingQuiz,
      quizSubmitError: quizSubmitError,
      onSelectQuizAnswer: onSelectQuizAnswer,
      onSubmitQuiz: onSubmitQuiz,
      onRetryQuiz: onRetryQuiz,
      quizAnswersByTopic: quizAnswersByTopic,
      quizResultsByTopic: quizResultsByTopic,
      submittingQuizTopicIds: submittingQuizTopicIds,
      quizSubmitErrorsByTopic: quizSubmitErrorsByTopic,
      onSelectQuizAnswerForTopic: onSelectQuizAnswerForTopic,
      onSubmitQuizForTopic: onSubmitQuizForTopic,
      onRetryQuizForTopic: onRetryQuizForTopic,
    );
  }
}

class _PdfBook extends StatefulWidget {
  const _PdfBook({
    super.key,
    required this.primaryTopic,
    required this.topics,
    this.moduleTitle,
    this.initialSection,
    required this.onFinished,
    required this.quizzes,
    this.quizAnswers = const {},
    this.quizResult,
    this.isSubmittingQuiz = false,
    this.quizSubmitError,
    this.onSelectQuizAnswer,
    this.onSubmitQuiz,
    this.onRetryQuiz,
    this.quizAnswersByTopic,
    this.quizResultsByTopic,
    this.submittingQuizTopicIds,
    this.quizSubmitErrorsByTopic,
    this.onSelectQuizAnswerForTopic,
    this.onSubmitQuizForTopic,
    this.onRetryQuizForTopic,
  });

  final TopicModel primaryTopic;
  final List<TopicModel> topics;
  final String? moduleTitle;
  final LessonSection? initialSection;
  final VoidCallback onFinished;
  final List<UnifiedTopicQuizEntry> quizzes;
  final Map<String, String> quizAnswers;
  final TopicQuizAttemptResult? quizResult;
  final bool isSubmittingQuiz;
  final String? quizSubmitError;
  final void Function(String questionId, String answer)? onSelectQuizAnswer;
  final VoidCallback? onSubmitQuiz;
  final VoidCallback? onRetryQuiz;
  final Map<int, Map<String, String>>? quizAnswersByTopic;
  final Map<int, TopicQuizAttemptResult>? quizResultsByTopic;
  final Set<int>? submittingQuizTopicIds;
  final Map<int, String>? quizSubmitErrorsByTopic;
  final void Function(int topicId, String questionId, String answer)?
  onSelectQuizAnswerForTopic;
  final void Function(int topicId)? onSubmitQuizForTopic;
  final void Function(int topicId)? onRetryQuizForTopic;

  @override
  State<_PdfBook> createState() => _PdfBookState();
}

class _PdfBookState extends State<_PdfBook> {
  final Map<int, PdfDocument> _documents = {};
  final Map<int, String> _pdfErrors = {};
  final Set<int> _loadingTopicIndices = {};
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load(fromInit: true);
  }

  @override
  void didUpdateWidget(covariant _PdfBook oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldSig = oldWidget.topics
        .map((t) => '${t.id}:${t.pdfUrl?.trim() ?? ''}')
        .join('|');
    final newSig = widget.topics
        .map((t) => '${t.id}:${t.pdfUrl?.trim() ?? ''}')
        .join('|');
    if (oldSig != newSig) {
      final toDispose = _documents.values.toList();
      _documents.clear();
      _pdfErrors.clear();
      _loadingTopicIndices.clear();
      for (final doc in toDispose) {
        doc.dispose();
      }
      _load(fromInit: true);
    }
  }

  bool get _hasNonPdfContent {
    if (widget.quizzes.any((q) => q.quiz.questions.isNotEmpty)) return true;
    for (final topic in widget.topics) {
      if (topic.hasVideoSource) return true;
      final pages = topicBookPages(topic.contentHtml);
      if (pages.isNotEmpty) {
        if (topic.hasVideoSource &&
            !topic.hasPdfSource &&
            pages.join('\n\n') == (topic.materialDescription?.trim() ?? '')) {
          continue;
        }
        return true;
      }
    }
    return false;
  }

  Future<void> _load({int? onlyIndex, bool fromInit = false}) async {
    final generation = onlyIndex == null ? ++_loadGeneration : _loadGeneration;
    final indices = onlyIndex != null
        ? [onlyIndex]
        : [
            for (var i = 0; i < widget.topics.length; i++)
              if (widget.topics[i].pdfUrl?.trim().isNotEmpty ?? false) i,
          ];
    if (indices.isEmpty) return;

    if (fromInit) {
      for (final i in indices) {
        _pdfErrors.remove(i);
        _loadingTopicIndices.add(i);
      }
    } else {
      setState(() {
        for (final i in indices) {
          _pdfErrors.remove(i);
          _loadingTopicIndices.add(i);
        }
      });
    }

    final base = Uri.parse(ApiConstants.baseUrl);
    try {
      await pdfrxFlutterInitialize();
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        for (final i in indices) {
          _loadingTopicIndices.remove(i);
          _pdfErrors[i] = 'PDF materi gagal dibuka. Coba muat ulang.';
        }
      });
      return;
    }

    for (final i in indices) {
      if (!mounted || generation != _loadGeneration) return;
      final rawPdf = widget.topics[i].pdfUrl?.trim() ?? '';
      if (rawPdf.isEmpty) {
        setState(() => _loadingTopicIndices.remove(i));
        continue;
      }
      try {
        final url = base.resolve('/').resolve(rawPdf);
        if ((url.scheme != 'https' && url.scheme != 'http') ||
            url.host.isEmpty ||
            url.userInfo.isNotEmpty) {
          throw const FormatException();
        }
        final token = url.origin == base.origin
            ? StorageService.getToken()
            : null;
        final response = await http
            .get(
              url,
              headers: {
                'Accept': 'application/pdf',
                if (token != null && token.isNotEmpty)
                  'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 25));
        if (!mounted || generation != _loadGeneration) return;
        if (response.statusCode != 200) {
          throw StateError('HTTP ${response.statusCode}');
        }
        final document = await PdfDocument.openData(response.bodyBytes);
        if (!mounted || generation != _loadGeneration) {
          await document.dispose();
          return;
        }
        final previous = _documents[i];
        setState(() {
          _documents[i] = document;
          _pdfErrors.remove(i);
          _loadingTopicIndices.remove(i);
        });
        if (previous != null) {
          await previous.dispose();
        }
      } catch (_) {
        if (!mounted || generation != _loadGeneration) return;
        setState(() {
          _loadingTopicIndices.remove(i);
          _pdfErrors[i] = 'PDF materi gagal dibuka. Coba muat ulang.';
        });
      }
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    for (final doc in _documents.values) {
      doc.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasOnlyFailedOrLoadingPdf =
        !_hasNonPdfContent && _documents.isEmpty;
    if (hasOnlyFailedOrLoadingPdf) {
      final isLoading = _loadingTopicIndices.isNotEmpty;
      final errorText = !isLoading && _pdfErrors.isNotEmpty
          ? _pdfErrors.values.first
          : null;
      return StateView(
        isLoading: isLoading,
        loadingMessage: 'Memuat PDF materi...',
        errorMessage: errorText,
        onRetry: () => _load(),
        child: const SizedBox.shrink(),
      );
    }
    return _BookPages(
      primaryTopic: widget.primaryTopic,
      topics: widget.topics,
      moduleTitle: widget.moduleTitle,
      initialSection: widget.initialSection,
      documentsByTopicIndex: Map<int, PdfDocument>.from(_documents),
      pdfErrorsByTopicIndex: Map<int, String>.from(_pdfErrors),
      loadingPdfTopicIndices: Set<int>.from(_loadingTopicIndices),
      onRetryPdf: (topicIndex) => _load(onlyIndex: topicIndex),
      onFinished: widget.onFinished,
      quizzes: widget.quizzes,
      quizAnswers: widget.quizAnswers,
      quizResult: widget.quizResult,
      isSubmittingQuiz: widget.isSubmittingQuiz,
      quizSubmitError: widget.quizSubmitError,
      onSelectQuizAnswer: widget.onSelectQuizAnswer,
      onSubmitQuiz: widget.onSubmitQuiz,
      onRetryQuiz: widget.onRetryQuiz,
      quizAnswersByTopic: widget.quizAnswersByTopic,
      quizResultsByTopic: widget.quizResultsByTopic,
      submittingQuizTopicIds: widget.submittingQuizTopicIds,
      quizSubmitErrorsByTopic: widget.quizSubmitErrorsByTopic,
      onSelectQuizAnswerForTopic: widget.onSelectQuizAnswerForTopic,
      onSubmitQuizForTopic: widget.onSubmitQuizForTopic,
      onRetryQuizForTopic: widget.onRetryQuizForTopic,
    );
  }
}

sealed class _FlipbookPage {
  const _FlipbookPage(this.section);

  final LessonSection section;

  String get logicalKey;
}

class _PdfPage extends _FlipbookPage {
  const _PdfPage({
    required this.document,
    required this.pageNumber,
    required this.totalPdfPages,
    required this.globalPdfIndex,
    required this.topic,
  }) : super(LessonSection.pdf);

  final PdfDocument document;
  final int pageNumber;
  final int totalPdfPages;
  final int globalPdfIndex;
  final TopicModel topic;

  @override
  String get logicalKey => 'pdf:${topic.id}:$pageNumber';
}

class _PdfLoadingPage extends _FlipbookPage {
  const _PdfLoadingPage({required this.topic}) : super(LessonSection.pdf);

  final TopicModel topic;

  @override
  String get logicalKey => 'pdf-loading:${topic.id}';
}

class _PdfErrorPage extends _FlipbookPage {
  const _PdfErrorPage({
    required this.topic,
    required this.topicIndex,
    required this.message,
  }) : super(LessonSection.pdf);

  final TopicModel topic;
  final int topicIndex;
  final String message;

  @override
  String get logicalKey => 'pdf-error:${topic.id}';
}

class _CoverPage extends _FlipbookPage {
  const _CoverPage({
    required this.topic,
    required this.readingCount,
    required this.hasVideo,
    required this.quizQuestionCount,
  }) : super(LessonSection.pdf);

  final TopicModel topic;
  final int readingCount;
  final bool hasVideo;
  final int quizQuestionCount;

  @override
  String get logicalKey => 'cover:${topic.id}';
}

class _TextPage extends _FlipbookPage {
  const _TextPage({
    required this.topic,
    required this.text,
    required this.readingIndex,
    required this.totalReadingPages,
    this.isEmptyPlaceholder = false,
  }) : super(LessonSection.pdf);

  final TopicModel topic;
  final String text;
  final int readingIndex;
  final int totalReadingPages;
  final bool isEmptyPlaceholder;

  @override
  String get logicalKey => 'text:${topic.id}:$readingIndex';
}

class _VideoPage extends _FlipbookPage {
  const _VideoPage({
    required this.topic,
    required this.videoIndex,
    required this.totalVideos,
  }) : super(LessonSection.video);

  final TopicModel topic;
  final int videoIndex;
  final int totalVideos;

  @override
  String get logicalKey => 'video:${topic.id}:$videoIndex';
}

class _QuizPage extends _FlipbookPage {
  const _QuizPage({
    required this.entry,
    required this.quizIndex,
    required this.totalQuizzes,
  }) : super(LessonSection.quiz);

  final UnifiedTopicQuizEntry entry;
  final int quizIndex;
  final int totalQuizzes;

  @override
  String get logicalKey => 'quiz:${entry.topicId}:$quizIndex';
}

class _SectionSummary {
  const _SectionSummary({
    required this.section,
    required this.label,
    required this.icon,
    required this.startPage,
  });

  final LessonSection section;
  final String label;
  final IconData icon;
  final int startPage;
}

class _BookPages extends StatefulWidget {
  const _BookPages({
    super.key,
    required this.primaryTopic,
    required this.topics,
    this.moduleTitle,
    this.initialSection,
    required this.documentsByTopicIndex,
    required this.pdfErrorsByTopicIndex,
    required this.loadingPdfTopicIndices,
    this.onRetryPdf,
    required this.onFinished,
    required this.quizzes,
    this.quizAnswers = const {},
    this.quizResult,
    this.isSubmittingQuiz = false,
    this.quizSubmitError,
    this.onSelectQuizAnswer,
    this.onSubmitQuiz,
    this.onRetryQuiz,
    this.quizAnswersByTopic,
    this.quizResultsByTopic,
    this.submittingQuizTopicIds,
    this.quizSubmitErrorsByTopic,
    this.onSelectQuizAnswerForTopic,
    this.onSubmitQuizForTopic,
    this.onRetryQuizForTopic,
  });

  final TopicModel primaryTopic;
  final List<TopicModel> topics;
  final String? moduleTitle;
  final LessonSection? initialSection;
  final Map<int, PdfDocument> documentsByTopicIndex;
  final Map<int, String> pdfErrorsByTopicIndex;
  final Set<int> loadingPdfTopicIndices;
  final void Function(int topicIndex)? onRetryPdf;
  final VoidCallback onFinished;
  final List<UnifiedTopicQuizEntry> quizzes;
  final Map<String, String> quizAnswers;
  final TopicQuizAttemptResult? quizResult;
  final bool isSubmittingQuiz;
  final String? quizSubmitError;
  final void Function(String questionId, String answer)? onSelectQuizAnswer;
  final VoidCallback? onSubmitQuiz;
  final VoidCallback? onRetryQuiz;
  final Map<int, Map<String, String>>? quizAnswersByTopic;
  final Map<int, TopicQuizAttemptResult>? quizResultsByTopic;
  final Set<int>? submittingQuizTopicIds;
  final Map<int, String>? quizSubmitErrorsByTopic;
  final void Function(int topicId, String questionId, String answer)?
  onSelectQuizAnswerForTopic;
  final void Function(int topicId)? onSubmitQuizForTopic;
  final void Function(int topicId)? onRetryQuizForTopic;

  @override
  State<_BookPages> createState() => _BookPagesState();
}

class _BookPagesState extends State<_BookPages> {
  late final PageController _controller;
  late final PdfZoomController _pdfZoomController;
  late List<_FlipbookPage> _entries;
  late List<_SectionSummary> _sections;
  final Map<int, Map<String, String>> _localQuizAnswersByTopic = {};
  int _currentPage = 0;
  bool _isPdfZoomed = false;
  bool _isCompanionModalOpen = false;

  @override
  void initState() {
    super.initState();
    _rebuildEntries();
    final initialPage = _resolveInitialPage();
    _currentPage = initialPage;
    _controller = PageController(initialPage: initialPage);
    _pdfZoomController = PdfZoomController()..addListener(_onPdfZoomChanged);
  }

  void _onPdfZoomChanged() {
    final zoomed = _pdfZoomController.isZoomed;
    if (zoomed != _isPdfZoomed && mounted) {
      setState(() => _isPdfZoomed = zoomed);
    }
  }

  @override
  void didUpdateWidget(covariant _BookPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousKey = _entries.isNotEmpty
        ? _entries[_currentPage.clamp(0, _entries.length - 1)].logicalKey
        : null;
    _rebuildEntries();
    if (_entries.isEmpty) {
      _currentPage = 0;
      return;
    }

    int targetPage = _currentPage.clamp(0, _entries.length - 1);
    if (oldWidget.initialSection != widget.initialSection &&
        widget.initialSection != null) {
      targetPage = _resolveInitialPage();
    } else if (previousKey != null) {
      var matchedIndex = _entries.indexWhere(
        (entry) => entry.logicalKey == previousKey,
      );
      if (matchedIndex < 0 && previousKey.startsWith('pdf-loading:')) {
        final topicId = previousKey.substring('pdf-loading:'.length);
        matchedIndex = _entries.indexWhere(
          (entry) =>
              entry.logicalKey.startsWith('pdf:$topicId:') ||
              entry.logicalKey == 'pdf-error:$topicId',
        );
      }
      if (matchedIndex >= 0) {
        targetPage = matchedIndex;
      }
    }

    if (targetPage != _currentPage) {
      _currentPage = targetPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToPage(targetPage);
        }
      });
    }
  }

  int _resolveInitialPage() {
    final targetSection = widget.initialSection;
    if (targetSection == null) return 0;
    for (final sec in _sections) {
      if (sec.section == targetSection) {
        return sec.startPage;
      }
    }
    return 0;
  }

  void _rebuildEntries() {
    final entries = <_FlipbookPage>[];

    // 1. PDF pages first
    var totalPdfPages = 0;
    for (var i = 0; i < widget.topics.length; i++) {
      final doc = widget.documentsByTopicIndex[i];
      if (doc != null) {
        totalPdfPages += doc.pages.length;
      }
    }

    var globalPdfIndex = 0;
    var hasPdfSlot = false;
    for (var i = 0; i < widget.topics.length; i++) {
      final doc = widget.documentsByTopicIndex[i];
      final topic = widget.topics[i];
      if (doc != null) {
        hasPdfSlot = true;
        for (var p = 1; p <= doc.pages.length; p++) {
          globalPdfIndex++;
          entries.add(
            _PdfPage(
              document: doc,
              pageNumber: p,
              totalPdfPages: totalPdfPages,
              globalPdfIndex: globalPdfIndex,
              topic: topic,
            ),
          );
        }
      } else if (widget.loadingPdfTopicIndices.contains(i)) {
        hasPdfSlot = true;
        entries.add(_PdfLoadingPage(topic: topic));
      } else if (widget.pdfErrorsByTopicIndex.containsKey(i)) {
        hasPdfSlot = true;
        entries.add(
          _PdfErrorPage(
            topic: topic,
            topicIndex: i,
            message: widget.pdfErrorsByTopicIndex[i]!,
          ),
        );
      }
    }

    // Accompanying HTML reading pages (still in the reading/PDF section before Video)
    final readingItems = <({TopicModel topic, String text})>[];
    for (final topic in widget.topics) {
      final pages = topicBookPages(topic.contentHtml);
      if (pages.isEmpty) continue;
      if (topic.hasVideoSource &&
          !topic.hasPdfSource &&
          pages.join('\n\n') == (topic.materialDescription?.trim() ?? '')) {
        continue;
      }
      for (final pageText in pages) {
        readingItems.add((topic: topic, text: pageText));
      }
    }

    final videoTopics = widget.topics.where((t) => t.hasVideoSource).toList();
    final validQuizzes = widget.quizzes
        .where((q) => q.quiz.questions.isNotEmpty)
        .toList();
    final totalQuizQuestions = validQuizzes.fold<int>(
      0,
      (sum, q) => sum + q.quiz.questions.length,
    );

    if (!hasPdfSlot && readingItems.isNotEmpty) {
      entries.add(
        _CoverPage(
          topic: readingItems.first.topic,
          readingCount: readingItems.length,
          hasVideo: videoTopics.isNotEmpty,
          quizQuestionCount: totalQuizQuestions,
        ),
      );
    }

    for (var i = 0; i < readingItems.length; i++) {
      entries.add(
        _TextPage(
          topic: readingItems[i].topic,
          text: readingItems[i].text,
          readingIndex: i,
          totalReadingPages: readingItems.length,
        ),
      );
    }

    // 2. Video pages second
    for (var i = 0; i < videoTopics.length; i++) {
      entries.add(
        _VideoPage(
          topic: videoTopics[i],
          videoIndex: i,
          totalVideos: videoTopics.length,
        ),
      );
    }

    // 3. Quiz pages last (if any)
    for (var i = 0; i < validQuizzes.length; i++) {
      entries.add(
        _QuizPage(
          entry: validQuizzes[i],
          quizIndex: i,
          totalQuizzes: validQuizzes.length,
        ),
      );
    }

    // Fallback when topic has neither PDF, text, video, nor quiz
    if (entries.isEmpty) {
      final primary = widget.primaryTopic;
      entries.add(
        _CoverPage(
          topic: primary,
          readingCount: 0,
          hasVideo: false,
          quizQuestionCount: 0,
        ),
      );
      entries.add(
        _TextPage(
          topic: primary,
          text: primary.hasMaterialDescription
              ? primary.materialDescription!
              : 'Isi materi belum tersedia.',
          readingIndex: 0,
          totalReadingPages: 1,
          isEmptyPlaceholder: !primary.hasMaterialDescription,
        ),
      );
    }

    final sections = <_SectionSummary>[];
    final hasPdfPages = hasPdfSlot || totalPdfPages > 0;
    for (final section in const [
      LessonSection.pdf,
      LessonSection.video,
      LessonSection.quiz,
    ]) {
      final startIdx = entries.indexWhere((e) => e.section == section);
      if (startIdx < 0) continue;
      sections.add(
        _SectionSummary(
          section: section,
          label: switch (section) {
            LessonSection.pdf => hasPdfPages ? 'PDF' : 'Materi',
            LessonSection.video => 'Video',
            LessonSection.quiz => 'Kuis',
          },
          icon: switch (section) {
            LessonSection.pdf =>
              hasPdfPages
                  ? Icons.picture_as_pdf_outlined
                  : Icons.menu_book_outlined,
            LessonSection.video => Icons.play_circle_outline_rounded,
            LessonSection.quiz => Icons.quiz_outlined,
          },
          startPage: startIdx,
        ),
      );
    }

    _entries = entries;
    _sections = sections;
  }

  int get _pageCount => _entries.length;

  @override
  void dispose() {
    _pdfZoomController
      ..removeListener(_onPdfZoomChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _turnTo(int page) {
    if (page < 0 || page >= _pageCount || !_controller.hasClients) return;
    _pdfZoomController.reset(animate: false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _openFullscreenPdf(BuildContext context, int entryIndex) async {
    final pdfEntries = <FullscreenPdfPageEntry>[];
    final entryIndices = <int>[];
    var initialPdfIdx = 0;

    for (var i = 0; i < _entries.length; i++) {
      final item = _entries[i];
      if (item is _PdfPage) {
        if (i == entryIndex) {
          initialPdfIdx = pdfEntries.length;
        }
        final meta = [
          if (item.topic.topicCode.trim().isNotEmpty)
            'Subbab ${item.topic.topicCode.trim()}',
          'PDF ${item.globalPdfIndex}/${item.totalPdfPages}',
        ].join(' · ');
        pdfEntries.add(
          FullscreenPdfPageEntry(
            document: item.document,
            pageNumber: item.pageNumber,
            title: item.topic.title.trim().isNotEmpty
                ? item.topic.title.trim()
                : _headerTitle(item),
            metaLabel: meta,
            description: item.topic.materialDescription,
          ),
        );
        entryIndices.add(i);
      }
    }
    if (pdfEntries.isEmpty) return;

    final returnedIdx = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        fullscreenDialog: true,
        builder: (_) => FullscreenPdfViewerPage(
          pages: pdfEntries,
          initialIndex: initialPdfIdx,
          onShowDescription: (ctx, title, desc) =>
              _showPdfDescriptionSheet(ctx, title: title, description: desc),
        ),
      ),
    );
    if (!mounted || returnedIdx == null) return;
    if (returnedIdx >= 0 && returnedIdx < entryIndices.length) {
      final targetEntryIndex = entryIndices[returnedIdx];
      if (targetEntryIndex != _currentPage) {
        _pdfZoomController.reset(animate: false);
        setState(() => _currentPage = targetEntryIndex);
        if (_controller.hasClients) {
          _controller.jumpToPage(targetEntryIndex);
        }
      }
    }
  }

  String _headerEyebrow(_FlipbookPage current) {
    final isUnified =
        (widget.moduleTitle?.trim().isNotEmpty ?? false) ||
        widget.topics.length > 1;
    if (!isUnified) {
      return 'Submateri ${widget.primaryTopic.topicCode}';
    }
    return switch (current) {
      _PdfPage() || _PdfLoadingPage() || _PdfErrorPage() => 'Bagian PDF',
      _CoverPage() || _TextPage() => 'Bagian Materi',
      _VideoPage() => 'Bagian Video',
      _QuizPage() => 'Bagian Kuis',
    };
  }

  String _headerTitle(_FlipbookPage current) {
    final moduleTitle = widget.moduleTitle?.trim() ?? '';
    if (moduleTitle.isNotEmpty) return moduleTitle;
    return switch (current) {
      _PdfPage(topic: final t) => t.title,
      _PdfLoadingPage(topic: final t) => t.title,
      _PdfErrorPage(topic: final t) => t.title,
      _CoverPage(topic: final t) => t.title,
      _TextPage(topic: final t) => t.title,
      _VideoPage(topic: final t) => t.title,
      _QuizPage(entry: final e) =>
        e.topicTitle.isNotEmpty ? e.topicTitle : widget.primaryTopic.title,
    };
  }

  IconData _headerIcon(_FlipbookPage current) {
    return switch (current) {
      _PdfPage() ||
      _PdfLoadingPage() ||
      _PdfErrorPage() => Icons.picture_as_pdf_outlined,
      _CoverPage() || _TextPage() => Icons.menu_book_rounded,
      _VideoPage() => Icons.play_circle_outline_rounded,
      _QuizPage() => Icons.quiz_outlined,
    };
  }

  String _nextSectionLabel(LessonSection next) {
    return switch (next) {
      LessonSection.pdf => 'Lanjut ke Materi',
      LessonSection.video => 'Lanjut ke Video',
      LessonSection.quiz => 'Lanjut ke Kuis',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final secondary = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final currentEntry = _entries[_currentPage.clamp(0, _entries.length - 1)];
    final isPdfPage = currentEntry is _PdfPage;

    final bottomNavBar = Row(
      children: [
        IconButton.filledTonal(
          tooltip: 'Halaman sebelumnya',
          onPressed: _currentPage == 0
              ? null
              : () => _turnTo(_currentPage - 1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            label: 'Halaman ${_currentPage + 1} dari $_pageCount',
            child: Text(
              MediaQuery.sizeOf(context).width < 360 &&
                      MediaQuery.textScalerOf(context).scale(13) > 20
                  ? '${_currentPage + 1} / $_pageCount'
                  : 'Halaman ${_currentPage + 1} dari $_pageCount',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Halaman berikutnya',
          onPressed: _currentPage == _pageCount - 1
              ? null
              : () => _turnTo(_currentPage + 1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );

    return SafeArea(
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _turnTo(_currentPage - 1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _turnTo(_currentPage + 1),
          const SingleActivator(LogicalKeyboardKey.home): () => _turnTo(0),
          const SingleActivator(LogicalKeyboardKey.end): () =>
              _turnTo(_pageCount - 1),
          if (isPdfPage) ...{
            const SingleActivator(LogicalKeyboardKey.equal):
                _pdfZoomController.zoomIn,
            const SingleActivator(LogicalKeyboardKey.add):
                _pdfZoomController.zoomIn,
            const SingleActivator(LogicalKeyboardKey.minus):
                _pdfZoomController.zoomOut,
            const SingleActivator(LogicalKeyboardKey.digit0):
                _pdfZoomController.reset,
          },
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              if (isPdfPage)
                _buildPdfTopBar(
                  context,
                  entry: currentEntry,
                  isDark: isDark,
                )
              else
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.softAccentSurfaceDark
                                      : AppTheme.primary50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _headerIcon(currentEntry),
                                  color: accent,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _headerEyebrow(currentEntry),
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      _headerTitle(currentEntry),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppTheme.textPrimaryDark
                                            : AppTheme.primary900,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Kembali ke sampul',
                                onPressed: _currentPage == 0
                                    ? null
                                    : () => _turnTo(0),
                                icon: const Icon(Icons.first_page_rounded),
                              ),
                            ],
                          ),
                          if (_sections.length >= 2) ...[
                            const SizedBox(height: 10),
                            _buildSectionBar(
                              context,
                              activeSection: currentEntry.section,
                              isDark: isDark,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                key: const ValueKey('flipbook-pageview-slot'),
                child: PageView.builder(
                  controller: _controller,
                  physics: _isPdfZoomed
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: _pageCount,
                  allowImplicitScrolling: true,
                  onPageChanged: (page) {
                    _pdfZoomController.reset(animate: false);
                    setState(() => _currentPage = page);
                  },
                  itemBuilder: (context, index) {
                    final rawPage = _buildPage(context, index);
                    final page = _entries[index] is _PdfPage
                        ? rawPage
                        : Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  14,
                                ),
                                child: rawPage,
                              ),
                            ),
                          );
                    // Avoid 3D perspective transforms on platform-view video pages.
                    if (MediaQuery.disableAnimationsOf(context) ||
                        _entries[index] is _VideoPage) {
                      return page;
                    }
                    return AnimatedBuilder(
                      animation: _controller,
                      child: page,
                      builder: (_, child) {
                        final current =
                            _controller.positions.length == 1 &&
                                _controller.position.hasContentDimensions
                            ? (_controller.page ?? _currentPage.toDouble())
                            : _currentPage.toDouble();
                        final turn = (current - index).clamp(0.0, 1.0);
                        if (turn <= 0.001) return child!;
                        return Transform(
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.001)
                            ..rotateY(-turn * 1.2),
                          child: child,
                        );
                      },
                    );
                  },
                ),
              ),
              if (isPdfPage)
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(top: BorderSide(color: borderColor)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LinearProgressIndicator(
                        value: (_currentPage + 1) / _pageCount,
                        color: accent,
                        backgroundColor: isDark
                            ? AppTheme.softAccentSurfaceDark
                            : AppTheme.primary50,
                        minHeight: 3,
                        semanticsLabel: 'Posisi bacaan',
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: bottomNavBar,
                      ),
                    ],
                  ),
                )
              else
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (_currentPage + 1) / _pageCount,
                              color: accent,
                              backgroundColor: isDark
                                  ? AppTheme.softAccentSurfaceDark
                                  : AppTheme.primary50,
                              minHeight: 5,
                              semanticsLabel: 'Posisi bacaan',
                            ),
                          ),
                          const SizedBox(height: 10),
                          bottomNavBar,
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPdfTopBar(
    BuildContext context, {
    required _PdfPage entry,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final secondary = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final pdfMeta = [
      if (entry.topic.topicCode.trim().isNotEmpty)
        'Subbab ${entry.topic.topicCode.trim()}',
      'PDF ${entry.globalPdfIndex}/${entry.totalPdfPages}',
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          if (_sections.length >= 2)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildSectionBar(
                  context,
                  activeSection: entry.section,
                  isDark: isDark,
                  compact: true,
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _headerTitle(entry),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.textPrimaryDark
                          : AppTheme.primary900,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    pdfMeta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          if (_sections.length < 2 && _currentPage > 0)
            IconButton(
              tooltip: 'Kembali ke sampul',
              onPressed: () => _turnTo(0),
              icon: const Icon(Icons.first_page_rounded, size: 21),
            ),
          if (entry.topic.hasMaterialDescription)
            IconButton(
              tooltip: 'Lihat catatan materi PDF',
              onPressed: () => _showPdfDescriptionSheet(
                context,
                title: entry.topic.title,
                description: entry.topic.materialDescription!,
              ),
              icon: Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: accent,
              ),
            ),
          IconButton(
            key: const ValueKey('pdf-fullscreen-btn'),
            tooltip: 'Layar penuh PDF',
            onPressed: () => _openFullscreenPdf(context, _currentPage),
            icon: Icon(
              Icons.fullscreen_rounded,
              size: 22,
              color: isDark ? AppTheme.textPrimaryDark : AppTheme.primary900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionBar(
    BuildContext context, {
    required LessonSection activeSection,
    required bool isDark,
    bool compact = false,
  }) {
    final activeBg = isDark ? AppTheme.primary500 : AppTheme.primary700;
    final activeFg = isDark ? AppTheme.primary900 : Colors.white;
    final inactiveBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final inactiveFg = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    final chips = [
      for (var i = 0; i < _sections.length; i++)
        Builder(
          builder: (context) {
            final sec = _sections[i];
            final isSelected = sec.section == activeSection;
            return Semantics(
              button: true,
              selected: isSelected,
              label: 'Bagian ${i + 1}: ${sec.label}',
              child: Material(
                color: isSelected ? activeBg : inactiveBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  side: BorderSide(
                    color: isSelected ? activeBg : borderColor,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('flipbook-section-${sec.section.name}'),
                  onTap: () => _turnTo(sec.startPage),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 10 : 12,
                        vertical: compact ? 6 : 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sec.icon,
                            size: compact ? 16 : 17,
                            color: isSelected ? activeFg : inactiveFg,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${i + 1}. ${sec.label}',
                            style: TextStyle(
                              fontSize: compact ? 12.5 : 13,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected ? activeFg : inactiveFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
    ];

    if (compact) {
      return Row(
        key: const ValueKey('flipbook-section-bar'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            chips[i],
          ],
        ],
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        key: const ValueKey('flipbook-section-bar'),
        spacing: 8,
        runSpacing: 8,
        children: chips,
      ),
    );
  }

  Widget _buildPage(BuildContext context, int index) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final entry = _entries[index];
    final isLast = index == _pageCount - 1;
    final nextEntry = !isLast ? _entries[index + 1] : null;
    final transitionsToNextSection =
        nextEntry != null && nextEntry.section != entry.section;

    switch (entry) {
      case _QuizPage():
        final topicId = entry.entry.topicId;
        final effectiveAnswers = widget.onSelectQuizAnswerForTopic != null
            ? (widget.quizAnswersByTopic?[topicId] ?? widget.quizAnswers)
            : (widget.onSelectQuizAnswer != null
                  ? widget.quizAnswers
                  : (_localQuizAnswersByTopic[topicId] ?? const {}));
        final effectiveResult = widget.quizResultsByTopic != null
            ? widget.quizResultsByTopic![topicId]
            : widget.quizResult;
        final effectiveSubmitting = widget.submittingQuizTopicIds != null
            ? widget.submittingQuizTopicIds!.contains(topicId)
            : widget.isSubmittingQuiz;
        final effectiveSubmitError = widget.quizSubmitErrorsByTopic != null
            ? widget.quizSubmitErrorsByTopic![topicId]
            : widget.quizSubmitError;
        final quizLabel = entry.totalQuizzes > 1
            ? 'Kuis Materi ${entry.quizIndex + 1} dari ${entry.totalQuizzes}'
            : 'Kuis Materi';
        final quizSubtitle =
            entry.totalQuizzes > 1 && entry.entry.topicTitle.trim().isNotEmpty
            ? entry.entry.topicTitle.trim()
            : null;
        final continueLabel = nextEntry is _QuizPage
            ? 'Kuis Berikutnya'
            : (transitionsToNextSection
                  ? _nextSectionLabel(nextEntry.section)
                  : 'Lanjut Baca');

        return TopicQuizPageView(
          quiz: entry.entry.quiz,
          answers: effectiveAnswers,
          result: effectiveResult,
          isSubmitting: effectiveSubmitting,
          submitError: effectiveSubmitError,
          isLast: isLast,
          titleLabel: quizLabel,
          subtitleLabel: quizSubtitle,
          continueLabel: continueLabel,
          showPositionInBadge: false,
          onSelectAnswer: (qId, answer) {
            if (widget.onSelectQuizAnswerForTopic != null) {
              widget.onSelectQuizAnswerForTopic!(topicId, qId, answer);
            } else if (widget.onSelectQuizAnswer != null) {
              widget.onSelectQuizAnswer!(qId, answer);
            } else {
              setState(() {
                final map = _localQuizAnswersByTopic.putIfAbsent(
                  topicId,
                  () => <String, String>{},
                );
                map[qId] = answer;
              });
            }
          },
          onSubmit: () {
            if (widget.onSubmitQuizForTopic != null) {
              widget.onSubmitQuizForTopic!(topicId);
            } else {
              widget.onSubmitQuiz?.call();
            }
          },
          onRetry: widget.onRetryQuizForTopic != null
              ? () => widget.onRetryQuizForTopic!(topicId)
              : widget.onRetryQuiz,
          onContinueReading: isLast ? null : () => _turnTo(index + 1),
          onFinished: widget.onFinished,
        );

      case _PdfPage():
        final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
        final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
        final companionVideo = entry.topic.video;
        final showCompanionVideoTrigger =
            companionVideo != null &&
            companionVideo.hasSource &&
            entry.pageNumber ==
                companionVideo.triggerPage(entry.document.pages.length);
        final isActivePage = index == _currentPage;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCompanionVideoTrigger)
              Container(
                key: ValueKey(
                  'pdf-companion-video-card-${entry.topic.id}-${entry.pageNumber}',
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.softAccentSurfaceDark
                      : AppTheme.primary50,
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? AppTheme.primary500.withValues(alpha: 0.45)
                          : AppTheme.strongBorderLight,
                    ),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_outline_rounded,
                          size: 17,
                          color: accent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Video pendamping (${companionVideo.position.label})',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppTheme.textPrimaryDark
                                  : AppTheme.primary900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      key: ValueKey(
                        'pdf-companion-video-btn-${entry.topic.id}-${entry.pageNumber}',
                      ),
                      onPressed: () => _showCompanionVideoDialog(
                        context,
                        topic: entry.topic,
                        video: companionVideo,
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(88, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Tonton Video'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      label:
                          'Halaman PDF ${entry.globalPdfIndex} dari ${entry.totalPdfPages}',
                      child: ZoomablePdfPageView(
                        document: entry.document,
                        pageNumber: entry.pageNumber,
                        controller: isActivePage ? _pdfZoomController : null,
                        isActive: isActivePage,
                      ),
                    ),
                  ),
                  if (isActivePage)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: PdfZoomControlsPill(
                        controller: _pdfZoomController,
                      ),
                    ),
                ],
              ),
            ),
            if (transitionsToNextSection || isLast)
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: transitionsToNextSection
                    ? FilledButton.icon(
                        key: const ValueKey('flipbook-next-section-btn'),
                        onPressed: () => _turnTo(index + 1),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                          ),
                        ),
                        icon: Icon(
                          nextEntry.section == LessonSection.video
                              ? Icons.play_circle_outline_rounded
                              : Icons.quiz_outlined,
                          size: 19,
                        ),
                        label: Text(_nextSectionLabel(nextEntry.section)),
                      )
                    : FilledButton(
                        onPressed: widget.onFinished,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                          ),
                        ),
                        child: const Text('Selesai Membaca'),
                      ),
              ),
          ],
        );

      case _PdfLoadingPage():
        final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
        return Container(
          key: ValueKey('flipbook-pdf-loading-${entry.topic.id}'),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Expanded(
                  child: StateView(
                    isLoading: true,
                    loadingMessage: 'Memuat PDF materi...',
                    child: SizedBox.shrink(),
                  ),
                ),
                if (transitionsToNextSection) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('flipbook-next-section-btn'),
                    onPressed: () => _turnTo(index + 1),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(200, 46),
                    ),
                    icon: Icon(
                      nextEntry.section == LessonSection.video
                          ? Icons.play_circle_outline_rounded
                          : Icons.quiz_outlined,
                      size: 20,
                    ),
                    label: Text(_nextSectionLabel(nextEntry.section)),
                  ),
                ],
              ],
            ),
          ),
        );

      case _PdfErrorPage():
        final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
        return Container(
          key: ValueKey('flipbook-pdf-error-${entry.topic.id}'),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: StateView(
                    isLoading: false,
                    errorMessage: entry.message,
                    onRetry: widget.onRetryPdf == null
                        ? null
                        : () => widget.onRetryPdf!(entry.topicIndex),
                    child: const SizedBox.shrink(),
                  ),
                ),
                if (transitionsToNextSection) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('flipbook-next-section-btn'),
                    onPressed: () => _turnTo(index + 1),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(200, 46),
                    ),
                    icon: Icon(
                      nextEntry.section == LessonSection.video
                          ? Icons.play_circle_outline_rounded
                          : Icons.quiz_outlined,
                      size: 20,
                    ),
                    label: Text(_nextSectionLabel(nextEntry.section)),
                  ),
                ] else if (isLast) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: widget.onFinished,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(180, 46),
                    ),
                    child: const Text('Selesai Membaca'),
                  ),
                ],
              ],
            ),
          ),
        );

      case _CoverPage():
        final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
        final secondary = isDark
            ? AppTheme.textSecondaryDark
            : AppTheme.textSecondaryLight;
        return Container(
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.pocketSurfaceDark
                : AppTheme.pocketSurfaceLight,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
            ),
          ),
          child: SingleChildScrollView(
            key: PageStorageKey('topic-${entry.topic.id}-page-$index'),
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 360 ? 16 : 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppTheme.primary700
                                : AppTheme.primary900,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.menu_book_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'SIKERA',
                            style: TextStyle(
                              color: isDark
                                  ? AppTheme.textPrimaryDark
                                  : AppTheme.primary900,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Text(
                      'Submateri ${entry.topic.topicCode}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      entry.topic.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.primary900,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (entry.topic.hasMaterialDescription) ...[
                      Text(
                        entry.topic.materialDescription!,
                        style: TextStyle(
                          color: secondary,
                          fontSize: 14.5,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Divider(
                      color: isDark ? AppTheme.borderDark : AppTheme.primary200,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        if (entry.readingCount > 0)
                          Text(
                            '${entry.readingCount} bagian bacaan',
                            style: TextStyle(color: secondary),
                          ),
                        if (entry.readingCount == 0 &&
                            !entry.hasVideo &&
                            !entry.topic.hasMaterialDescription)
                          Text(
                            'Isi materi belum tersedia',
                            style: TextStyle(color: secondary),
                          ),
                        if (entry.hasVideo)
                          Text(
                            'Video pembelajaran tersedia',
                            style: TextStyle(color: secondary),
                          ),
                        if (entry.quizQuestionCount > 0)
                          Text(
                            'Kuis materi ${entry.quizQuestionCount} soal',
                            style: TextStyle(color: secondary),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => _turnTo(index + 1),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Mulai Membaca',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

      case _TextPage():
        final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
            ),
          ),
          child: SingleChildScrollView(
            key: PageStorageKey('topic-${entry.topic.id}-page-$index'),
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 360 ? 16 : 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      entry.isEmptyPlaceholder
                          ? 'Konten materi'
                          : 'Bacaan ${entry.readingIndex + 1} dari ${entry.totalReadingPages}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      entry.topic.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.primary900,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(
                      color: isDark
                          ? AppTheme.borderDark
                          : AppTheme.borderLight,
                    ),
                    const SizedBox(height: 20),
                    Column(
                      key: ValueKey('topic-text-$index'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final paragraph in entry.text.split('\n\n'))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Text(
                              paragraph,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.55,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (transitionsToNextSection) ...[
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        key: const ValueKey('flipbook-next-section-btn'),
                        onPressed: () => _turnTo(index + 1),
                        icon: Icon(
                          nextEntry.section == LessonSection.video
                              ? Icons.play_circle_outline_rounded
                              : Icons.quiz_outlined,
                          size: 20,
                        ),
                        label: Text(
                          _nextSectionLabel(nextEntry.section),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ] else if (isLast) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: widget.onFinished,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        child: Text(
                          entry.isEmptyPlaceholder
                              ? 'Kembali ke Modul'
                              : 'Selesai Membaca',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );

      case _VideoPage():
        final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
        return Container(
          key: ValueKey('flipbook-video-page-${entry.topic.id}-${entry.videoIndex}'),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
            ),
          ),
          child: SingleChildScrollView(
            key: PageStorageKey('topic-video-${entry.topic.id}-page-$index'),
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 360 ? 16 : 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      entry.totalVideos > 1
                          ? 'Video pembelajaran ${entry.videoIndex + 1} dari ${entry.totalVideos}'
                          : 'Video pembelajaran',
                      style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      entry.topic.title.trim().isNotEmpty
                          ? entry.topic.title
                          : 'Tonton Materi',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.primary900,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(
                      color: isDark
                          ? AppTheme.borderDark
                          : AppTheme.borderLight,
                    ),
                    const SizedBox(height: 20),
                    // Dispose the player when turning away so hidden video stops.
                    if (index == _currentPage)
                      TopicVideoPlayer(
                        videoId: entry.topic.youtubeVideoId ?? '',
                        embedUrl: entry.topic.youtubeEmbedUrl,
                        title: entry.topic.title,
                        description: entry.topic.materialDescription,
                        showHeader: false,
                        showEmptyDescription: false,
                        infoPadding: const EdgeInsets.only(top: 16),
                      )
                    else
                      const AspectRatio(
                        aspectRatio: 16 / 9,
                        child: SizedBox.shrink(),
                      ),
                    if (transitionsToNextSection) ...[
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        key: const ValueKey('flipbook-next-section-btn'),
                        onPressed: () => _turnTo(index + 1),
                        icon: const Icon(Icons.quiz_outlined, size: 20),
                        label: Text(
                          _nextSectionLabel(nextEntry.section),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ] else if (!isLast && nextEntry is _VideoPage) ...[
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () => _turnTo(index + 1),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                        label: const Text(
                          'Video Berikutnya',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ] else if (isLast) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: widget.onFinished,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Selesai Membaca',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
    }
  }

  Future<void> _showCompanionVideoDialog(
    BuildContext context, {
    required TopicModel topic,
    required TopicVideoModel video,
  }) async {
    if (_isCompanionModalOpen) return;
    _isCompanionModalOpen = true;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          topic.title.trim().isNotEmpty
                              ? topic.title.trim()
                              : 'Video Pendamping',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.textPrimaryDark
                                : AppTheme.primary900,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup video',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TopicVideoPlayer(
                    videoId: video.youtubeVideoId ?? '',
                    embedUrl: video.youtubeEmbedUrl,
                    title: topic.title,
                    description: video.description ?? topic.materialDescription,
                    showHeader: false,
                    showEmptyDescription: false,
                    infoPadding: const EdgeInsets.only(top: 12),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      _isCompanionModalOpen = false;
    }
  }

  void _showPdfDescriptionSheet(
    BuildContext context, {
    required String title,
    required String description,
  }) async {
    if (_isCompanionModalOpen) return;
    _isCompanionModalOpen = true;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title.trim().isNotEmpty ? title.trim() : 'Catatan Materi',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimaryDark
                          : AppTheme.primary900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    description,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.55,
                      color: isDark
                          ? AppTheme.textSecondaryDark
                          : AppTheme.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      _isCompanionModalOpen = false;
    }
  }
}
