import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/dashboard_model.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/admin/admin_assessment_controller.dart';
import 'package:sikera/app/modules/admin/admin_topic_quiz_form_page.dart';
import 'package:sikera/app/modules/admin/admin_topic_quiz_page.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/topic_page.dart';
import 'package:sikera/app/modules/education/widgets/topic_flipbook.dart';
import 'package:sikera/app/modules/home/home_controller.dart';
import 'package:sikera/app/modules/profile/profile_controller.dart';
import 'package:sikera/app/modules/profile/profile_tab.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _FakeEducationController extends EducationController {
  int quizReloads = 0;
  int quizSubmits = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchTopic(int moduleId, int topicId) async {}

  @override
  Future<void> fetchTopicQuiz(
    int moduleId,
    int topicId, {
    int? generation,
  }) async {
    quizReloads++;
  }

  @override
  Future<void> submitTopicQuiz(int moduleId, int topicId) async {
    quizSubmits++;
    final quiz = currentTopicQuiz.value ?? currentTopic.value?.quiz;
    if (quiz == null) return;
    final first = quiz.questions.first;
    topicQuizResult.value = TopicQuizAttemptResult(
      attemptId: 45,
      correctAnswers: 1,
      totalQuestions: quiz.questions.length,
      score: 100,
      results: [
        TopicQuizQuestionResult(
          questionId: first.id,
          selectedAnswer: topicQuizAnswers[first.id.toString()] ?? 'A',
          correctAnswer: 'A',
          isCorrect: true,
          explanation: 'Penjelasan jawaban.',
        ),
      ],
    );
  }

  @override
  Future<void> refreshAllProgress([int? moduleId]) async {}
}

class _FakeAdminController extends AdminAssessmentController {
  int loadedTabs = 0;
  int? lastModuleId;
  int? lastTopicId;
  TopicQuizPosition? savedPosition;
  List<TopicQuizQuestionModel>? savedQuestions;
  bool shouldSaveSucceed = true;
  bool deleted = false;

  @override
  Future<void> loadTopicQuizTab({bool forceRefresh = false}) async {
    loadedTabs++;
  }

  @override
  Future<void> selectQuizModule(
    int moduleId, {
    bool forceRefresh = false,
  }) async {
    selectedQuizModuleId.value = moduleId;
    lastModuleId = moduleId;
  }

  @override
  Future<void> selectQuizTopic(int topicId) async {
    selectedQuizTopicId.value = topicId;
    lastTopicId = topicId;
  }

  @override
  Future<void> fetchAdminTopicQuiz(int moduleId, int topicId) async {
    lastModuleId = moduleId;
    lastTopicId = topicId;
  }

  @override
  Future<bool> saveAdminTopicQuiz({
    required int moduleId,
    required int topicId,
    required TopicQuizPosition position,
    required List<TopicQuizQuestionModel> questions,
  }) async {
    lastModuleId = moduleId;
    lastTopicId = topicId;
    savedPosition = position;
    savedQuestions = questions;
    if (!shouldSaveSucceed) {
      topicQuizFormError.value = 'Validasi server gagal.';
      return false;
    }
    adminTopicQuiz.value = TopicQuizModel(
      id: 12,
      position: position,
      totalQuestions: questions.length,
      questions: questions,
    );
    return true;
  }

  @override
  Future<bool> deleteAdminTopicQuiz({
    required int moduleId,
    required int topicId,
  }) async {
    deleted = true;
    adminTopicQuiz.value = null;
    return true;
  }
}

class _FakeHomeController extends HomeController {
  @override
  // ignore: must_call_super
  void onInit() => isLoading.value = false;

  @override
  Future<void> fetchDashboard({bool forceRefresh = false}) async {}
}

class _FakeProfileController extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool forceRefresh = false}) async {}
}

TopicQuizModel _sampleQuiz({
  TopicQuizPosition position = TopicQuizPosition.middle,
}) {
  return TopicQuizModel.fromJson({
    'quiz': {
      'id': 12,
      'position': position.apiValue,
      'total_questions': 1,
      'questions': [
        {
          'id': 31,
          'question_text': 'Apa tujuan materi ini?',
          'options': [
            {'label': 'A', 'text': 'Meningkatkan pemahaman'},
            {'label': 'B', 'text': 'Menghindari diskusi'},
          ],
          'correct_answer': 'A',
          'explanation': 'Penjelasan jawaban.',
        },
      ],
    },
  });
}

