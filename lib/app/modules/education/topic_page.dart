import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import 'education_controller.dart';
import 'widgets/topic_flipbook.dart';
import 'widgets/topic_video_player.dart';

class TopicPage extends GetView<EducationController> {
  const TopicPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments is Map ? Get.arguments as Map : {};
    final int moduleId = args['moduleId'] is int ? args['moduleId'] as int : 1;
    final int topicId = args['topicId'] is int ? args['topicId'] as int : 1;
    final List<int> topicIds = args['topicIds'] is List
        ? (args['topicIds'] as List).whereType<int>().toList()
        : const <int>[];
    final String subchapterCodeArg = args['subchapterCode'] is String
        ? (args['subchapterCode'] as String).trim()
        : '';
    final bool isUnified = args['unified'] == true;
    final LessonSection? initialSection = args['initialSection'] is LessonSection
        ? args['initialSection'] as LessonSection
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          subchapterCodeArg.isNotEmpty
              ? 'Subbab $subchapterCodeArg'
              : 'Materi Pembelajaran',
        ),
        leading: IconButton(
          tooltip: 'Kembali ke modul',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            Get.back();
            controller.refreshAllProgress(moduleId);
          },
        ),
      ),
      body: Obx(() {
        final activeModule = controller.currentModule.value;
        final topicLock = controller.topicLockReason.value;
        final needsPretest =
            topicLock == ModuleLockReason.pretestRequired ||
            (activeModule != null &&
                activeModule.id == moduleId &&
                (activeModule.isLockedForPretest ||
                    (!activeModule.isLocked &&
                        !activeModule.hasPretest &&
                        !controller
                            .effectivePretestStatus
                            .hasCompletedPretest)));
        final lockedByPreviousModule =
            topicLock == ModuleLockReason.previousModuleIncomplete ||
            (activeModule != null &&
                activeModule.id == moduleId &&
                activeModule.isLockedForPreviousModule);

        if (needsPretest) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final lockMsg = controller.topicLockMessage.value.trim();
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: isDark
                            ? AppTheme.primary200
                            : AppTheme.primary700,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pre-Test Diperlukan',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lockMsg.isNotEmpty
                            ? lockMsg
                            : 'Selesaikan Pre-Test awal satu kali terlebih dahulu sebelum membaca materi ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () {
                          controller.fetchPretest(moduleId);
                          Get.offNamed(
                            Routes.EDUCATION_PRETEST,
                            arguments: moduleId,
                          );
                        },
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Mulai Pre-Test Sekarang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (lockedByPreviousModule) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final reqNum =
              controller.topicRequiredModuleNumber.value ??
              activeModule?.effectiveRequiredModuleNumber ??
              1;
          final reqId =
              controller.topicRequiredModuleId.value ??
              activeModule?.requiredModuleId ??
              controller.resolvedModules
                  .firstWhereOrNull((m) => m.moduleNumber == reqNum)
                  ?.id;
          final lockMsg = controller.topicLockMessage.value.trim();

          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    key: const ValueKey('topic-previous-module-lock-view'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: isDark
                            ? AppTheme.primary200
                            : AppTheme.primary700,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Modul Masih Terkunci',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lockMsg.isNotEmpty
                            ? lockMsg
                            : 'Selesaikan seluruh subbab pada Modul $reqNum terlebih dahulu sebelum membaca materi ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (reqId != null && reqId > 0)
                        ElevatedButton.icon(
                          onPressed: () {
                            controller.fetchModuleDetail(reqId);
                            Get.offNamed(
                              Routes.EDUCATION_MODULE_DETAIL,
                              arguments: reqId,
                            );
                          },
                          icon: const Icon(Icons.menu_book_rounded),
                          label: Text('Buka Modul $reqNum'),
                        )
                      else
                        ElevatedButton(
                          onPressed: () => Get.back(),
                          child: const Text('Kembali ke Modul'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final unifiedTopics = controller.unifiedTopics.toList();
        final singleTopic = controller.currentTopic.value;
        final activeTopics = unifiedTopics.isNotEmpty
            ? unifiedTopics
            : (singleTopic != null ? [singleTopic] : const <TopicModel>[]);
        final primaryTopic = activeTopics.isNotEmpty ? activeTopics.first : null;

        final resolvedTopicId = (primaryTopic != null && primaryTopic.id > 0)
            ? primaryTopic.id
            : topicId;

        final resolvedQuizzes = <UnifiedTopicQuizEntry>[];
        if (controller.unifiedTopicQuizzes.isNotEmpty) {
          resolvedQuizzes.addAll(controller.unifiedTopicQuizzes);
        } else {
          final fallbackQuiz =
              controller.currentTopicQuiz.value ?? primaryTopic?.quiz;
          if (fallbackQuiz != null && fallbackQuiz.questions.isNotEmpty) {
            resolvedQuizzes.add(
              UnifiedTopicQuizEntry(
                topicId: resolvedTopicId,
                topicCode: primaryTopic?.topicCode ?? '',
                topicTitle: primaryTopic?.title ?? '',
                quiz: fallbackQuiz,
              ),
            );
          } else {
            for (final item in activeTopics) {
              if (item.quiz != null && item.quiz!.questions.isNotEmpty) {
                resolvedQuizzes.add(
                  UnifiedTopicQuizEntry(
                    topicId: item.id > 0 ? item.id : resolvedTopicId,
                    topicCode: item.topicCode,
                    topicTitle: item.title,
                    quiz: item.quiz!,
                  ),
                );
              }
            }
          }
        }

        // Observe per-topic quiz state maps so Obx rebuilds on selection/submit.
        final answersByTopic = <int, Map<String, String>>{
          for (final entry in controller.topicQuizAnswersByTopic.entries)
            entry.key: Map<String, String>.from(entry.value),
        };
        final resultsByTopic = Map<int, TopicQuizAttemptResult>.from(
          controller.topicQuizResultsByTopic,
        );
        final submittingIds = Set<int>.from(controller.submittingQuizTopicIds);
        final errorsByTopic = Map<int, String>.from(
          controller.topicQuizSubmitErrorsByTopic,
        );
        final singleAnswers = Map<String, String>.from(
          controller.topicQuizAnswers,
        );
        final singleResult = controller.topicQuizResult.value;
        final singleSubmitting = controller.isSubmittingTopicQuiz.value;
        final singleSubmitError = controller.topicQuizSubmitError.value;
        final quizError = controller.topicQuizError.value;
        final loadWarning = controller.topicLoadWarning.value;
        final activeCode = controller.activeSubchapterCode.value;
        final effectiveSubchapterCode = subchapterCodeArg.isNotEmpty
            ? subchapterCodeArg
            : activeCode;

        void retryLoad() {
          if (topicIds.length > 1) {
            controller.fetchSubchapter(
              moduleId,
              topicIds,
              subchapterCode: effectiveSubchapterCode,
            );
          } else if (isUnified) {
            controller.fetchUnifiedModuleContent(moduleId);
          } else {
            controller.fetchTopic(moduleId, topicId);
          }
        }

        return StateView(
          isLoading: controller.isLoading.value,
          errorMessage: controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: primaryTopic == null,
          emptyMessage: 'Materi tidak ditemukan.',
          onRetry: retryLoad,
          child: primaryTopic == null
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    if (loadWarning.isNotEmpty)
                      _buildQuizErrorBanner(
                        context,
                        bannerKey: const ValueKey('topic-partial-load-banner'),
                        message: loadWarning,
                        actionLabel: 'Muat Ulang',
                        onRetry: retryLoad,
                      ),
                    if (quizError.isNotEmpty)
                      _buildQuizErrorBanner(
                        context,
                        bannerKey: const ValueKey('topic-quiz-error-banner'),
                        message: quizError,
                        actionLabel: 'Muat Kuis',
                        onRetry: () =>
                            isUnified ||
                                activeTopics.length > 1 ||
                                topicIds.length > 1
                            ? controller.retryUnifiedQuizzes(moduleId)
                            : controller.fetchTopicQuiz(
                                moduleId,
                                resolvedTopicId,
                              ),
                      ),
                    Expanded(
                      child: _buildTopic(
                        activeTopics,
                        primaryTopic: primaryTopic,
                        moduleTitle: isUnified
                            ? activeModule?.title
                            : (effectiveSubchapterCode.isNotEmpty &&
                                      activeTopics.length > 1
                                  ? 'Subbab $effectiveSubchapterCode'
                                  : null),
                        initialSection: initialSection,
                        quizzes: resolvedQuizzes,
                        moduleId: moduleId,
                        singleAnswers: singleAnswers,
                        singleResult: singleResult,
                        singleSubmitting: singleSubmitting,
                        singleSubmitError: singleSubmitError,
                        answersByTopic: answersByTopic,
                        resultsByTopic: resultsByTopic,
                        submittingIds: submittingIds,
                        errorsByTopic: errorsByTopic,
                        onFinished: () {
                          Get.back();
                          controller.refreshAllProgress(moduleId);
                        },
                      ),
                    ),
                  ],
                ),
        );
      }),
    );
  }

  Widget _buildQuizErrorBanner(
    BuildContext context, {
    Key? bannerKey,
    required String message,
    String actionLabel = 'Muat Kuis',
    required VoidCallback onRetry,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      key: bannerKey,
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: const Size(88, 44),
                foregroundColor: colorScheme.onErrorContainer,
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopic(
    List<TopicModel> topics, {
    required TopicModel primaryTopic,
    required String? moduleTitle,
    required LessonSection? initialSection,
    required List<UnifiedTopicQuizEntry> quizzes,
    required int moduleId,
    required Map<String, String> singleAnswers,
    required TopicQuizAttemptResult? singleResult,
    required bool singleSubmitting,
    required String singleSubmitError,
    required Map<int, Map<String, String>> answersByTopic,
    required Map<int, TopicQuizAttemptResult> resultsByTopic,
    required Set<int> submittingIds,
    required Map<int, String> errorsByTopic,
    required VoidCallback onFinished,
  }) {
    final isSingleVideoOnly =
        topics.length == 1 &&
        !primaryTopic.hasPdfSource &&
        primaryTopic.hasVideoSource &&
        quizzes.isEmpty;

    if (!isSingleVideoOnly) {
      final usePerTopicQuizState = quizzes.length > 1;
      return TopicFlipbook(
        key: ValueKey(topics.map((t) => '${t.id}').join('|')),
        topic: primaryTopic,
        topics: topics,
        moduleTitle: moduleTitle,
        initialSection: initialSection,
        quizzes: quizzes,
        quizAnswers: singleAnswers,
        quizResult: singleResult,
        isSubmittingQuiz: singleSubmitting,
        quizSubmitError: singleSubmitError,
        quizAnswersByTopic: usePerTopicQuizState ? answersByTopic : null,
        quizResultsByTopic: usePerTopicQuizState ? resultsByTopic : null,
        submittingQuizTopicIds: usePerTopicQuizState ? submittingIds : null,
        quizSubmitErrorsByTopic: usePerTopicQuizState ? errorsByTopic : null,
        onSelectQuizAnswerForTopic: (tId, qId, answer) =>
            controller.selectQuizAnswerForTopic(tId, qId, answer),
        onSubmitQuizForTopic: (tId) =>
            controller.submitTopicQuiz(moduleId, tId),
        onRetryQuizForTopic: controller.resetQuizForTopic,
        onFinished: onFinished,
      );
    }

    final reading = topicBookPages(primaryTopic.contentHtml).join('\n\n');
    final description = primaryTopic.materialDescription?.trim() ?? '';
    final showReading = reading.isNotEmpty && reading != description;

    return SafeArea(
      key: ObjectKey(primaryTopic),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (constraints.maxHeight * 16 / 9).clamp(320.0, 960.0),
              ),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  TopicVideoPlayer(
                    videoId: primaryTopic.youtubeVideoId ?? '',
                    embedUrl: primaryTopic.youtubeEmbedUrl,
                    topicCode: primaryTopic.topicCode,
                    title: primaryTopic.title,
                    description: description.isEmpty ? null : description,
                    showEmptyDescription: !showReading,
                  ),
                  if (showReading)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      child: SelectableText(
                        reading,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: isDark
                              ? AppTheme.textPrimaryDark
                              : AppTheme.textPrimaryLight,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: Center(
                      child: FilledButton(
                        onPressed: onFinished,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(180, 48),
                        ),
                        child: const Text(
                          'Selesai Menonton',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
