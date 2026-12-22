import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/completion_flip_card.dart';
import '../../routes/app_pages.dart';
import '../main_nav/main_nav_controller.dart';
import 'education_controller.dart';

class ResultPage extends GetView<EducationController> {
  const ResultPage({super.key});

  void _returnToHome() {
    Get.find<MainNavController>().changeTab(0);
    Get.until((route) => route.settings.name == Routes.HOME);
  }

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments is Map ? Get.arguments as Map : {};
    final bool isPretest = args['isPretest'] == true;
    final bool isGlobalPosttest = args['isGlobalPosttest'] == true;
    final data = args['data'] is Map ? args['data'] as Map : {};

    final rawScore = isPretest
        ? (data['score'] ?? data['pretest_score'])
        : (data['score'] ?? data['posttest_score']);
    final hasScore = rawScore != null && rawScore.toString().trim().isNotEmpty;
    final scoreLabel = hasScore ? '$rawScore / 100' : '-';
    final pretestScore = data['pretest_score'];
    final posttestScore = data['posttest_score'];
    final nGain = data['n_gain_score'];
    final category = data['effectiveness_category']?.toString();
    final pointsEarned = data['points_earned'];
    final hasPoints =
        pointsEarned != null && pointsEarned.toString().trim().isNotEmpty;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final accent = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final pointsColor = isDark
        ? const Color(0xFF4ADE80)
        : AppTheme.statusSuccess;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPretest
              ? 'Hasil Pre-Test'
              : isGlobalPosttest
              ? 'Hasil Post-Test Akhir'
              : 'Hasil Evaluasi Post-Test',
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CompletionFlipCard(
                        key: ValueKey(
                          'result-flip-${isPretest ? 'pre' : (isGlobalPosttest ? 'global-post' : 'post')}',
                        ),
                        frontIcon: isPretest
                            ? Icons.assignment_turned_in_rounded
                            : Icons.workspace_premium_rounded,
                        frontEyebrow: isPretest
                            ? 'Pre-Test Modul'
                            : isGlobalPosttest
                            ? 'Evaluasi Akhir'
                            : 'Post-Test Modul',
                        frontTitle: isPretest
                            ? 'Pre-Test Selesai!'
                            : isGlobalPosttest
                            ? 'Post-Test Akhir Selesai!'
                            : 'Post-Test Selesai!',
                        frontSubtitle: 'Membuka hasil nilaimu...',
                        accentColor: isDark
                            ? AppTheme.primary500
                            : AppTheme.primary700,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        backChild: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isPretest
                                  ? 'Skor Pre-Test'
                                  : isGlobalPosttest
                                  ? 'Skor Post-Test Akhir'
                                  : 'Skor Evaluasi Akhir',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Semantics(
                              label: isPretest
                                  ? 'Nilai Pre-Test $scoreLabel'
                                  : 'Nilai Post-Test $scoreLabel',
                              child: Text(
                                scoreLabel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                  color: headingColor,
                                ),
                              ),
                            ),
                            if (!isPretest && nGain != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.elevatedSurfaceDark
                                      : Colors.white.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  'N-Gain: $nGain (${category ?? '-'})',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Text(
                              isPretest
                                  ? 'Pre-Test Selesai'
                                  : isGlobalPosttest
                                  ? 'Post-Test Akhir Selesai'
                                  : 'Modul Telah Diselesaikan',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: headingColor,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isPretest
                                  ? 'Akses submateri telah dibuka. Silakan pelajari materi yang tersedia.'
                                  : isGlobalPosttest
                                  ? 'Anda telah menyelesaikan seluruh modul dan Post-Test Akhir SIKERA.'
                                  : 'Anda telah menyelesaikan seluruh materi dan post-test modul ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Detail Nilai Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18.0),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Flexible(
                                    child: Text(
                                      'Nilai Diperoleh',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    scoreLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                              if (!isPretest && pretestScore != null) ...[
                                const Divider(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'Nilai Pre-Test',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$pretestScore / 100',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'Nilai Post-Test',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$posttestScore / 100',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                if (nGain != null) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Flexible(
                                        child: Text(
                                          'Skor N-Gain',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$nGain (${category ?? '-'})',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppTheme.primary200
                                              : AppTheme.primary700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                              if (hasPoints) ...[
                                const Divider(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'Poin Kaspro Didapat',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '+$pointsEarned Poin',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: pointsColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      ElevatedButton.icon(
                        icon: Icon(
                          isPretest
                              ? Icons.menu_book_rounded
                              : Icons.home_rounded,
                        ),
                        onPressed: () {
                          final int moduleId = args['moduleId'] is int
                              ? args['moduleId'] as int
                              : (int.tryParse(
                                      args['moduleId']?.toString() ?? '',
                                    ) ??
                                    0);
                          controller.refreshAllProgress(
                            moduleId > 0 ? moduleId : null,
                          );
                          if (isPretest && moduleId > 0) {
                            controller.fetchModuleDetail(moduleId);
                            Get.offNamed(
                              Routes.EDUCATION_MODULE_DETAIL,
                              arguments: moduleId,
                            );
                          } else {
                            _returnToHome();
                          }
                        },
                        label: Text(
                          isPretest
                              ? 'Lanjut ke Materi Modul'
                              : 'Kembali ke Beranda',
                        ),
                      ),
                      if (isPretest) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            controller.refreshAllProgress();
                            _returnToHome();
                          },
                          child: const Text('Kembali ke Beranda'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
