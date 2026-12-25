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
import 'package:sikera/app/modules/education/topic_page.dart';
import 'package:sikera/app/modules/education/widgets/topic_flipbook.dart';
import 'package:sikera/app/modules/education/widgets/topic_video_player.dart';

class _EducationController extends EducationController {
  int retries = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchTopic(int moduleId, int topicId) async => retries++;
}

void main() {
  final content = List.generate(
    40,
    (index) =>
        'Paragraf uji $index. Isi bacaan untuk menguji pergantian halaman tanpa kehilangan teks.',
  ).join('\n\n');
  final topic = TopicModel(
    id: 1,
    topicCode: '1.1',
    title: 'Materi uji flipbook',
    contentHtml: content,
  );
  final captureKey = GlobalKey();
  var finished = 0;

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    bool dark = false,
    double scale = 1,
    bool reduceMotion = false,
    TopicModel? data,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = dark ? AppTheme.darkTheme : AppTheme.lightTheme;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme.copyWith(
          appBarTheme: theme.appBarTheme.copyWith(
            titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: 'Roboto',
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: theme.elevatedButtonTheme.style?.copyWith(
              textStyle: WidgetStatePropertyAll(
                theme.elevatedButtonTheme.style?.textStyle
                    ?.resolve({})
                    ?.copyWith(fontFamily: 'Roboto'),
              ),
            ),
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: RepaintBoundary(
          key: captureKey,
          child: Scaffold(
            appBar: AppBar(title: const Text('Materi Pembelajaran')),
            body: TopicFlipbook(
              topic: data ?? topic,
              onFinished: () => finished++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('HTML preserves paragraph, list and entity boundaries', () {
    expect(
      topicBookPages(
        '<h2>Judul &amp; Isi</h2><p>Satu<br>Dua</p><ol><li>Pertama</li><li>Kedua</li></ol><script>hidden()</script><style>hidden</style>',
      ),
      ['Judul & Isi\n\nSatu\nDua\n\n1. Pertama\n\n2. Kedua'],
    );
    expect(topicBookPages(null), isEmpty);
    expect(topicBookPages('<p> &nbsp; </p>'), isEmpty);
  });

  test('Long content retains all text and does not split words', () {
    final pages = topicBookPages(content);
    expect(pages.length, greaterThan(1));
    expect(
      pages.join(' ').replaceAll(RegExp(r'\s+'), ' '),
      content.replaceAll(RegExp(r'\s+'), ' '),
    );
    final longWord = List.filled(1500, 'x').join();
    expect(topicBookPages(longWord), [longWord]);
    expect(
      topicBookPages('Awal $longWord akhir').join(' '),
      'Awal $longWord akhir',
    );
  });

  test('PDF sources preserve accompanying HTML and signed URLs', () {
    const url = '/storage/materi.PDF?token=example';
    for (final fields in [
      {'pdf_url': url},
      {'file_url': url},
      {'content_html': url},
      {'content_html': '<iframe src="$url"></iframe>'},
    ]) {
      final topic = TopicModel.fromJson(fields);
      expect(topic.pdfUrl, url);
      expect(topicBookPages(topic.contentHtml), isEmpty);
    }
    final mixed = TopicModel.fromJson({
      'content_html': '<p>Pengantar</p><a href="$url">Unduh</a>',
    });
    expect(mixed.pdfUrl, url);
    expect(topicBookPages(mixed.contentHtml), ['Pengantar']);
    expect(TopicModel.fromJson({'file_url': '/video.mp4'}).pdfUrl, isNull);
  });

  testWidgets('A PDF retries, renders its original pages and finishes', (
    tester,
  ) async {
    const url = 'https://media.example.org/materi';
    final data = File('test/fixtures/topic-two-pages.pdf').readAsBytesSync();
    final topic = TopicModel.fromJson({'title': 'Modul PDF', 'pdf_url': url});
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    await tester.runAsync(() => pdfrxFlutterInitialize());
    int calls = 0;
    finished = 0;
    await http.runWithClient(
      () async {
        await mount(tester, data: topic);
        expect(
          find.text('PDF materi gagal dibuka. Coba muat ulang.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Coba Lagi'));
        Future<void> waitFor(Finder finder) async {
          for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)),
            );
            await tester.pump(const Duration(milliseconds: 30));
          }
          expect(finder, findsWidgets);
        }

        Finder renderedPage(int number) => find.descendant(
          of: find.byWidgetPredicate(
            (widget) => widget is PdfPageView && widget.pageNumber == number,
          ),
          matching: find.byType(RawImage),
        );
        await waitFor(renderedPage(1));
        expect(find.text('Mulai Membaca'), findsNothing);
        expect(find.text('Halaman 1 dari 2'), findsOneWidget);
        await tester.drag(find.byType(PageView), const Offset(-350, 0));
        await tester.pumpAndSettle();
        await waitFor(renderedPage(2));
        expect(find.text('Halaman 2 dari 2'), findsOneWidget);
        await tester.tap(find.text('Selesai Membaca'));
        expect(finished, 1);
        expect(calls, 2);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
      () => MockClient((request) async {
        expect(request.url.toString(), url);
        expect(request.headers.containsKey('Authorization'), isFalse);
        return ++calls == 1
            ? http.Response('', 503)
            : http.Response.bytes(data, 200);
      }),
    );
  });

  testWidgets('PDF fills full width, supports zoom controls, double-tap, and fullscreen sync', (
    tester,
  ) async {
    const url = 'https://media.example.org/materi-zoom.pdf';
    final data = File('test/fixtures/topic-two-pages.pdf').readAsBytesSync();
    final pdfTopic = TopicModel.fromJson({
      'id': 9,
      'topic_code': '1.1',
      'title': 'Modul PDF Full & Zoom',
      'pdf_url': url,
      'material_description': 'Catatan penting PDF.',
    });
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    await tester.runAsync(() => pdfrxFlutterInitialize());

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
              appBar: AppBar(title: const Text('Materi Pembelajaran')),
              body: TopicFlipbook(
                topic: pdfTopic,
                onFinished: () {},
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

        final page1Finder = find.byWidgetPredicate(
          (widget) => widget is PdfPageView && widget.pageNumber == 1,
        );
        await waitFor(
          find.descendant(of: page1Finder, matching: find.byType(RawImage)),
        );

        // Full-width edge-to-edge PDF rendering on phone viewport.
        expect(tester.getSize(page1Finder).width, closeTo(390.0, 0.5));
        expect(find.byKey(const ValueKey('pdf-zoom-controls')), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);

        // Zoom in with button -> locks PageView swipe while zoomed.
        await tester.tap(find.byKey(const ValueKey('pdf-zoom-in-btn')));
        await tester.pumpAndSettle();
        expect(find.text('150%'), findsOneWidget);
        expect(
          tester.widget<PageView>(find.byType(PageView)).physics,
          isA<NeverScrollableScrollPhysics>(),
        );

        // Zoom out back to 100% -> unlocks PageView swipe.
        await tester.tap(find.byKey(const ValueKey('pdf-zoom-out-btn')));
        await tester.pumpAndSettle();
        expect(find.text('100%'), findsOneWidget);
        expect(
          tester.widget<PageView>(find.byType(PageView)).physics,
          isNull,
        );

        // Double-tap zooms to 225%, tapping percentage pill resets to 100%.
        final center = tester.getCenter(page1Finder);
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(center);
        await tester.pumpAndSettle();
        expect(find.text('225%'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('pdf-zoom-reset-btn')));
        await tester.pumpAndSettle();
        expect(find.text('100%'), findsOneWidget);

        // Open Fullscreen PDF, move to page 2, zoom, and exit -> syncs page 2.
        await tester.tap(find.byKey(const ValueKey('pdf-fullscreen-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pdf-fullscreen-page')), findsOneWidget);
        expect(find.text('1 / 2'), findsOneWidget);

        await tester.tap(find.byTooltip('Halaman berikutnya').last);
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('pdf-fullscreen-exit-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pdf-fullscreen-page')), findsNothing);
        expect(find.text('Halaman 2 dari 2'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
      () => MockClient((_) async => http.Response.bytes(data, 200)),
    );
  });

  testWidgets('Buttons, swipe, keyboard, page boundaries and completion', (
    tester,
  ) async {
    finished = 0;
    await mount(tester);
    final total = topicBookPages(content).length + 1;
    expect(find.text('Halaman 1 dari $total'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_left_rounded),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Mulai Membaca'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 2 dari $total'), findsOneWidget);
    await tester.tap(find.byTooltip('Halaman berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 3 dari $total'), findsOneWidget);
    await tester.tap(find.byTooltip('Halaman sebelumnya'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 3 dari $total'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Halaman 2 dari $total'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali ke sampul'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 1 dari $total'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(find.text('Halaman $total dari $total'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(find.text('Selesai Membaca'));
    await tester.tap(find.text('Selesai Membaca'));
    expect(finished, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(find.text('Halaman 1 dari $total'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('Responsive pages and enlarged text, dark=$dark', (
      tester,
    ) async {
      for (final size in [
        const Size(320, 640),
        const Size(844, 390),
        const Size(1280, 900),
      ]) {
        await mount(tester, size: size, dark: dark, scale: 2);
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Selesai Membaca'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byType(PageView)).right,
          lessThanOrEqualTo(size.width),
        );
        expect(
          tester.getRect(find.text('Selesai Membaca')).bottom,
          lessThanOrEqualTo(size.height),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('Reduced motion, empty content, and changed topic', (
    tester,
  ) async {
    await mount(tester, reduceMotion: true);
    await tester.tap(find.byTooltip('Halaman berikutnya'));
    await tester.pump();
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
    await mount(
      tester,
      data: TopicModel(id: 2, topicCode: '1.2', title: 'Materi kosong'),
    );
    expect(find.text('Halaman 1 dari 2'), findsOneWidget);
    await tester.tap(find.text('Mulai Membaca'));
    await tester.pumpAndSettle();
    expect(find.text('Isi materi belum tersedia.'), findsOneWidget);
    expect(find.text('Kembali ke Modul'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Video lives on its own page and is removed when leaving it', (
    tester,
  ) async {
    await mount(
      tester,
      data: TopicModel(
        id: 3,
        topicCode: '1.3',
        title: 'Materi dengan video',
        contentHtml: '<p>Isi uji</p>',
        youtubeVideoId: 'v3F4QW_h32M',
      ),
    );
    expect(find.byType(TopicVideoPlayer), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(find.byType(TopicVideoPlayer), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(find.byType(TopicVideoPlayer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Topic page loading, error retry, empty and loaded states', (
    tester,
  ) async {
    Get.testMode = true;
    final controller =
        Get.put<EducationController>(_EducationController())
            as _EducationController;
    addTearDown(Get.reset);
    controller.isLoading.value = true;
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.lightTheme, home: const TopicPage()),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    controller.isLoading.value = false;
    controller.errorMessage.value = 'Gagal memuat submateri.';
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba Lagi'));
    expect(controller.retries, 1);
    controller.errorMessage.value = '';
    await tester.pumpAndSettle();
    expect(find.text('Materi tidak ditemukan.'), findsOneWidget);
    controller.currentTopic.value = topic;
    await tester.pumpAndSettle();
    expect(find.byType(TopicFlipbook), findsOneWidget);

    controller.currentTopic.value = TopicModel(
      id: 4,
      topicCode: '1.4',
      title: 'Materi video',
      youtubeEmbedUrl: 'https://www.youtube.com/embed/v3F4QW_h32M',
      contentHtml: '<p>Bacaan pendamping</p>',
    );
    await tester.pumpAndSettle();
    expect(find.byType(TopicVideoPlayer), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    expect(find.text('Submateri 1.4'), findsOneWidget);
    expect(find.text('Materi video'), findsOneWidget);
    expect(find.text('Bacaan pendamping'), findsOneWidget);
    expect(find.text('Selesai Menonton'), findsOneWidget);
    expect(find.byIcon(Icons.share_outlined), findsNothing);
    expect(find.text('Buka di YouTube'), findsNothing);

    controller.currentTopic.value = TopicModel(
      id: 5,
      topicCode: '1.5',
      title: 'Materi PDF dengan video pendamping',
      pdfUrl: 'file:///materi.pdf',
      youtubeVideoId: 'v3F4QW_h32M',
    );
    await tester.pumpAndSettle();
    expect(find.byType(TopicFlipbook), findsOneWidget);
    expect(find.byType(TopicVideoPlayer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Video topic renders material_description and empty state across viewports', (
    tester,
  ) async {
    Get.testMode = true;
    final controller =
        Get.put<EducationController>(_EducationController())
            as _EducationController;
    addTearDown(Get.reset);

    for (final dark in [false, true]) {
      for (final size in [
        const Size(320, 640),
        const Size(844, 390),
        const Size(1280, 900),
      ]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        controller.currentTopic.value = TopicModel(
          id: 24,
          topicCode: '1.2',
          title: 'Test',
          youtubeVideoId: 'aoQvIGQu6u4',
          materialDescription: 'Halo Semuanya',
          hasVideo: true,
        );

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

        expect(find.byType(TopicVideoPlayer), findsOneWidget);
        expect(find.text('Submateri 1.2'), findsOneWidget);
        expect(find.text('Test'), findsOneWidget);
        expect(find.text('Deskripsi Materi'), findsOneWidget);
        expect(find.text('Halo Semuanya'), findsOneWidget);
        expect(
          tester.getRect(find.byType(TopicVideoPlayer)).right,
          lessThanOrEqualTo(size.width),
        );

        await tester.scrollUntilVisible(
          find.text('Selesai Menonton'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Selesai Menonton'), findsOneWidget);
        expect(
          tester.getRect(find.text('Selesai Menonton')).bottom,
          lessThanOrEqualTo(size.height),
        );
        expect(tester.takeException(), isNull);
      }
    }

    await tester.scrollUntilVisible(
      find.text('Submateri 1.2'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    controller.currentTopic.value = TopicModel(
      id: 22,
      topicCode: '2.2',
      title: 'Mengenal Masa Remaja',
      youtubeVideoId: 'SjrcL-w9JCc',
      materialDescription: null,
      hasVideo: true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Submateri 2.2'), findsOneWidget);
    expect(find.text('Mengenal Masa Remaja'), findsOneWidget);
    expect(find.text('Deskripsi Materi'), findsOneWidget);
    expect(
      find.text('Belum ada deskripsi untuk materi video ini.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Flipbook video page and player update show materialDescription', (
    tester,
  ) async {
    await mount(
      tester,
      data: TopicModel(
        id: 6,
        topicCode: '1.6',
        title: 'Materi teks dan video',
        contentHtml: '<p>Paragraf bacaan</p>',
        youtubeVideoId: 'aoQvIGQu6u4',
        materialDescription: 'Ringkasan video pembelajaran',
      ),
    );

    expect(find.text('Ringkasan video pembelajaran'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(find.byType(TopicVideoPlayer), findsOneWidget);
    expect(find.text('Deskripsi Materi'), findsOneWidget);
    expect(find.text('Ringkasan video pembelajaran'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: TopicVideoPlayer(
              videoId: 'aoQvIGQu6u4',
              topicCode: '1.2',
              title: 'Video A',
              description: 'Deskripsi A',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Video A'), findsOneWidget);
    expect(find.text('Deskripsi A'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: TopicVideoPlayer(
              videoId: 'SjrcL-w9JCc',
              topicCode: '2.2',
              title: 'Video B',
              description: 'Deskripsi B',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Video B'), findsOneWidget);
    expect(find.text('Deskripsi B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  if (Platform.environment['SIKERA_CAPTURE_FLIPBOOK'] == '1') {
    testWidgets('Capture flipbook with labelled test content', (tester) async {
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
      for (final dark in [false, true]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await mount(tester, dark: dark);
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/logo/sikera_logo_putih.png'),
            captureKey.currentContext!,
          ),
        );
        await tester.pumpAndSettle();
        for (final page in ['cover', 'content']) {
          if (page == 'content') {
            await tester.tap(find.text('Mulai Membaca'));
            await tester.pumpAndSettle();
          }
          final boundary =
              captureKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              'build/flipbook-${dark ? 'dark' : 'light'}-$page.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    });
  }
}
