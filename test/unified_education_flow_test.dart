import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/modules/education/education_controller.dart';
import 'package:sikera/app/modules/education/module_detail_page.dart';
import 'package:sikera/app/modules/education/topic_page.dart';
import 'package:sikera/app/modules/education/widgets/topic_flipbook.dart';
import 'package:sikera/app/modules/education/widgets/topic_video_player.dart';
import 'package:sikera/app/routes/app_pages.dart';

class _SubchapterFakeController extends EducationController {
  int? lastModuleId;
  List<int>? lastTopicIds;
  String? lastSubchapterCode;
  int? submittedQuizTopicId;
  int quizRetries = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchModules({bool forceRefresh = false}) async {}

  @override
  Future<void> fetchModuleDetail(int id) async {}

  @override
  Future<void> fetchGlobalPosttestStatus({bool forceRefresh = false}) async {}

  @override
  Future<void> fetchSubchapter(
    int moduleId,
    List<int> topicIds, {
    String subchapterCode = '',
  }) async {
    lastModuleId = moduleId;
    lastTopicIds = List<int>.from(topicIds);
    lastSubchapterCode = subchapterCode;
  }

  @override
  Future<void> retryUnifiedQuizzes(int moduleId) async {
    quizRetries++;
  }

  @override
  Future<void> submitTopicQuiz(int moduleId, int topicId) async {
    submittedQuizTopicId = topicId;
    final entry = unifiedTopicQuizzes.firstWhereOrNull(
      (q) => q.topicId == topicId,
    );
    final quiz =
        entry?.quiz ??
        unifiedTopics.firstWhereOrNull((t) => t.id == topicId)?.quiz ??
        currentTopicQuiz.value;
    if (quiz == null || quiz.questions.isEmpty) return;
    final q = quiz.questions.first;
    final selected = quizAnswersForTopic(topicId)[q.id.toString()];
    if (selected == null) return;
    final result = TopicQuizAttemptResult(
      attemptId: 99,
      correctAnswers: selected == 'A' ? 1 : 0,
      totalQuestions: 1,
      score: selected == 'A' ? 100 : 0,
      results: [
        TopicQuizQuestionResult(
          questionId: q.id,
          selectedAnswer: selected,
          correctAnswer: 'A',
          isCorrect: selected == 'A',
          explanation: 'Benar sekali.',
        ),
      ],
    );
    topicQuizResultsByTopic[topicId] = result;
    topicQuizResultsByTopic.refresh();
    if (unifiedTopicQuizzes.length <= 1) {
      topicQuizResult.value = result;
    }
  }

  @override
  Future<void> refreshAllProgress([int? moduleId]) async {}
}

TopicQuizModel _buildQuiz(int id, int qId, String text) {
  return TopicQuizModel(
    id: id,
    position: TopicQuizPosition.start,
    totalQuestions: 1,
    questions: [
      TopicQuizQuestionModel(
        id: qId,
        questionText: text,
        options: [
          QuestionOption(label: 'A', text: 'Jawaban Benar'),
          QuestionOption(label: 'B', text: 'Jawaban Lain'),
        ],
        correctAnswer: 'A',
      ),
    ],
  );
}

