import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sikera/app/core/constants/api_constants.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/modules/education/widgets/module_banner.dart';
import 'package:sikera/app/modules/education/widgets/topic_video_player.dart';

void main() {
  group('TopicVideoPlayer Video ID Extraction Tests', () {
    test('Extracts raw 11-char ID correctly', () {
      expect(TopicVideoPlayer.extractVideoId('v3F4QW_h32M'), 'v3F4QW_h32M');
    });

    test('Extracts from standard watch URL', () {
      expect(
        TopicVideoPlayer.extractVideoId(
          'https://www.youtube.com/watch?v=v3F4QW_h32M',
        ),
        'v3F4QW_h32M',
      );
    });

    test('Extracts from watch URL with extra parameters', () {
      expect(
        TopicVideoPlayer.extractVideoId(
          'https://www.youtube.com/watch?v=v3F4QW_h32M&feature=shared&t=10s',
        ),
        'v3F4QW_h32M',
      );
    });

    test('Extracts from short youtu.be URL', () {
      expect(
        TopicVideoPlayer.extractVideoId('https://youtu.be/v3F4QW_h32M'),
        'v3F4QW_h32M',
      );
    });

    test('Extracts from embed URL', () {
      expect(
        TopicVideoPlayer.extractVideoId(
          'https://www.youtube.com/embed/v3F4QW_h32M',
        ),
        'v3F4QW_h32M',
      );
    });

    test('Handles empty and whitespace input', () {
      expect(TopicVideoPlayer.extractVideoId(''), '');
      expect(TopicVideoPlayer.extractVideoId('   '), '');
    });

    test('Rejects malformed IDs and accepts privacy-enhanced embeds', () {
      expect(TopicVideoPlayer.extractVideoId('invalid video id'), '');
      expect(
        TopicVideoPlayer.extractVideoId(
          'https://www.youtube-nocookie.com/embed/v3F4QW_h32M',
        ),
        'v3F4QW_h32M',
      );
    });
  });

  group('ModuleBanner URL Resolution Tests', () {
    test('Preserves full HTTP and HTTPS URLs', () {
      expect(
        ModuleBanner.resolveUrl('https://example.com/images/banner.png', 1),
        'https://example.com/images/banner.png',
      );
      expect(
        ModuleBanner.resolveUrl(
          'http://127.0.0.1:8000/api/v1/modules/1/banner.svg',
          1,
        ),
        'http://127.0.0.1:8000/api/v1/modules/1/banner.svg',
      );
    });

    test('Resolves relative paths with server base URL', () {
      final resolved = ModuleBanner.resolveUrl(
        '/images/banners/banner-module-1.svg',
        1,
      );
      expect(resolved, isNotNull);
      expect(resolved.endsWith('/images/banners/banner-module-1.svg'), isTrue);
      expect(resolved.contains('/api/v1'), isFalse);
    });

    test('Defaults to API endpoint banner for null and empty inputs', () {
      expect(
        ModuleBanner.resolveUrl(null, 1),
        '${ApiConstants.baseUrl}/modules/1/banner',
      );
      expect(
        ModuleBanner.resolveUrl('', 2),
        '${ApiConstants.baseUrl}/modules/2/banner',
      );
      expect(
        ModuleBanner.resolveUrl('   ', 3),
        '${ApiConstants.baseUrl}/modules/3/banner',
      );
    });
  });

  group('ModuleDetailModel Serialization Tests', () {
    test('Parses banner_image from JSON', () {
      final json = {
        'id': 1,
        'module_number': 1,
        'title': 'Anatomi & Fisiologi Reproduksi',
        'subtitle': 'Mengenal tubuh dan kesehatan reproduksi',
        'description': 'Modul komprehensif',
        'banner_image': '/images/banners/banner-module-1.svg',
        'has_pretest': true,
        'has_posttest': false,
        'topics': [],
      };

      final model = ModuleDetailModel.fromJson(json);
      expect(model.id, 1);
      expect(model.moduleNumber, 1);
      expect(model.title, 'Anatomi & Fisiologi Reproduksi');
      expect(model.bannerImage, '/images/banners/banner-module-1.svg');
    });

    test('Parses material_description and latest topic payload fields', () {
      final topicWithDesc = TopicModel.fromJson({
        'id': 24,
        'topic_code': '1.2',
        'title': 'Test',
        'format': 'html',
        'has_video': true,
        'youtube_video_id': 'aoQvIGQu6u4',
        'youtube_embed_url': 'https://www.youtube.com/embed/aoQvIGQu6u4',
        'material_description': 'Halo Semuanya\r\nMateri pengantar',
        'has_pdf': false,
        'pdf_url': null,
        'content_html': null,
        'is_completed': false,
        'is_locked': false,
      });

      expect(topicWithDesc.id, 24);
      expect(topicWithDesc.topicCode, '1.2');
      expect(topicWithDesc.title, 'Test');
      expect(topicWithDesc.hasVideo, isTrue);
      expect(topicWithDesc.hasVideoSource, isTrue);
      expect(topicWithDesc.youtubeVideoId, 'aoQvIGQu6u4');
      expect(topicWithDesc.materialDescription, 'Halo Semuanya\nMateri pengantar');
      expect(topicWithDesc.hasMaterialDescription, isTrue);
      expect(topicWithDesc.pdfUrl, isNull);

      final topicEmptyDesc = TopicModel.fromJson({
        'id': 22,
        'topic_code': '2.2',
        'title': 'Mengenal Masa Remaja',
        'youtube_video_id': 'SjrcL-w9JCc',
        'material_description': '   \r\n  ',
        'content_html': null,
      });
      expect(topicEmptyDesc.materialDescription, isNull);
      expect(topicEmptyDesc.hasMaterialDescription, isFalse);

      final topicHtmlDesc = TopicModel.fromJson({
        'id': 25,
        'topic_code': '2.3',
        'title': 'Materi HTML Deskripsi',
        'youtube_video_id': 'SjrcL-w9JCc',
        'material_description': '<p>Ringkasan &amp; catatan<br>penting</p>',
      });
      expect(topicHtmlDesc.materialDescription, 'Ringkasan & catatan\npenting');

      final topicCompanionVideo = TopicModel.fromJson({
        'id': 26,
        'topic_code': '1.1',
        'title': 'Pengenalan Anatomi',
        'order_index': 1,
        'format': 'pdf_flipbook',
        'has_pdf': true,
        'pdf_url': 'http://localhost:8000/api/v1/modules/1/topic/26/pdf',
        'video': {
          'position': 'middle',
          'youtube_video_id': 'v3F4QW_h32M',
          'youtube_embed_url': 'https://www.youtube.com/embed/v3F4QW_h32M',
          'description': 'Ringkasan visual materi anatomi.',
        },
        'quiz': {
          'position': 'end',
          'total_questions': 2,
        },
      });
      expect(topicCompanionVideo.hasPdf, isTrue);
      expect(topicCompanionVideo.hasVideo, isTrue);
      expect(topicCompanionVideo.hasVideoSource, isTrue);
      expect(topicCompanionVideo.video?.position, TopicQuizPosition.middle);
      expect(topicCompanionVideo.video?.triggerPage(5), 3);
      expect(topicCompanionVideo.youtubeVideoId, 'v3F4QW_h32M');
      expect(
        topicCompanionVideo.materialDescription,
        'Ringkasan visual materi anatomi.',
      );
      expect(topicCompanionVideo.hasQuiz, isTrue);
      expect(topicCompanionVideo.quiz?.totalQuestions, 2);
    });
  });

  group('ModuleBanner Widget Tests', () {
    setUp(() {
      ModuleBanner.clearCache();
    });

    testWidgets('Fetches banner from API by default and caches responses', (
      tester,
    ) async {
      expect(ModuleBanner.useStaticPlaceholderBanner, isFalse);
      var requestCount = 0;
      final png = await rootBundle.load('assets/banner/banner.png');

      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: ModuleBanner(
                  moduleId: 1,
                  moduleNumber: 1,
                  height: 140,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.widget<Image>(find.byType(Image)).image,
            isA<MemoryImage>(),
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: ModuleBanner(
                  moduleId: 1,
                  moduleNumber: 1,
                  height: 140,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.widget<Image>(find.byType(Image)).image,
            isA<MemoryImage>(),
          );
        },
        () => MockClient((request) async {
          requestCount++;
          expect(
            request.url.toString(),
            '${ApiConstants.baseUrl}/modules/1/banner',
          );
          return http.Response.bytes(
            Uint8List.sublistView(png),
            200,
            headers: {'content-type': 'image/png'},
          );
        }),
      );

      expect(requestCount, 1);
    });

    testWidgets('Uses the module ID and displays each response format once', (
      tester,
    ) async {
      final requests = <String>[];
      final png = await rootBundle.load('assets/banner/banner.png');
      final jpg = await rootBundle.load('assets/icon/home/edukasi.jpg');
      await http.runWithClient(
        () async {
          for (final id in [31, 32, 33, 34]) {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: ModuleBanner(
                    moduleId: id,
                    moduleNumber: 2,
                    height: 140,
                    useModuleFallback: true,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            if (id == 31) {
              expect(find.byType(SvgPicture), findsOneWidget);
            } else if (id == 34) {
              expect(find.text('Modul 2'), findsOneWidget);
            } else {
              expect(
                tester.widget<Image>(find.byType(Image)).image,
                isA<MemoryImage>(),
              );
            }
          }
        },
        () => MockClient((request) async {
          requests.add(request.url.toString());
          if (request.url.path.endsWith('/31/banner')) {
            return http.Response(
              '<svg xmlns="http://www.w3.org/2000/svg" width="2" height="2"/>',
              200,
              headers: {'content-type': 'image/svg+xml'},
            );
          }
          if (request.url.path.endsWith('/34/banner')) {
            return http.Response('', 404);
          }
          final isPng = request.url.path.endsWith('/32/banner');
          return http.Response.bytes(
            Uint8List.sublistView(isPng ? png : jpg),
            200,
            headers: {'content-type': isPng ? 'image/png' : 'image/jpeg'},
          );
        }),
      );
      expect(requests, [
        for (final id in [31, 32, 33, 34])
          '${ApiConstants.baseUrl}/modules/$id/banner',
      ]);
    });

    testWidgets('Renders ModuleBanner with asset fallback and overlay', (
      tester,
    ) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: ModuleBanner(
                  moduleId: 12,
                  bannerImage: null,
                  moduleNumber: 2,
                  title: 'Pubertas & Perubahan Tubuh',
                  height: 140,
                  overlay: Text('OVERLAY TEST'),
                ),
              ),
            ),
          );

          expect(find.byType(ModuleBanner), findsOneWidget);
          expect(find.text('OVERLAY TEST'), findsOneWidget);

          await tester.pumpAndSettle();
          expect(find.byType(ModuleBanner), findsOneWidget);
          expect(find.text('OVERLAY TEST'), findsOneWidget);
          final image = tester.widget<Image>(find.byType(Image)).image;
          expect(image, isA<AssetImage>());
        },
        () => MockClient((_) async => http.Response('', 404)),
      );
    });
  });
}
