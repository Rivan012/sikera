import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import 'education_controller.dart';
import 'widgets/test_question_pager.dart';

class PretestPage extends GetView<EducationController> {
  const PretestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final int? moduleId = Get.arguments is int ? Get.arguments as int : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Pre-Test Awal')),
      body: Obx(() {
        if (!controller.isLoading.value &&
            controller.questions.isEmpty &&
            controller.isPretestAlreadyCompleted.value) {
          final status = controller.effectivePretestStatus;
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    key: const ValueKey('pretest-already-completed-view'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 48,
                        color: isDark
                            ? const Color(0xFF4ADE80)
                            : AppTheme.success,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pre-Test Awal Sudah Selesai',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        status.score != null
                            ? 'Pre-Test awal hanya dapat dikerjakan satu kali (Skor: ${status.score}/100). Silakan lanjutkan mempelajari modul yang tersedia.'
                            : 'Pre-Test awal hanya dapat dikerjakan satu kali. Silakan lanjutkan mempelajari modul yang tersedia.',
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
                      ElevatedButton(
                        onPressed: () => Get.back(),
                        child: const Text('Kembali ke Materi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return StateView(
          isLoading: controller.isLoading.value,
          errorMessage: controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : null,
          isEmpty: controller.questions.isEmpty,
          emptyMessage: 'Soal Pre-Test belum tersedia.',
          onRetry: () => controller.fetchPretest(moduleId),
          child: TestQuestionPager(
            questions: controller.questions.toList(),
            answers: Map.of(controller.answers),
            isSubmitting: controller.isSubmitting.value,
            onAnswer: (id, answer) => controller.answers[id] = answer,
            onSubmit: () => controller.submitPretest(moduleId),
          ),
        );
      }),
    );
  }
}