void main() {
  group('Subchapter grouping & flipbook flow', () {
    late _SubchapterFakeController controller;

    setUp(() {
      Get.testMode = true;
      controller = _SubchapterFakeController();
      Get.put<EducationController>(controller);
    });

    tearDown(Get.reset);

    test('groupSubchapters merges matching codes and isolates empty codes', () {
      final groups = ModuleDetailModel.groupSubchapters([
        TopicModel.fromJson({
          'id': 11,
          'topic_code': '1.1',
          'title': 'PDF Anatomi',
          'has_pdf': true,
          'pdf_url': '/storage/anatomi.pdf',
          'is_completed': true,
        }),
        TopicModel.fromJson({
          'id': 12,
          'topic_code': ' 1.1 ',
          'title': 'Video Anatomi',
          'has_video': true,
          'youtube_video_id': 'aoQvIGQu6u4',
          'is_completed': false,
        }),
        TopicModel.fromJson({
          'id': 13,
          'topic_code': '1.2',
          'title': 'Higienitas Reproduksi',
          'has_pdf': true,
          'pdf_url': '/storage/higienitas.pdf',
          'has_video': true,
          'youtube_video_id': 'SjrcL-w9JCc',
          'has_quiz': true,
        }),
        TopicModel.fromJson({
          'id': 14,
          'topic_code': '',
          'title': 'Tanpa Kode A',
        }),
        TopicModel.fromJson({
          'id': 15,
          'topic_code': '',
          'title': 'Tanpa Kode B',
        }),
      ]);

      expect(groups.length, 4);
      expect(groups[0].code, '1.1');
      expect(groups[0].topicIds, [11, 12]);
      expect(groups[0].hasPdf, isTrue);
      expect(groups[0].hasVideo, isTrue);
      expect(groups[0].hasQuiz, isFalse);
      expect(groups[0].isInProgress, isTrue);
      expect(groups[0].isCompleted, isFalse);

      expect(groups[1].code, '1.2');
      expect(groups[1].topicIds, [13]);
      expect(groups[1].availableSections, [
        LessonSection.pdf,
        LessonSection.video,
        LessonSection.quiz,
      ]);

      expect(groups[2].topicIds, [14]);
      expect(groups[3].topicIds, [15]);
    });

    testWidgets(
      'ModuleDetailPage combines PDF, Video, and optional Quiz inside each subchapter card',
      (tester) async {
        controller.currentModule.value = ModuleDetailModel(
          id: 1,
          moduleNumber: 1,
          title: 'Anatomi dan Higienitas Reproduksi',
          description: 'Ringkasan materi modul 1.',
          hasPretest: true,
          hasPosttest: false,
          topics: [
            TopicModel.fromJson({
              'id': 11,
              'topic_code': '1.1',
              'title': 'Anatomi Organ Reproduksi',
              'has_pdf': true,
              'pdf_url': '/storage/anatomi.pdf',
              'is_completed': true,
            }),
            TopicModel.fromJson({
              'id': 12,
              'topic_code': '1.1',
              'title': 'Video Anatomi',
              'has_video': true,
              'youtube_video_id': 'aoQvIGQu6u4',
              'is_completed': false,
            }),
            TopicModel.fromJson({
              'id': 13,
              'topic_code': '1.2',
              'title': 'Perawatan Kebersihan',
              'has_pdf': true,
              'pdf_url': '/storage/kebersihan.pdf',
              'has_video': true,
              'youtube_video_id': 'SjrcL-w9JCc',
              'has_quiz': true,
              'quiz': _buildQuiz(1, 501, 'Pertanyaan kuis?').toAdminPayload(),
            }),
            TopicModel.fromJson({
              'id': 14,
              'topic_code': '1.3',
              'title': 'Ringkasan Terkunci',
              'has_pdf': true,
              'pdf_url': '/storage/ringkasan.pdf',
              'is_locked': true,
            }),
          ],
        );

        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Verify narrow 320px at 2.0x text scale across light and dark modes.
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
              home: const ModuleDetailPage(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const ValueKey('subchapter-card-1.1')), findsOneWidget);
          expect(find.byKey(const ValueKey('subchapter-card-1.2')), findsOneWidget);
          expect(find.byKey(const ValueKey('subchapter-card-1.3')), findsOneWidget);
          expect(find.byKey(const ValueKey('subchapter-1.1-quiz')), findsNothing);
          expect(find.byKey(const ValueKey('subchapter-1.2-quiz')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Verify tap routing and minimum 44px touch targets.
        tester.view.physicalSize = const Size(390, 844);
        Map? receivedArgs;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const ModuleDetailPage(),
            getPages: [
              GetPage(
                name: Routes.EDUCATION_TOPIC,
                page: () {
                  receivedArgs = Get.arguments as Map?;
                  return const Scaffold(body: Text('Halaman Subbab'));
                },
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final sub11Card = find.byKey(const ValueKey('subchapter-open-1.1'));
        final sub12Video = find.byKey(const ValueKey('subchapter-1.2-video'));
        final sub12Quiz = find.byKey(const ValueKey('subchapter-1.2-quiz'));
        expect(tester.getSize(sub12Video).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(sub12Quiz).height, greaterThanOrEqualTo(44));

        // Open Subbab 1.1 (merged topics 11 and 12).
        await tester.ensureVisible(sub11Card);
        await tester.tap(sub11Card);
        await tester.pumpAndSettle();
        expect(controller.lastModuleId, 1);
        expect(controller.lastTopicIds, [11, 12]);
        expect(controller.lastSubchapterCode, '1.1');
        expect(receivedArgs?['initialSection'], isNull);

        // Return and open Subbab 1.2 directly at Quiz section.
        Get.back();
        await tester.pumpAndSettle();
        await tester.ensureVisible(sub12Quiz);
        await tester.tap(sub12Quiz);
        await tester.pumpAndSettle();
        expect(controller.lastTopicIds, [13]);
        expect(controller.lastSubchapterCode, '1.2');
        expect(receivedArgs?['initialSection'], LessonSection.quiz);
      },
    );

    testWidgets(
      'Broken PDF inside a combined subchapter does not block Video or Quiz',
      (tester) async {
        const badPdfUrl = 'https://media.example.org/broken.pdf';
        final pdfTopic = TopicModel(
          id: 21,
          topicCode: '1.1',
          title: 'Subbab Gabungan',
          pdfUrl: badPdfUrl,
          hasPdf: true,
          youtubeVideoId: 'aoQvIGQu6u4',
          hasVideo: true,
          materialDescription: 'Ringkasan penting subbab.',
        );
        final quiz = _buildQuiz(2, 601, 'Soal setelah PDF gagal?');

        Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
        await tester.runAsync(() => pdfrxFlutterInitialize());

        var pdfCalls = 0;
        await http.runWithClient(
          () async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 844);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: TopicFlipbook(
                    topic: pdfTopic,
                    topics: [pdfTopic],
                    quizzes: [
                      UnifiedTopicQuizEntry(
                        topicId: pdfTopic.id,
                        topicCode: pdfTopic.topicCode,
                        topicTitle: pdfTopic.title,
                        quiz: quiz,
                      ),
                    ],
                    onFinished: () {},
                  ),
                ),
              ),
            );
            await tester.pump();
            for (var i = 0; i < 40; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pump(const Duration(milliseconds: 20));
              if (find
                  .byKey(const ValueKey('flipbook-pdf-error-21'))
                  .evaluate()
                  .isNotEmpty) {
                break;
              }
            }

            expect(
              find.text('PDF materi gagal dibuka. Coba muat ulang.'),
              findsOneWidget,
            );
            expect(find.text('1. PDF'), findsOneWidget);
            expect(find.text('2. Video'), findsOneWidget);
            expect(find.text('3. Kuis'), findsOneWidget);
            expect(pdfCalls, 1);

            // Switch to Video tab despite PDF failure.
            await tester.tap(find.byKey(const ValueKey('flipbook-section-video')));
            await tester.pumpAndSettle();
            expect(find.byType(TopicVideoPlayer), findsOneWidget);
            expect(find.text('Ringkasan penting subbab.'), findsOneWidget);

            // Switch to Quiz tab despite PDF failure.
            await tester.tap(find.byKey(const ValueKey('flipbook-section-quiz')));
            await tester.pumpAndSettle();
            expect(find.text('Soal setelah PDF gagal?'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
          () => MockClient((_) async {
            pdfCalls++;
            return http.Response('not found', 404);
          }),
        );
      },
    );

    testWidgets(
      'TopicPage shows warning banners on partial load and quiz errors while keeping flipbook usable',
      (tester) async {
        controller.currentModule.value = ModuleDetailModel(
          id: 1,
          moduleNumber: 1,
          title: 'Modul 1',
          hasPretest: true,
          hasPosttest: false,
        );
        final readingTopic = TopicModel(
          id: 101,
          topicCode: '1.1',
          title: 'Bacaan Inti',
          contentHtml: '<p>Paragraf utama untuk dipelajari.</p>',
        );
        final videoTopic = TopicModel(
          id: 102,
          topicCode: '1.1',
          title: 'Video Inti',
          youtubeVideoId: 'aoQvIGQu6u4',
          materialDescription: 'Penjelasan video inti.',
          hasVideo: true,
        );
        controller.unifiedTopics.assignAll([videoTopic, readingTopic]);
        controller.currentTopic.value = videoTopic;
        controller.topicLoadWarning.value =
            '1 bagian subbab belum dapat dimuat.';
        controller.topicQuizError.value = 'Gagal memuat kuis materi.';
        controller.unifiedTopicQuizzes.assignAll([
          UnifiedTopicQuizEntry(
            topicId: videoTopic.id,
            topicCode: videoTopic.topicCode,
            topicTitle: videoTopic.title,
            quiz: _buildQuiz(1, 501, 'Pertanyaan kuis akhir?'),
          ),
        ]);

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const TopicPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('topic-partial-load-banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('topic-quiz-error-banner')),
          findsOneWidget,
        );
        await tester.tap(find.text('Muat Kuis'));
        await tester.pump();
        expect(controller.quizRetries, 1);

        // Navigate Reading -> Video -> Quiz and submit quiz.
        final startReadingBtn = find.text('Mulai Membaca');
        await tester.ensureVisible(startReadingBtn);
        await tester.tap(startReadingBtn);
        await tester.pumpAndSettle();
        expect(find.text('Paragraf utama untuk dipelajari.'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('flipbook-next-section-btn')));
        await tester.pumpAndSettle();
        expect(find.byType(TopicVideoPlayer), findsOneWidget);
        final toQuizBtn = find.byKey(const ValueKey('flipbook-next-section-btn'));
        await tester.ensureVisible(toQuizBtn);
        await tester.tap(toQuizBtn);
        await tester.pumpAndSettle();
        final answerA = find.byKey(const ValueKey('topic-quiz-answer-501-A'));
        await tester.ensureVisible(answerA);
        await tester.tap(answerA);
        await tester.pumpAndSettle();
        final submitBtn = find.byKey(const ValueKey('topic-quiz-submit-btn'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(controller.submittedQuizTopicId, videoTopic.id);
        expect(find.text('Skor: 100'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    if (Platform.environment['SIKERA_CAPTURE_SUBCHAPTER'] == '1') {
      testWidgets('Capture ModuleDetailPage subchapter cards', (tester) async {
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
        final font = File('C:/Windows/Fonts/arial.ttf');
        if (font.existsSync()) {
          for (final family in ['Roboto', 'Ahem']) {
            await (FontLoader(family)..addFont(
                  Future.value(ByteData.sublistView(font.readAsBytesSync())),
                ))
                .load();
          }
        }
        controller.currentModule.value = ModuleDetailModel(
          id: 1,
          moduleNumber: 1,
          title: 'Anatomi dan Higienitas Reproduksi',
          description: 'Pelajari organ reproduksi dan cara menjaganya.',
          hasPretest: true,
          hasPosttest: false,
          topics: [
            TopicModel.fromJson({
              'id': 11,
              'topic_code': '1.1',
              'title': 'Mengenal Organ Reproduksi',
              'has_pdf': true,
              'pdf_url': '/storage/1.pdf',
              'has_video': true,
              'youtube_video_id': 'aoQvIGQu6u4',
              'has_quiz': true,
              'quiz': _buildQuiz(1, 501, 'Soal 1?').toAdminPayload(),
            }),
            TopicModel.fromJson({
              'id': 12,
              'topic_code': '1.2',
              'title': 'Kebersihan Sehari-hari',
              'has_pdf': true,
              'pdf_url': '/storage/2.pdf',
              'has_video': true,
              'youtube_video_id': 'SjrcL-w9JCc',
              'is_completed': true,
            }),
          ],
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final dark in [false, true]) {
          final captureKey = GlobalKey();
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            GetMaterialApp(
              key: ValueKey('cap-$dark'),
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: RepaintBoundary(
                key: captureKey,
                child: const ModuleDetailPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final boundary =
              captureKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              'build/subchapter-detail-${dark ? 'dark' : 'light'}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  });
}
