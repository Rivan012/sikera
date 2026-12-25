import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/completion_flip_card.dart';
import '../../../data/models/module_model.dart';

/// Embedded quiz page rendered inside [TopicFlipbook] or topic learning views.
class TopicQuizPageView extends StatelessWidget {
  final TopicQuizModel quiz;
  final Map<String, String> answers;
  final TopicQuizAttemptResult? result;
  final bool isSubmitting;
  final String? submitError;
  final bool isLast;
  final String titleLabel;
  final String? subtitleLabel;
  final String continueLabel;
  final bool showPositionInBadge;
  final void Function(String questionId, String answer) onSelectAnswer;
  final VoidCallback onSubmit;
  final VoidCallback? onRetry;
  final VoidCallback? onContinueReading;
  final VoidCallback onFinished;

  const TopicQuizPageView({
    super.key,
    required this.quiz,
    required this.answers,
    required this.result,
    required this.isSubmitting,
    this.submitError,
    required this.isLast,
    this.titleLabel = 'Kuis Materi',
    this.subtitleLabel,
    this.continueLabel = 'Lanjut Baca',
    this.showPositionInBadge = false,
    required this.onSelectAnswer,
    required this.onSubmit,
    this.onRetry,
    this.onContinueReading,
    required this.onFinished,
  });