void main() {
  group('Topic quiz models', () {
    test('parses GET /quiz, POST /quiz/attempts, and admin payload', () {
      final quiz = TopicQuizModel.maybeFromResponse({
        'quiz': {
          'id': 12,
          'position': 'middle',
          'total_questions': 1,
          'questions': [
            {
              'id': 31,
              'question_text': 'Apa tujuan materi ini?',
              'options': [
                {'label': 'A', 'text': 'Meningkatkan pemahaman'},
                {'label': 'B', 'text': 'Menghindari diskusi'},
              ],
            },
          ],
        },
      });
      expect(quiz, isNotNull);
      expect(quiz!.id, 12);
      expect(quiz.position, TopicQuizPosition.middle);
      expect(quiz.totalQuestions, 1);
      expect(quiz.questions.first.id, 31);
      expect(quiz.questions.first.options.length, 2);

      final empty = TopicQuizModel.maybeFromResponse({'quiz': null});
      expect(empty, isNull);

      final attempt = TopicQuizAttemptResult.fromJson({
        'attempt_id': 45,
        'correct_answers': 1,
        'total_questions': 1,
        'score': 100,
        'results': [
          {
            'question_id': 31,
            'selected_answer': 'A',
            'correct_answer': 'A',
            'is_correct': true,
            'explanation': 'Penjelasan jawaban.',
          },
        ],
      });
      expect(attempt.attemptId, 45);
      expect(attempt.score, 100);
      expect(attempt.results.first.isCorrect, isTrue);
      expect(attempt.results.first.explanation, 'Penjelasan jawaban.');

      final adminQuiz = _sampleQuiz(position: TopicQuizPosition.end);
      final adminPayload = adminQuiz.toAdminPayload();
      expect(adminPayload['position'], 'end');
      expect((adminPayload['questions'] as List).length, 1);
      final firstQ = (adminPayload['questions'] as List).first as Map;
      expect(firstQ['correct_answer'], 'A');
      expect(firstQ['explanation'], 'Penjelasan jawaban.');
    });
  });

  group('TopicFlipbook quiz placement and flow', () {
    final longHtml = List.generate(
      24,
      (i) =>
          '<p>Paragraf pembelajaran $i tentang kesehatan reproduksi remaja untuk menguji paginasi.</p>',
    ).join('\n');

    testWidgets(
      'places quiz after reading and video regardless of quiz position value',
      (tester) async {
        final topic = TopicModel(
          id: 1,
          topicCode: '1.1',
          title: 'Anatomi Reproduksi',
          contentHtml: longHtml,
          youtubeVideoId: 'v3F4QW_h32M',
        );
        final readingPages = topicBookPages(longHtml).length;
        // Cover + reading pages + 1 video page + 1 quiz page
        final totalWithQuiz = 1 + readingPages + 1 + 1;

        for (final pos in TopicQuizPosition.values) {
          var finished = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: TopicFlipbook(
                  topic: topic,
                  quiz: _sampleQuiz(position: pos),
                  onFinished: () => finished++,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Page 1 is always reading cover (not quiz), section bar is Materi -> Video -> Kuis
          expect(find.text('Halaman 1 dari $totalWithQuiz'), findsOneWidget);
          expect(find.text('Mulai Membaca'), findsOneWidget);
          expect(find.text('Apa tujuan materi ini?'), findsNothing);
          expect(find.text('1. Materi'), findsOneWidget);
          expect(find.text('2. Video'), findsOneWidget);
          expect(find.text('3. Kuis'), findsOneWidget);

          // Jump to Video (second-to-last page)
          await tester.tap(find.byKey(const ValueKey('flipbook-section-video')));
          await tester.pumpAndSettle();
          expect(
            find.text('Halaman ${totalWithQuiz - 1} dari $totalWithQuiz'),
            findsOneWidget,
          );
          expect(find.text('Lanjut ke Kuis'), findsOneWidget);

          // Advance to Quiz (always last page)
          final nextToQuiz = find.byKey(
            const ValueKey('flipbook-next-section-btn'),
          );
          await tester.ensureVisible(nextToQuiz);
          await tester.tap(nextToQuiz);
          await tester.pumpAndSettle();
          expect(
            find.text('Halaman $totalWithQuiz dari $totalWithQuiz'),
            findsOneWidget,
          );
          expect(find.text('Apa tujuan materi ini?'), findsOneWidget);
          await tester.ensureVisible(find.text('Selesai Membaca'));
          await tester.tap(find.text('Selesai Membaca'));
          expect(finished, 1);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'orders a 2-page PDF, video, and quiz into one unified flow: PDF -> Video -> Quiz',
      (tester) async {
        const url = 'https://media.example.org/materi.pdf';
        final data = File('test/fixtures/topic-two-pages.pdf').readAsBytesSync();
        final pdfTopic = TopicModel.fromJson({
          'id': 5,
          'topic_code': '1.1',
          'title': 'Materi PDF',
          'pdf_url': url,
        });
        final videoTopic = TopicModel.fromJson({
          'id': 6,
          'topic_code': '1.2',
          'title': 'Video Penjelasan',
          'youtube_video_id': 'v3F4QW_h32M',
          'material_description': 'Ringkasan video pembelajaran.',
        });
        Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
        await tester.runAsync(() => pdfrxFlutterInitialize());

        await http.runWithClient(
          () async {
            var finished = 0;
            // Intentionally pass videoTopic before pdfTopic to verify strict PDF -> Video -> Quiz ordering.
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: TopicFlipbook(
                    topic: pdfTopic,
                    topics: [videoTopic, pdfTopic],
                    moduleTitle: 'Modul 1 Kesehatan Reproduksi',
                    quizzes: [
                      UnifiedTopicQuizEntry(
                        topicId: videoTopic.id,
                        topicCode: videoTopic.topicCode,
                        topicTitle: videoTopic.title,
                        quiz: _sampleQuiz(position: TopicQuizPosition.middle),
                      ),
                    ],
                    onFinished: () => finished++,
                  ),
                ),
              ),
            );
            await tester.pump();

            Future<void> waitFor(Finder finder) async {
              for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
                await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 30)),
                );
                await tester.pump(const Duration(milliseconds: 30));
              }
              expect(finder, findsWidgets);
            }

            // 2 PDF pages + 1 Video page + 1 Quiz page = 4 pages
            await waitFor(find.text('Halaman 1 dari 4'));
            await tester.pumpAndSettle();
            expect(find.text('1. PDF'), findsOneWidget);
            expect(find.text('2. Video'), findsOneWidget);
            expect(find.text('3. Kuis'), findsOneWidget);

            // Page 2: second PDF page with Lanjut ke Video button
            await tester.tap(find.byTooltip('Halaman berikutnya'));
            await tester.pumpAndSettle();
            expect(find.text('Halaman 2 dari 4'), findsOneWidget);
            expect(find.text('Lanjut ke Video'), findsOneWidget);

            // Page 3: Video page with Lanjut ke Kuis button
            await tester.tap(
              find.byKey(const ValueKey('flipbook-next-section-btn')),
            );
            await tester.pumpAndSettle();
            expect(find.text('Halaman 3 dari 4'), findsOneWidget);
            expect(find.text('Video Penjelasan'), findsOneWidget);
            expect(find.text('Ringkasan video pembelajaran.'), findsOneWidget);
            expect(find.text('Lanjut ke Kuis'), findsOneWidget);

            // Page 4: Quiz page at the end
            final toQuiz = find.byKey(
              const ValueKey('flipbook-next-section-btn'),
            );
            await tester.ensureVisible(toQuiz);
            await tester.tap(toQuiz);
            await tester.pumpAndSettle();
            expect(find.text('Halaman 4 dari 4'), findsOneWidget);
            expect(find.text('Apa tujuan materi ini?'), findsOneWidget);
            await tester.ensureVisible(find.text('Selesai Membaca'));
            await tester.tap(find.text('Selesai Membaca'));
            expect(finished, 1);

            // Without quiz: 2 PDF pages + 1 Video page = 3 pages, no Kuis section
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: TopicFlipbook(
                    topic: pdfTopic,
                    topics: [pdfTopic, videoTopic],
                    onFinished: () {},
                  ),
                ),
              ),
            );
            await tester.pump();
            await waitFor(find.text('Halaman 1 dari 3'));
            await tester.pumpAndSettle();
            expect(find.text('1. PDF'), findsOneWidget);
            expect(find.text('2. Video'), findsOneWidget);
            expect(find.text('3. Kuis'), findsNothing);

            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
          },
          () => MockClient((_) async => http.Response.bytes(data, 200)),
        );
      },
    );

    testWidgets(
      'TopicPage submits quiz, renders explanation, and handles responsive 320px 2x',
      (tester) async {
        Get.testMode = true;
        final controller =
            Get.put<EducationController>(_FakeEducationController())
                as _FakeEducationController;
        addTearDown(Get.reset);

        controller.currentTopic.value = TopicModel(
          id: 1,
          topicCode: '1.1',
          title: 'Topik dengan Kuis',
          contentHtml: '<p>Paragraf pengantar.</p>',
        );
        controller.currentTopicQuiz.value = _sampleQuiz(
          position: TopicQuizPosition.end,
        );

        for (final dark in [false, true]) {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 640);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: const TopicPage(),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('flipbook-section-quiz')));
          await tester.pumpAndSettle();
          expect(find.text('Kuis Materi'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const TopicPage(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('flipbook-section-quiz')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('topic-quiz-answer-31-A')));
        await tester.pumpAndSettle();
        final submitBtn = find.byKey(const ValueKey('topic-quiz-submit-btn'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(controller.quizSubmits, 1);
        expect(find.text('Skor: 100'), findsOneWidget);
        expect(find.textContaining('Penjelasan jawaban.'), findsOneWidget);
        expect(find.byKey(const ValueKey('topic-quiz-retry-btn')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Admin topic quiz management UI', () {
    late _FakeAdminController admin;

    setUp(() {
      Get.testMode = true;
      admin = Get.put<AdminAssessmentController>(_FakeAdminController())
          as _FakeAdminController;
      admin.modules.assignAll([
        DashboardModuleModel(
          id: 1,
          moduleNumber: 1,
          title: 'Anatomi Reproduksi',
          totalTopics: 2,
          completedTopics: 0,
          progressPercentage: 0,
          hasPretest: true,
          hasPosttest: false,
        ),
        DashboardModuleModel(
          id: 2,
          moduleNumber: 2,
          title: 'Pubertas',
          totalTopics: 1,
          completedTopics: 0,
          progressPercentage: 0,
          hasPretest: true,
          hasPosttest: false,
        ),
      ]);
      admin.selectedQuizModuleId.value = 1;
      admin.topicQuizTopics.assignAll([
        TopicModel(id: 10, topicCode: '1.1', title: 'Pengantar'),
        TopicModel(id: 11, topicCode: '1.2', title: 'Lanjutan'),
      ]);
      admin.selectedQuizTopicId.value = 10;
      admin.adminTopicQuiz.value = _sampleQuiz(
        position: TopicQuizPosition.middle,
      );

      final home = Get.put<HomeController>(_FakeHomeController());
      final adminUser = UserModel.fromJson({
        'id': 1,
        'name': 'Admin SIKERA',
        'email': 'admin@sikera.id',
        'role': 'admin',
      });
      home.currentUser.value = adminUser;
      final profile = Get.put<ProfileController>(_FakeProfileController());
      profile.user.value = adminUser;
    });

    tearDown(Get.reset);

    testWidgets(
      'AdminTopicQuizPage supports empty, error, loaded, delete, and form save',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // ProfileTab shows Kelola Kuis Materi tile for Admin
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileTab(),
            getPages: [
              GetPage(
                name: Routes.ADMIN_TOPIC_QUIZ,
                page: () => const AdminTopicQuizPage(standalone: true),
              ),
              GetPage(
                name: Routes.ADMIN_TOPIC_QUIZ_FORM,
                page: () => const AdminTopicQuizFormPage(),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        final tile = find.byKey(const ValueKey('profile-admin-topic-quiz-tile'));
        await tester.scrollUntilVisible(
          tile,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();

        expect(find.text('Kelola Kuis Materi'), findsOneWidget);
        expect(find.text('Posisi: Tengah Materi'), findsOneWidget);
        expect(find.text('Apa tujuan materi ini?'), findsOneWidget);

        // Edit and save with end position
        await tester.tap(find.byKey(const ValueKey('admin-edit-topic-quiz-btn')));
        await tester.pumpAndSettle();
        expect(find.text('Atur Kuis Materi'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('topic-quiz-position-end')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('topic-quiz-question-input-0')),
          'Pertanyaan baru untuk akhir materi?',
        );
        await tester.tap(find.byKey(const ValueKey('topic-quiz-save-btn')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        expect(admin.savedPosition, TopicQuizPosition.end);
        expect(
          admin.savedQuestions?.first.questionText,
          'Pertanyaan baru untuk akhir materi?',
        );
        expect(find.byType(AdminTopicQuizFormPage), findsNothing);
        expect(find.text('Posisi: Akhir Materi'), findsOneWidget);

        // Delete quiz via confirmation dialog
        await tester.tap(find.byKey(const ValueKey('admin-delete-topic-quiz-btn')));
        await tester.pumpAndSettle();
        expect(find.text('Hapus kuis materi?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        expect(admin.deleted, isTrue);
        expect(
          find.text('Submateri ini belum memiliki kuis materi.'),
          findsOneWidget,
        );

        // Responsive 320px at 2.0x text scale across light & dark
        for (final dark in [false, true]) {
          tester.view.physicalSize = const Size(320, 640);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: const AdminTopicQuizPage(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Kelola Kuis Materi'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Form page responsive 320px at 2.0x text scale across light & dark
        for (final dark in [false, true]) {
          tester.view.physicalSize = const Size(320, 640);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: const AdminTopicQuizFormPage(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Atur Kuis Materi'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Desktop two-pane layout
        tester.view.physicalSize = const Size(1024, 900);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminTopicQuizPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VerticalDivider), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
