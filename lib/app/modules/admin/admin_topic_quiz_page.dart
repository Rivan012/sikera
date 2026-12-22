import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_view.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/module_model.dart';
import '../../routes/app_pages.dart';
import 'admin_assessment_controller.dart';

class AdminTopicQuizPage extends StatefulWidget {
  const AdminTopicQuizPage({super.key, this.standalone = true});

  final bool standalone;

  @override
  State<AdminTopicQuizPage> createState() => _AdminTopicQuizPageState();
}

class _AdminTopicQuizPageState extends State<AdminTopicQuizPage> {
  late final AdminAssessmentController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AdminAssessmentController>()
        ? Get.find<AdminAssessmentController>()
        : Get.put(AdminAssessmentController());
    if (controller.modules.isEmpty && !controller.isLoadingModules.value) {
      controller.loadTopicQuizTab();
    } else if (controller.selectedQuizModule != null &&
        controller.topicQuizTopics.isEmpty &&
        !controller.isLoadingQuizTopics.value &&
        controller.quizTopicsError.value.isEmpty) {
      controller.selectQuizModule(controller.selectedQuizModule!.id);
    }
  }

  void _openQuizForm({
    required DashboardModuleModel module,
    required TopicModel topic,
    TopicQuizModel? existingQuiz,
  }) {
    controller.topicQuizFormError.value = '';
    Get.toNamed(
      Routes.ADMIN_TOPIC_QUIZ_FORM,
      arguments: {
        'moduleId': module.id,
        'moduleTitle': module.title,
        'topicId': topic.id,
        'topicLabel': '${topic.topicCode} · ${topic.title}',
        'quiz': existingQuiz,
      },
    );
  }

  void _confirmDelete(
    BuildContext context, {
    required int moduleId,
    required TopicModel topic,
  }) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus kuis materi?'),
        content: Text(
          'Kuis pada submateri ${topic.topicCode} akan dihapus dan tidak lagi tampil bagi mahasiswa.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () {
              Get.back();
              controller.deleteAdminTopicQuiz(
                moduleId: moduleId,
                topicId: topic.id,
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kuis Materi'),
        automaticallyImplyLeading: widget.standalone,
      ),
      body: Obx(() {
        final modules = controller.modules;
        final selectedModule = controller.selectedQuizModule;

        return StateView(
          isLoading: controller.isLoadingModules.value && modules.isEmpty,
          loadingMessage: 'Memuat daftar modul...',
          errorMessage: controller.modulesError.value.isNotEmpty
              ? controller.modulesError.value
              : null,
          isEmpty: modules.isEmpty,
          emptyIcon: Icons.library_books_outlined,
          emptyMessage:
              'Belum ada modul tersedia. Tambahkan modul terlebih dahulu untuk mengelola kuis materi.',
          onRetry: () => controller.loadTopicQuizTab(forceRefresh: true),
          child: selectedModule == null
              ? const SizedBox.shrink()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final useTwoPane =
                        constraints.maxWidth >= 760 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 18;
                    if (useTwoPane) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 280,
                            child: _buildModuleSidebar(
                              modules: modules,
                              selected: selectedModule,
                              isDark: isDark,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: isDark
                                ? AppTheme.borderDark
                                : AppTheme.borderLight,
                          ),
                          Expanded(
                            child: Obx(
                              () => _buildQuizWorkspace(
                                context,
                                modules: modules,
                                module: selectedModule,
                                isDark: isDark,
                                showMobileModuleSelector: false,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Obx(
                      () => _buildQuizWorkspace(
                        context,
                        modules: modules,
                        module: selectedModule,
                        isDark: isDark,
                        showMobileModuleSelector: true,
                      ),
                    );
                  },
                ),
        );
      }),
    );
  }

  Widget _buildModuleSidebar({
    required List<DashboardModuleModel> modules,
    required DashboardModuleModel selected,
    required bool isDark,
  }) {
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return ColoredBox(
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Pilih Modul (${modules.length})',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (final module in modules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: module.id == selected.id
                    ? (isDark
                          ? AppTheme.softAccentSurfaceDark
                          : AppTheme.primary50)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('admin-quiz-module-${module.id}'),
                  onTap: () => controller.selectQuizModule(module.id),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: module.id == selected.id
                            ? (isDark
                                  ? AppTheme.primary500
                                  : AppTheme.primary700)
                            : (isDark
                                  ? AppTheme.borderDark
                                  : AppTheme.borderLight),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modul ${module.moduleNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: module.id == selected.id
                                ? (isDark
                                      ? AppTheme.primary200
                                      : AppTheme.primary900)
                                : secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          module.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: module.id == selected.id
                                ? FontWeight.w700
                                : FontWeight.w500,
                            height: 1.3,
                            color: headingColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuizWorkspace(
    BuildContext context, {
    required List<DashboardModuleModel> modules,
    required DashboardModuleModel module,
    required bool isDark,
    required bool showMobileModuleSelector,
  }) {
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final topics = controller.topicQuizTopics;
    final selectedTopic = controller.selectedQuizTopic;
    final quiz = controller.adminTopicQuiz.value;

    return RefreshIndicator(
      color: AppTheme.primary700,
      onRefresh: () => controller.selectQuizModule(module.id, forceRefresh: true),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (showMobileModuleSelector) ...[
                Text(
                  'Pilih Modul',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in modules)
                      ChoiceChip(
                        key: ValueKey('admin-quiz-module-${item.id}'),
                        label: Text('Modul ${item.moduleNumber}'),
                        selected: item.id == module.id,
                        onSelected: (_) => controller.selectQuizModule(item.id),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        selectedColor: isDark
                            ? AppTheme.softAccentSurfaceDark
                            : AppTheme.primary50,
                        backgroundColor: isDark
                            ? AppTheme.surfaceDark
                            : AppTheme.surfaceLight,
                        side: BorderSide(
                          color: item.id == module.id ? accent : borderColor,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Modul ${module.moduleNumber}: ${module.title}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 12),
              if (controller.isLoadingQuizTopics.value)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (controller.quizTopicsError.value.isNotEmpty)
                _buildErrorCard(
                  context,
                  message: controller.quizTopicsError.value,
                  onRetry: () =>
                      controller.selectQuizModule(module.id, forceRefresh: true),
                  isDark: isDark,
                )
              else if (topics.isEmpty)
                _buildNoticeCard(
                  context,
                  icon: Icons.menu_book_outlined,
                  title: 'Belum ada submateri',
                  description:
                      'Tambahkan submateri pada modul ini sebelum mengatur kuis materi.',
                  isDark: isDark,
                )
              else ...[
                Text(
                  'Submateri',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: secondaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  key: const ValueKey('admin-quiz-topic-dropdown'),
                  initialValue: selectedTopic?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    hintText: 'Pilih submateri',
                  ),
                  items: topics
                      .map(
                        (topic) => DropdownMenuItem<int>(
                          value: topic.id,
                          child: Text(
                            '${topic.topicCode} · ${topic.title}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      controller.selectQuizTopic(value);
                    }
                  },
                ),
                const SizedBox(height: 20),
                if (selectedTopic != null) ...[
                  if (controller.isLoadingTopicQuiz.value)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('Memuat kuis materi...'),
                          ],
                        ),
                      ),
                    )
                  else if (controller.topicQuizError.value.isNotEmpty)
                    _buildErrorCard(
                      context,
                      message: controller.topicQuizError.value,
                      onRetry: () => controller.fetchAdminTopicQuiz(
                        module.id,
                        selectedTopic.id,
                      ),
                      isDark: isDark,
                    )
                  else if (quiz == null || quiz.questions.isEmpty)
                    _buildEmptyQuizState(
                      context,
                      module: module,
                      topic: selectedTopic,
                      isDark: isDark,
                    )
                  else
                    _buildLoadedQuizState(
                      context,
                      module: module,
                      topic: selectedTopic,
                      quiz: quiz,
                      isDark: isDark,
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyQuizState(
    BuildContext context, {
    required DashboardModuleModel module,
    required TopicModel topic,
    required bool isDark,
  }) {
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 36,
            color: isDark ? AppTheme.primary200 : AppTheme.primary700,
          ),
          const SizedBox(height: 12),
          Text(
            'Submateri ini belum memiliki kuis materi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan pertanyaan dan pilih posisi tampil kuis di awal, tengah, atau akhir materi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: secondaryColor),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            key: const ValueKey('admin-create-topic-quiz-btn'),
            onPressed: () => _openQuizForm(module: module, topic: topic),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Buat Kuis Materi'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadedQuizState(
    BuildContext context, {
    required DashboardModuleModel module,
    required TopicModel topic,
    required TopicQuizModel quiz,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final successColor = isDark ? const Color(0xFF6EE7B7) : AppTheme.success;
    final successBg = isDark ? const Color(0xFF0F2E28) : AppTheme.successLight;
    final isDeleting = controller.isDeletingTopicQuiz.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.softAccentSurfaceDark
                            : AppTheme.primary50,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        'Posisi: ${quiz.position.label}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: headingColor,
                        ),
                      ),
                    ),
                    Text(
                      '${quiz.questions.length} pertanyaan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      key: const ValueKey('admin-edit-topic-quiz-btn'),
                      onPressed: isDeleting
                          ? null
                          : () => _openQuizForm(
                              module: module,
                              topic: topic,
                              existingQuiz: quiz,
                            ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(140, 44),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Kuis'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('admin-delete-topic-quiz-btn'),
                      onPressed: isDeleting
                          ? null
                          : () => _confirmDelete(
                              context,
                              moduleId: module.id,
                              topic: topic,
                            ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(140, 44),
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(
                          color: theme.colorScheme.error.withValues(alpha: 0.7),
                          width: 1.2,
                        ),
                      ),
                      icon: isDeleting
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.error,
                              ),
                            )
                          : const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(isDeleting ? 'Menghapus...' : 'Hapus Kuis'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < quiz.questions.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Card(
            key: ValueKey('admin-topic-quiz-question-$i'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          color: accent,
                        ),
                      ),
                      if (quiz.questions[i].correctAnswer != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: successBg,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSm,
                            ),
                          ),
                          child: Text(
                            'Kunci: ${quiz.questions[i].correctAnswer}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: successColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    quiz.questions[i].questionText,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final opt in quiz.questions[i].options)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color:
                            opt.label.trim().toUpperCase() ==
                                (quiz.questions[i].correctAnswer ?? '')
                            ? successBg
                            : (isDark
                                  ? AppTheme.elevatedSurfaceDark
                                  : AppTheme.pocketSurfaceLight),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        '${opt.label}. ${opt.text}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: headingColor,
                        ),
                      ),
                    ),
                  if (quiz.questions[i].explanation != null &&
                      quiz.questions[i].explanation!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Penjelasan: ${quiz.questions[i].explanation!}',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildErrorCard(
    BuildContext context, {
    required String message,
    required VoidCallback onRetry,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: TextStyle(
              fontSize: 13.5,
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 44),
              ),
              child: const Text('Coba Lagi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required bool isDark,
  }) {
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: secondaryColor),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: secondaryColor),
          ),
        ],
      ),
    );
  }
}