  String _optionTextFor(TopicQuizQuestionModel question, String label) {
    final normalized = label.trim().toUpperCase();
    for (final option in question.options) {
      if (option.label.trim().toUpperCase() == normalized) {
        return '${option.label}. ${option.text}';
      }
    }
    return normalized;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final padding = MediaQuery.sizeOf(context).width < 360 ? 16.0 : 22.0;

    return Container(
      key: ValueKey('topic-quiz-${quiz.id}-${quiz.position.apiValue}'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.quiz_outlined, size: 18, color: accent),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            titleLabel,
                            style: TextStyle(
                              color: accent,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.softAccentSurfaceDark
                            : AppTheme.primary50,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        showPositionInBadge
                            ? '${quiz.position.label} · ${quiz.questions.length} soal'
                            : '${quiz.questions.length} soal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: headingColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  result == null
                      ? (subtitleLabel?.trim().isNotEmpty == true
                            ? subtitleLabel!.trim()
                            : 'Uji pemahamanmu pada bagian ini')
                      : 'Hasil Kuis Materi',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: headingColor,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 14),
                Divider(color: borderColor),
                const SizedBox(height: 16),
                if (result != null)
                  _buildResultView(
                    context,
                    result: result!,
                    isDark: isDark,
                    headingColor: headingColor,
                    secondaryColor: secondaryColor,
                    borderColor: borderColor,
                  )
                else
                  _buildQuestionsView(
                    context,
                    isDark: isDark,
                    headingColor: headingColor,
                    secondaryColor: secondaryColor,
                    accent: accent,
                    borderColor: borderColor,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionsView(
    BuildContext context, {
    required bool isDark,
    required Color headingColor,
    required Color secondaryColor,
    required Color accent,
    required Color borderColor,
  }) {
    final theme = Theme.of(context);
    final errorText = submitError?.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < quiz.questions.length; i++) ...[
          if (i > 0) const SizedBox(height: 20),
          Builder(
            builder: (context) {
              final question = quiz.questions[i];
              final qId = question.id.toString();
              final selected = answers[qId];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pertanyaan ${i + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    question.questionText,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RadioGroup<String>(
                    groupValue: selected,
                    onChanged: (value) {
                      if (value != null && !isSubmitting) {
                        onSelectAnswer(qId, value);
                      }
                    },
                    child: Column(
                      children: [
                        for (final option in question.options)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: selected == option.label
                                  ? (isDark
                                        ? AppTheme.softAccentSurfaceDark
                                        : AppTheme.primary50)
                                  : (isDark
                                        ? AppTheme.elevatedSurfaceDark
                                        : AppTheme.pocketSurfaceLight),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                side: BorderSide(
                                  color: selected == option.label
                                      ? accent
                                      : borderColor,
                                  width: selected == option.label ? 1.5 : 1.0,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: RadioListTile<String>(
                                key: ValueKey(
                                  'topic-quiz-answer-$qId-${option.label}',
                                ),
                                value: option.label,
                                enabled: !isSubmitting,
                                activeColor: accent,
                                titleAlignment: ListTileTitleAlignment.top,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                title: Text(
                                  '${option.label}. ${option.text}',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    height: 1.4,
                                    fontWeight: selected == option.label
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: headingColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        if (errorText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorText,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton.icon(
          key: const ValueKey('topic-quiz-submit-btn'),
          onPressed: isSubmitting ? null : onSubmit,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          icon: isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 20),
          label: Text(
            isSubmitting ? 'Mengirim...' : 'Kirim Jawaban Kuis',
            textAlign: TextAlign.center,
          ),
        ),
        if (isLast) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            key: const ValueKey('topic-quiz-skip-finish-btn'),
            onPressed: isSubmitting ? null : onFinished,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            child: const Text('Selesai Membaca', textAlign: TextAlign.center),
          ),
        ],
      ],
    );
  }

  Widget _buildResultView(
    BuildContext context, {
    required TopicQuizAttemptResult result,
    required bool isDark,
    required Color headingColor,
    required Color secondaryColor,
    required Color borderColor,
  }) {
    final passedAll =
        result.totalQuestions > 0 &&
        result.correctAnswers >= result.totalQuestions;
    final successColor = isDark ? const Color(0xFF6EE7B7) : AppTheme.success;
    final successBg = isDark ? const Color(0xFF0F2E28) : AppTheme.successLight;
    final errorColor = isDark ? const Color(0xFFFCA5A5) : AppTheme.error;
    final errorBg = isDark ? const Color(0xFF3A1A1E) : AppTheme.errorLight;
    final infoBg = isDark
        ? AppTheme.softAccentSurfaceDark
        : AppTheme.primary50;
    final infoColor = isDark ? AppTheme.primary200 : AppTheme.primary700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: CompletionFlipCard(
            key: ValueKey('topic-quiz-result-flip-${quiz.id}'),
            frontIcon: Icons.quiz_rounded,
            frontEyebrow: titleLabel,
            frontTitle: 'Kuis Selesai!',
            frontSubtitle: 'Membuka hasil nilaimu...',
            frontImageAsset: 'assets/banner/quiz_flipcard_cover.jpg',
            accentColor: passedAll ? successColor : infoColor,
            backSurfaceColor: passedAll ? successBg : infoBg,
            backBorderColor: (passedAll ? successColor : infoColor).withValues(
              alpha: 0.45,
            ),
            padding: const EdgeInsets.all(18),
            backChild: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (passedAll ? successColor : infoColor).withValues(
                      alpha: 0.16,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    passedAll
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 26,
                    color: passedAll ? successColor : infoColor,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Skor: ${result.score}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${result.correctAnswers} dari ${result.totalQuestions} jawaban benar',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < quiz.questions.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final question = quiz.questions[i];
              final itemResult = _findQuestionResult(result, question, i);
              final isCorrect = itemResult?.isCorrect ?? false;
              final badgeColor = isCorrect ? successColor : errorColor;
              final badgeBg = isCorrect ? successBg : errorBg;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.elevatedSurfaceDark
                      : AppTheme.pocketSurfaceLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Pertanyaan ${i + 1}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: infoColor,
                          ),
                        ),
                        if (itemResult != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusSm,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isCorrect
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.highlight_off_rounded,
                                  size: 14,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    isCorrect ? 'Benar' : 'Perlu ditinjau',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      question.questionText,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        color: headingColor,
                      ),
                    ),
                    if (itemResult != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Jawaban Anda: ${_optionTextFor(question, itemResult.selectedAnswer)}',
                        style: TextStyle(fontSize: 13.5, color: secondaryColor),
                      ),
                      if (!isCorrect && itemResult.correctAnswer.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Jawaban benar: ${_optionTextFor(question, itemResult.correctAnswer)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: successColor,
                          ),
                        ),
                      ],
                      if (itemResult.explanation != null &&
                          itemResult.explanation!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSm,
                            ),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            'Penjelasan: ${itemResult.explanation!}',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: headingColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (onRetry != null)
              OutlinedButton.icon(
                key: const ValueKey('topic-quiz-retry-btn'),
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(136, 44),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Ulangi Kuis'),
              ),
            if (!isLast && onContinueReading != null)
              FilledButton.icon(
                key: const ValueKey('topic-quiz-continue-btn'),
                onPressed: onContinueReading,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(148, 44),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(continueLabel, textAlign: TextAlign.center),
              ),
            if (isLast)
              ElevatedButton(
                key: const ValueKey('topic-quiz-finish-btn'),
                onPressed: onFinished,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(164, 48),
                ),
                child: const Text('Selesai Membaca'),
              ),
          ],
        ),
      ],
    );
  }

  TopicQuizQuestionResult? _findQuestionResult(
    TopicQuizAttemptResult result,
    TopicQuizQuestionModel question,
    int index,
  ) {
    for (final item in result.results) {
      if (item.questionId == question.id) return item;
    }
    if (index >= 0 && index < result.results.length) {
      return result.results[index];
    }
    return null;
  }
}
