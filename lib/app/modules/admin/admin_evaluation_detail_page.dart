import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/admin_evaluation_model.dart';
import 'controllers/admin_evaluations_controller.dart';
import 'widgets/admin_ui_components.dart';

class AdminEvaluationDetailPage extends StatefulWidget {
  const AdminEvaluationDetailPage({super.key});

  @override
  State<AdminEvaluationDetailPage> createState() =>
      _AdminEvaluationDetailPageState();
}

class _AdminEvaluationDetailPageState extends State<AdminEvaluationDetailPage> {
  late final AdminEvaluationsController controller;
  late final int _evaluationId;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminEvaluationsController>()
        ? Get.find<AdminEvaluationsController>()
        : Get.put(AdminEvaluationsController());
    final args = Get.arguments is Map ? Get.arguments as Map : const {};
    _evaluationId = args['evaluationId'] as int? ?? 0;
    if (_evaluationId > 0) {
      controller.fetchEvaluationDetail(_evaluationId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Scaffold(
      appBar: AppBar(title: const Text('Lembar Jawaban Evaluasi')),
      body: Obx(() {
        final detail = controller.detail.value;
        return StateView(
          isLoading: controller.isLoadingDetail.value && detail == null,
          loadingMessage: 'Memuat detail lembar jawaban...',
          errorMessage:
              detail == null && controller.detailError.value.isNotEmpty
              ? controller.detailError.value
              : null,
          isEmpty: detail == null && !controller.isLoadingDetail.value,
          emptyIcon: Icons.description_outlined,
          emptyMessage: 'Detail lembar jawaban tidak ditemukan.',
          onRetry: _evaluationId > 0
              ? () => controller.fetchEvaluationDetail(_evaluationId)
              : null,
          child: detail == null
              ? const SizedBox.shrink()
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: [
                        _buildHeaderCard(
                          context,
                          detail,
                          isDark,
                          headingColor,
                          secondaryColor,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Rincian Per Butir Soal (${detail.questionItems.length})',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (detail.questionItems.isEmpty)
                          Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                'Belum ada rincian butir soal tersimpan untuk evaluasi ini.',
                                style: TextStyle(color: secondaryColor),
                              ),
                            ),
                          )
                        else
                          for (var i = 0; i < detail.questionItems.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            _buildQuestionItemCard(
                              context,
                              detail.questionItems[i],
                              isDark,
                              headingColor,
                              secondaryColor,
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    AdminEvaluationDetail detail,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final eval = detail.evaluation;
    final student = detail.student;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                  student?.name ?? eval.userName,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: headingColor,
                  ),
                ),
                AdminStatusTag(
                  label: '${eval.typeLabel} · ${eval.moduleLabel}',
                  tone: eval.isPostTest ? AdminTone.success : AdminTone.info,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                if ((student?.nim ?? eval.userNim) != null)
                  'NIM ${student?.nim ?? eval.userNim}',
                if ((student?.prodi ?? eval.userProdi) != null)
                  student?.prodi ?? eval.userProdi!,
                if (eval.submittedAtLabel != null) eval.submittedAtLabel!,
              ].join(' · '),
              style: TextStyle(fontSize: 13, color: secondaryColor),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AdminStatusTag(
                  label: 'Total Skor: ${eval.totalScore.toStringAsFixed(0)}',
                  tone: AdminTone.info,
                ),
                if (detail.comparisonScore != null)
                  AdminStatusTag(
                    label:
                        'Skor Pembanding: ${detail.comparisonScore!.toStringAsFixed(1)}',
                    tone: AdminTone.neutral,
                  ),
                if (detail.mcQuestionsCount > 0)
                  AdminStatusTag(
                    label:
                        'PG Benar: ${detail.mcCorrectCount}/${detail.mcQuestionsCount}',
                    tone: AdminTone.success,
                  ),
                if (detail.likertQuestionsCount > 0)
                  AdminStatusTag(
                    label:
                        'Poin Likert: ${detail.likertEarnedPoints}/${detail.likertMaxPoints}',
                    tone: AdminTone.warning,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionItemCard(
    BuildContext context,
    AdminEvaluationQuestionItem item,
    bool isDark,
    Color headingColor,
    Color secondaryColor,
  ) {
    final AdminTone statusTone;
    final String statusLabel;
    final IconData statusIcon;

    if (item.isLikert) {
      statusTone = AdminTone.info;
      statusLabel = item.earnedPoints != null
          ? 'Likert · ${item.earnedPoints}${item.maxPoints != null ? '/${item.maxPoints}' : ''} poin'
          : 'Skala Likert';
      statusIcon = Icons.tune_rounded;
    } else if (item.isCorrect == true) {
      statusTone = AdminTone.success;
      statusLabel = 'Benar';
      statusIcon = Icons.check_circle_outline_rounded;
    } else if (item.isCorrect == false) {
      statusTone = AdminTone.error;
      statusLabel = 'Salah';
      statusIcon = Icons.cancel_outlined;
    } else {
      statusTone = AdminTone.neutral;
      statusLabel = 'Tercatat';
      statusIcon = Icons.info_outline_rounded;
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                  'Butir ${item.number}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.primary200 : AppTheme.primary700,
                  ),
                ),
                AdminStatusTag(
                  label: statusLabel,
                  tone: statusTone,
                  icon: statusIcon,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.questionText,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.45,
                color: headingColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Jawaban mahasiswa: ${item.userAnswer ?? '-'}${item.userAnswerText != null ? ' (${item.userAnswerText})' : ''}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: headingColor,
              ),
            ),
            if (!item.isLikert && item.correctAnswer != null) ...[
              const SizedBox(height: 4),
              Text(
                'Kunci jawaban: ${item.correctAnswer}${item.correctAnswerText != null ? ' (${item.correctAnswerText})' : ''}',
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
            ],
            if (item.comparisonAnswer != null) ...[
              const SizedBox(height: 4),
              Text(
                'Jawaban pembanding: ${item.comparisonAnswer}${item.comparisonAnswerText != null ? ' (${item.comparisonAnswerText})' : ''}',
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
            ],
            if (item.explanation != null && item.explanation!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.elevatedSurfaceDark
                      : AppTheme.pocketSurfaceLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Text(
                  'Penjelasan: ${item.explanation}',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: secondaryColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
