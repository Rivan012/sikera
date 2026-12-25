import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import 'education_controller.dart';
import 'widgets/test_question_pager.dart';

class PosttestPage extends GetView<EducationController> {
  const PosttestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final bool isGlobal =
        args == null || (args is Map && args['global'] == true);
    final int moduleId = args is int
        ? args
        : (args is Map && args['moduleId'] is int
              ? args['moduleId'] as int
              : 1);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(isGlobal ? 'Post-Test Akhir' : 'Post-Test Modul'),
      ),
      body: Obx(() {
        if (isGlobal &&
            !controller.isLoading.value &&
            controller.questions.isEmpty &&
            controller.isPosttestAlreadyCompleted.value) {
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    key: const ValueKey('posttest-already-completed-view'),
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
                        'Post-Test Akhir Sudah Selesai',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Post-Test Akhir hanya dapat dikerjakan satu kali.',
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
          emptyMessage: 'Soal Post-Test belum tersedia.',
          onRetry: () => isGlobal
              ? controller.fetchGlobalPosttest()
              : controller.fetchPosttest(moduleId),
          child: TestQuestionPager(
            questions: controller.questions.toList(),
            answers: Map.of(controller.answers),
            isSubmitting: controller.isSubmitting.value,
            onAnswer: (id, answer) => controller.answers[id] = answer,
            onSubmit: () => isGlobal
                ? controller.submitGlobalPosttest()
                : controller.submitPosttest(moduleId),
          ),
        );
      }),
    );
  }
}
